import test from "node:test";
import assert from "node:assert/strict";
import {DatabaseSync} from "node:sqlite";
import {readFile} from "node:fs/promises";
import {createWorker} from "./worker.mjs";

const migration=await readFile(new URL("./drizzle/0000_classroom.sql",import.meta.url),"utf8");
const origin="https://hrafnir.github.io";
const spoken="I mend bus radios. Most people bring me bicycles these days.";
function modelResponse(override={}) {
  return Response.json({usage:{input_tokens:120,output_tokens:30},output:[{content:[{type:"output_text",text:JSON.stringify({
    reply:spoken,intent:"other",evidence:"",tone:"ordinary",quality:"strong",feedback:"Your question is clearly phrased.",...override
  })}]}]});
}
function setup(t,variables={},upstream=async()=>modelResponse()) {
  const sqlite=new DatabaseSync(":memory:");
  sqlite.exec(migration);
  t.after(()=>sqlite.close());
  const db={prepare(sql) {
    const statement=sqlite.prepare(sql);
    return {bind:(...values)=>({
      first:async()=>statement.get(...values),
      run:async()=>{const result=statement.run(...values);return {meta:{changes:result.changes,last_row_id:result.lastInsertRowid}};}
    })};
  }};
  const env={DB:db,CLASS_CODE:"fictional-test-class",OPENAI_API_KEY:"fixture",...variables};
  let now=1000000000000, providerCalls=0;
  const options={clock:()=>now,fetchModel:async(url,init)=>{
    providerCalls++;
    assert.equal(url,"https://api.openai.com/v1/responses");
    const body=JSON.parse(init.body);
    assert.equal(body.model,env.LAST_SEEN_MODEL || "gpt-5.4-mini");
    assert.equal(body.store,false);
    assert.ok(body.max_output_tokens<=380);
    return upstream(url,init);
  }};
  let worker=createWorker(options);
  const call=async(path,{method="POST",site=origin,token,body,headers:extra}={})=>{
    const headers={"Content-Type":"application/json",...extra};
    if(site) headers.Origin=site;
    if(token) headers.Authorization="Bearer "+token;
    const r=await worker.fetch(new Request("https://classroom.invalid/api/"+path,
      {method,headers,body:body!==undefined?JSON.stringify(body):undefined}),env);
    return {status:r.status,body:r.status===204?null:await r.json(),headers:r.headers};
  };
  const join=(code=env.CLASS_CODE)=>call("session",{body:{code}});
  const ask=(token,id=1,overrides={})=>call("dialogue",{token,body:{request_id:id.toString(16).padStart(32,"0"),
    actor:"bo",scene:"alley",lang:"en",text:"What do you do for work?",history:[],flags:{},...overrides}});
  return {call,join,ask,sqlite,env,calls:()=>providerCalls,tick:seconds=>now+=seconds*1000,restart:()=>worker=createWorker(options)};
}
test("only classroom origins enter; health and preflight have no model cost",async t=>{
  const g=setup(t);
  const health=await g.call("health",{method:"GET",site:null});
  assert.deepEqual(health.body,{service:"last-seen-now",mode:"ai",model:"gpt-5.4-mini"});
  assert.equal((await g.call("session",{method:"OPTIONS",site:"https://elsewhere.invalid"})).status,403);
  assert.equal((await g.call("session",{method:"OPTIONS"})).headers.get("Access-Control-Allow-Origin"),origin);
  assert.equal((await g.call("dialogue",{body:{}})).status,401);
  assert.equal((await g.join("wrong")).body.code,"wrong_code");
  assert.equal((await g.call("session",{site:null,body:{code:g.env.CLASS_CODE}})).status,403);
  g.env.OPENAI_API_KEY="";
  assert.equal((await g.join()).status,503);
  assert.equal(g.calls(),0);
});
test("active seats, class code rotation, expiry and failed guesses are durable",async t=>{
  const g=setup(t,{MAX_STUDENTS:1});
  const seat=await g.join();
  assert.match(seat.body.token,/^[0-9a-f]{64}$/);
  assert.equal((await g.join()).body.code,"class_full");
  g.env.CLASS_CODE="test-rotated";
  assert.equal((await g.ask(seat.body.token)).status,401);
  const second=await g.join();assert.equal(second.status,200);
  g.tick(8*3600+1);
  assert.equal((await g.ask(second.body.token)).status,401);
  for(let i=0;i<12;i++)await g.join("no");
  assert.equal((await g.join("no")).status,429);
  g.tick(61);assert.equal((await g.join()).status,200);
  assert.equal(g.calls(),0);
});
test("response retry, conflicting body and worker restart never repeat a model call",async t=>{
  const g=setup(t), {token}=(await g.join()).body;
  const first=await g.ask(token);
  assert.equal(first.status,200);assert.equal(first.body.reply_source,"ai");assert.equal(first.body.reply,spoken);
  assert.deepEqual((await g.ask(token)).body,first.body);
  assert.equal((await g.ask(token,1,{text:"Who is Mio?"})).body.code,"id_conflict");
  const row=g.sqlite.prepare("SELECT * FROM dialogue_usage").get();
  assert.equal(row.tokens,150);assert.equal(row.active_until,0);
  const saved=JSON.stringify([row,g.sqlite.prepare("SELECT * FROM class_sessions").get()]);
  for(const text of [token,g.env.CLASS_CODE,spoken,"What do you do for work?"]) assert.ok(!saved.includes(text));
  g.restart();assert.equal((await g.ask(token)).body.code,"already_processed");
  assert.equal(g.calls(),1);
});
test("parallel admissions and tokens reserve atomically across players and codes",async t=>{
  let release, confirm;
  const began=new Promise(ok=>confirm=ok);
  const g=setup(t,{CLASS_TOKEN_BUDGET:24050},async()=>{confirm();await new Promise(ok=>release=ok);return modelResponse();});
  const {token}=(await g.join()).body;
  const pending=g.ask(token);
  await began;
  assert.equal((await g.ask(token)).body.code,"busy");
  const other=(await g.join()).body.token;
  assert.equal((await g.ask(other)).status,429);
  release();assert.equal((await pending).status,200);
  g.env.CLASS_CODE="other-test-class";
  const next=(await g.join()).body.token;
  assert.equal((await g.ask(next)).status,429);
  assert.equal(g.calls(),1);
});
test("malformed cases fail closed; explicit provider rejections can retry without claiming the class allowance",async t=>{
  const g=setup(t,{},async()=>new Response(null,{status:503})), {token}=(await g.join()).body;
  assert.equal((await g.ask(token,1,{request_id:"bad"})).status,400);
  assert.equal((await g.ask(token,1,{actor:"unlisted"})).status,400);
  assert.equal((await g.ask(token,1,{text:"a".repeat(1401)})).status,400);
  assert.equal((await g.ask(token,1,{history:[{speaker:"Bo",text:"a".repeat(90000)}]})).status,413);
  assert.equal(g.calls(),0);
  assert.equal((await g.ask(token)).status,503);
  const row=g.sqlite.prepare("SELECT * FROM dialogue_usage").get();
  assert.equal(row.tokens,0);assert.equal(row.active_until,0);assert.equal(row.request_id,null);
  assert.equal((await g.ask(token)).status,503);assert.equal(g.calls(),2);
});
test("the class allowance renews each UTC calendar month, independently of enrolment",async t=>{
  const g=setup(t,{CLASS_MAX_CALLS:1});
  const {token}=(await g.join()).body;
  assert.equal((await g.ask(token)).status,200);
  assert.equal((await g.ask(token,2)).status,429);
  // The fixture starts on 9 September 2001. A session expires overnight, the
  // class meter does not; both change when the calendar advances to October.
  g.tick(2*86400);
  assert.equal((await g.ask((await g.join()).body.token,3)).status,429);
  g.tick(27*86400);
  assert.equal((await g.ask((await g.join()).body.token,4)).status,200);
  assert.equal(g.calls(),2);
});
test("an ambiguous transport failure never pays twice when the browser retries",async t=>{
  const g=setup(t,{},async()=>{throw new Error("transport interrupted");});
  const {token}=(await g.join()).body;
  assert.equal((await g.ask(token)).body.code,"delivery_uncertain");
  assert.equal((await g.ask(token)).body.code,"already_processed");
  assert.equal(g.sqlite.prepare("SELECT tokens FROM dialogue_usage").get().tokens,24000);
  assert.equal(g.calls(),1);
});
test("an unusable generated line cannot be presented as AI; its metered retry can succeed",async t=>{
  let bad=true;
  const g=setup(t,{},async()=>modelResponse(bad?{reply:"I saw Mio in the laundry yard."}:{}));
  const {token}=(await g.join()).body;
  const first=await g.ask(token);
  assert.equal(first.status,503);assert.equal(first.body.reply,undefined);
  assert.equal(g.sqlite.prepare("SELECT tokens FROM dialogue_usage").get().tokens,150);
  bad=false;
  const second=await g.ask(token);
  assert.equal(second.status,200);assert.equal(second.body.reply_source,"ai");
  assert.equal(g.calls(),2);
});
