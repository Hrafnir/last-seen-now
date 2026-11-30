import {answerDialogue, prepare} from "../server/dialogue.mjs";
import {evidence} from "../server/residents.mjs";

const pages = "https://hrafnir.github.io";
const sessionSeconds = 8 * 60 * 60;
const reservedTokens = 24000;
const classroomModel = env => env.LAST_SEEN_MODEL || "gpt-5.4-mini";
const encoder = new TextEncoder();
const fail = (status,code,message) => Object.assign(new Error(message),{status,code});
const quota = () => fail(429,"rate_or_quota","The classroom dialogue allowance is busy or has been reached.");
const sessionRequired = () => fail(401,"session_required","Enter the class code to start a new session.");

async function hash(value) {
  const bytes = new Uint8Array(await crypto.subtle.digest("SHA-256",encoder.encode(value)));
  return Array.from(bytes,byte => byte.toString(16).padStart(2,"0")).join("");
}
function limit(value,fallback) {
  if (value === undefined || value === "") return fallback;
  const n = Number(value);
  if (!Number.isSafeInteger(n) || n < 1 || n > 100000000) throw fail(503,"configuration","Classroom settings need attention.");
  return n;
}
function permitted(origin,env) {
  return origin === pages || (origin && origin === env.QA_ORIGIN &&
    /^http:\/\/(?:127\.0\.0\.1|localhost|classroom\.localhost):\d{1,5}$/.test(origin));
}
async function readJson(request,maxBytes) {
  if (request.headers.get("Content-Type")?.split(";")[0].trim() !== "application/json") throw fail(415,"content_type","Send a JSON request.");
  const reader = request.body?.getReader();
  if (!reader) throw fail(400,"request","The request is empty.");
  const decoder = new TextDecoder();
  let length=0, text="";
  while (true) {
    const {value,done}=await reader.read();
    if (done) break;
    length += value.byteLength;
    if (length>maxBytes) {await reader.cancel(); throw fail(413,"too_large","This conversation excerpt is too large.");}
    text+=decoder.decode(value,{stream:true});
  }
  try {
    const body=JSON.parse(text+decoder.decode());
    if (body && typeof body==="object" && !Array.isArray(body)) return body;
  } catch {}
  throw fail(400,"invalid_json","Invalid JSON request.");
}
function usable(env) {
  return !!(env.DB && env.CLASS_CODE && env.OPENAI_API_KEY);
}
function monthStart(now) {
  const d=new Date(now*1000);
  return Date.UTC(d.getUTCFullYear(),d.getUTCMonth(),1)/1000;
}
async function tick(db,bucket,scope,max) {
  const row=await db.prepare(`INSERT INTO admission_windows(bucket,scope,attempts) VALUES(?,?,1)
    ON CONFLICT(bucket,scope) DO UPDATE SET attempts=attempts+1 WHERE attempts < ?`).bind(bucket,scope,max).run();
  if (!row.meta.changes) throw fail(429,"admission_rate","Too many attempts. Try again in a minute.");
}
async function enroll(db,env,request,now,classroom) {
  const bucket=Math.floor(now/60);
  await db.prepare("DELETE FROM admission_windows WHERE bucket<?").bind(bucket-1).run();
  await tick(db,bucket,"class",80);
  const ip=request.headers.get("CF-Connecting-IP");
  // School devices often share a public address. Limit failed guesses on that
  // address without keeping an address or blocking a class joining together.
  const scope=ip ? await hash(classroom+":"+bucket+":"+ip) : "unattributed";
  const attempts=await db.prepare("SELECT attempts FROM admission_windows WHERE bucket=? AND scope=?").bind(bucket,scope).first();
  if ((attempts?.attempts??0)>=12) throw fail(429,"admission_rate","Too many incorrect codes. Try again in a minute.");
  const body=await readJson(request,1024);
  if (typeof body.code!=="string" || body.code.length>256 || await hash("class:"+body.code)!==classroom) {
    await tick(db,bucket,scope,12);
    throw fail(401,"wrong_code","That class code did not match.");
  }
  const token=Array.from(crypto.getRandomValues(new Uint8Array(32)),v=>v.toString(16).padStart(2,"0")).join("");
  const member=await hash("seat:"+token), expires=now+sessionSeconds;
  await db.prepare("DELETE FROM class_sessions WHERE expires_at<=?").bind(now).run();
  // Keep turn receipts while a session could retry across midnight on the 1st.
  await db.prepare("DELETE FROM dialogue_usage WHERE started_at<?").bind(monthStart(now)-sessionSeconds).run();
  const added=await db.prepare(`INSERT INTO class_sessions(id,classroom,expires_at)
    SELECT ?,?,? WHERE (SELECT COUNT(*) FROM class_sessions WHERE classroom=? AND expires_at>?) < ?`)
    .bind(member,classroom,expires,classroom,now,limit(env.MAX_STUDENTS,35)).run();
  if (!added.meta.changes) throw fail(429,"class_full","All classroom places are in use.");
  return {token,expires_at:expires};
}
async function authenticate(db,request,classroom,now) {
  const token=/^Bearer ([0-9a-f]{64})$/.exec(request.headers.get("Authorization") || "")?.[1];
  if (!token) throw sessionRequired();
  const id=await hash("seat:"+token);
  if (!await db.prepare("SELECT 1 FROM class_sessions WHERE id=? AND classroom=? AND expires_at>?").bind(id,classroom,now).first()) throw sessionRequired();
  return id;
}
async function reserve(db,env,member,receipt,now) {
  // A single SQLite write admits one call *before* the model sees the prompt.
  // All sessions, including newly enrolled sessions and rotated class codes,
  // share the same calendar month's ceiling. Leases expire after worker loss.
  await db.prepare("DELETE FROM dialogue_usage WHERE tokens=0 AND started_at<=?").bind(now-60).run();
  const result=await db.prepare(`INSERT INTO dialogue_usage(member,request_id,started_at,active_until,tokens)
    SELECT ?1,?2,?3,?3+30,?4
    WHERE (SELECT COUNT(*)<?5 AND COALESCE(SUM(tokens),0)+?4<=?6 FROM dialogue_usage WHERE started_at>=?9 AND tokens>0)
      AND (SELECT COUNT(*)<?7 AND COALESCE(SUM(tokens),0)+?4<=?8 FROM dialogue_usage WHERE member=?1 AND tokens>0)
      AND (SELECT COUNT(*) FROM dialogue_usage WHERE active_until>?3)<8
      AND NOT EXISTS(SELECT 1 FROM dialogue_usage WHERE member=?1 AND active_until>?3)
      AND (SELECT COUNT(*) FROM dialogue_usage WHERE member=?1 AND started_at>?3-60)<8
    ON CONFLICT(member,request_id) DO NOTHING`)
    .bind(member,receipt,now,reservedTokens,limit(env.CLASS_MAX_CALLS,2500),limit(env.CLASS_TOKEN_BUDGET,4000000),
      limit(env.STUDENT_MAX_CALLS,100),limit(env.STUDENT_TOKEN_BUDGET,250000),monthStart(now)).run();
  if (result.meta.changes===1) return result.meta.last_row_id;
  const seen=await db.prepare("SELECT active_until FROM dialogue_usage WHERE member=? AND request_id=?").bind(member,receipt).first();
  if (seen) throw seen.active_until>now ? fail(409,"busy","Your previous request is still being processed.") :
    fail(409,"already_processed","This request has already been sent. You can start a new turn.");
  throw quota();
}
function trimHistory(turn) {
  let available=6000;
  const recent=[];
  for (const row of turn.history.slice(-16).reverse()) {
    const size=encoder.encode(JSON.stringify(row)).length;
    if (size>available) break;
    available-=size;
    recent.unshift(row);
  }
  return recent;
}
export function createWorker({fetchModel=fetch,clock=Date.now}={}) {
  const replies=new Map();
  return {async fetch(request,env) {
    const origin=request.headers.get("Origin"),path=new URL(request.url).pathname;
    const headers={"Vary":"Origin","Cache-Control":"no-store","X-Content-Type-Options":"nosniff"};
    const json=(status,value)=>Response.json(value,{status,headers});
    try {
      if (origin && permitted(origin,env)) headers["Access-Control-Allow-Origin"]=origin;
      else if (origin || path!=="/api/health" || request.method!=="GET") throw fail(403,"origin","Open the game on its classroom website.");
      if (!["/api/health","/api/session","/api/dialogue"].includes(path)) throw fail(404,"route","Unknown route.");
      if (request.method==="OPTIONS") return new Response(null,{status:204,headers:{...headers,"Access-Control-Allow-Methods":"GET, POST, OPTIONS","Access-Control-Allow-Headers":"Authorization, Content-Type","Access-Control-Max-Age":"600"}});
      if (path==="/api/health" && request.method==="GET") return json(200,{service:"last-seen-now",mode:usable(env)?"ai":"unavailable",model:classroomModel(env)});
      if (request.method!=="POST" || path==="/api/health") throw fail(405,"method","Use the game client.");
      if (!usable(env)) throw fail(503,"not_configured","The teacher has not opened the AI classroom yet.");
      const db=env.DB.withSession ? env.DB.withSession("first-primary") : env.DB;
      const now=Math.floor(clock()/1000),classroom=await hash("class:"+env.CLASS_CODE);
      if (path==="/api/session") return json(200,await enroll(db,env,request,now,classroom));
      const member=await authenticate(db,request,classroom,now);
      const input=await readJson(request,80000);
      if (typeof input.request_id!=="string" || !/^[0-9a-f]{32}$/.test(input.request_id)) throw fail(400,"request_id","A valid turn ID is required.");
      const turn=prepare(input), key=member+":"+input.request_id, signature=await hash(JSON.stringify(turn));
      const prior=replies.get(key);
      if (prior && prior.until>now) {
        if (prior.signature!==signature) throw fail(409,"id_conflict","That turn ID belongs to another question.");
        return json(200,prior.answer);
      }
      const excerpt={...input,history:trimHistory(turn)};
      const model=classroomModel(env);
      let id, usage, failure, rejected=false, received=false;
      const answer=await answerDialogue(excerpt,{model,apiKey:env.OPENAI_API_KEY,onUsage:value=>{usage=value;},
        fetchModel:async(url,init)=>{
          try {
            const payload=JSON.parse(init.body);
            if (url!=="https://api.openai.com/v1/responses" || payload.model!==model || payload.store!==false || payload.max_output_tokens>380 ||
              encoder.encode(init.body).length+payload.max_output_tokens+2048>reservedTokens) throw fail(413,"prompt_limit","Shorten this question before sending.");
            id=await reserve(db,env,member,input.request_id,now);
            const result=await fetchModel(url,init);
            received=true;
            rejected=!result.ok;
            return result;
          } catch(error) {failure=error;throw error;}
        }});
      const caseMilestone=answer.reply_source==="authored" && Object.hasOwn(evidence,answer.clue);
      const deliverable=answer.mode==="ai" && (answer.reply_source==="ai" || caseMilestone);
      if (id!==undefined) {
        const used=rejected ? 0 : Number.isSafeInteger(usage?.input_tokens) && usage.input_tokens>0 && Number.isSafeInteger(usage?.output_tokens) && usage.output_tokens>=0 ?
          usage.input_tokens+usage.output_tokens:reservedTokens;
        await db.prepare("UPDATE dialogue_usage SET active_until=0,tokens=?,request_id=CASE WHEN ? THEN NULL ELSE request_id END WHERE id=?")
          .bind(used,received && !deliverable?1:0,id).run();
      }
      if (failure?.status && failure.code) throw failure;
      if (!deliverable) throw fail(503,received?"upstream":"delivery_uncertain",received?
        "The AI could not finish this turn. You can try again.":"The AI connection was interrupted before its reply arrived.");
      // Keep successful replies briefly in isolate memory for a dropped HTTP
      // response. D1 only holds opaque receipts and counters, never pupil text.
      for (const [old,entry] of replies) if (entry.until<=now) replies.delete(old);
      if (replies.size>=96) replies.delete(replies.keys().next().value);
      replies.set(key,{signature,answer,until:now+90});
      return json(200,answer);
    } catch(error) {
      if (error.status && (error.code || error.status<500)) {
        return json(error.status,{error:error.message,code:error.code??"request"});
      }
      return json(503,{error:"The classroom service is unavailable.",code:"service"});
    }
  }};
}
export default createWorker();
