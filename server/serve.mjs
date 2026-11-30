import {createServer} from "node:http";
import {createHash} from "node:crypto";
import {createReadStream,existsSync} from "node:fs";
import {stat} from "node:fs/promises";
import {pipeline} from "node:stream/promises";
import {fileURLToPath,pathToFileURL} from "node:url";
import {answerDialogue, DEFAULT_DIALOGUE_MODEL} from "./dialogue.mjs";

const files = new Map(Object.entries({
  "index.html":"text/html; charset=utf-8","index.js":"text/javascript; charset=utf-8","last-seen-config.js":"text/javascript; charset=utf-8",
  "index.wasm":"application/wasm","index.pck":"application/octet-stream",
  "index.audio.worklet.js":"text/javascript","index.audio.position.worklet.js":"text/javascript",
  "index.png":"image/png","index.icon.png":"image/png","index.apple-touch-icon.png":"image/png",
  "favicon.ico":"image/x-icon","Godot-LICENSE.txt":"text/plain; charset=utf-8"
}));
const defaultDocs = new URL("../docs/",import.meta.url);
const failure = (status,message) => Object.assign(new Error(message),{status});
function json(res,status,data) {
  res.writeHead(status,{"Content-Type":"application/json; charset=utf-8","Cache-Control":"no-store","X-Content-Type-Options":"nosniff"});
  res.end(JSON.stringify(data));
}
async function readRequest(req) {
  if (req.headers["content-type"]?.split(";")[0].trim()!=="application/json") throw failure(415,"Use a JSON request.");
  const chunks=[];
  let size=0;
  for await (const chunk of req) {
    size+=chunk.length;
    if (size>80*1024) throw failure(413,"This conversation excerpt is too large.");
    chunks.push(chunk);
  }
  try {
    const parsed=JSON.parse(Buffer.concat(chunks).toString("utf8"));
    if(parsed && typeof parsed==="object" && !Array.isArray(parsed)) return parsed;
  } catch {}
  throw failure(400,"Invalid JSON request.");
}
export function createApp(options={}) {
  const receipts=new Map();
  const usage={responses:0,input_tokens:0,cached_input_tokens:0,output_tokens:0};
  const dialogueOptions={...options,onUsage(count){
    const safe=value=>Number.isSafeInteger(value) && value>0?value:0;
    usage.responses++;
    usage.input_tokens+=safe(count.input_tokens);
    usage.cached_input_tokens+=safe(count.input_tokens_details?.cached_tokens);
    usage.output_tokens+=safe(count.output_tokens);
  }};
  const server=createServer(async(req,res)=>{
    try {
      const port=server.address().port, host=req.headers.host;
      if (![ "127.0.0.1:"+port,"localhost:"+port ].includes(host) ||
        (req.headers.origin && req.headers.origin!=="http://"+host) || req.headers["sec-fetch-site"]==="cross-site")
        return json(res,403,{error:"Open the game on this computer."});
      const url=new URL(req.url,"http://"+host);
      if (req.method==="GET" && ["/health","/api/health"].includes(url.pathname)) {
        return json(res,200,{service:"last-seen-now",mode:options.apiKey?"ai":"local",model:options.apiKey?(options.model??DEFAULT_DIALOGUE_MODEL):null,usage:{...usage,scope:"since_startup"}});
      }
      if (url.pathname==="/api/dialogue" && req.method==="POST") {
        const input=await readRequest(req);
        const id=input.request_id;
        if (id!==undefined && (typeof id!=="string" || !/^[\w:.-]{1,100}$/.test(id))) throw failure(400,"Invalid turn ID.");
        const signature=createHash("sha256").update(JSON.stringify(input)).digest("hex");
        if (id && receipts.has(id)) {
          const saved=receipts.get(id);
          if (saved.signature!==signature) throw failure(409,"That turn ID was already used.");
          return json(res,200,await saved.answer);
        }
        const answer=answerDialogue(input,dialogueOptions);
        if (id) {
          receipts.set(id,{signature,answer});
          if (receipts.size>512) receipts.delete(receipts.keys().next().value);
        }
        try {return json(res,200,await answer);}
        catch (error) {if(id) receipts.delete(id);throw error;}
      }
      const name=url.pathname==="/"?"index.html":url.pathname.slice(1);
      if (!["GET","HEAD"].includes(req.method) || !files.has(name)) return json(res,404,{error:"Unknown page."});
      const file=new URL(name,options.docs??defaultDocs);
      const info=await stat(file);
      res.writeHead(200,{"Content-Type":files.get(name),"Content-Length":info.size,"Cache-Control":"no-cache","X-Content-Type-Options":"nosniff"});
      if(req.method==="HEAD") return res.end();
      await pipeline(createReadStream(file),res);
    } catch(error) {
      if(!res.headersSent && !res.destroyed) {
        const status=error.status??(error.code==="ENOENT"?404:500);
        return json(res,status,{error:status<500?(error.status?error.message:"File not found."):"The local game service could not finish this turn."});
      }
      if (!res.destroyed) res.end();
    }
  });
  return server;
}
if (process.argv[1] && pathToFileURL(process.argv[1]).href===import.meta.url) {
  const offline=process.argv.includes("--offline") || /^(1|true)$/i.test(process.env.LAST_SEEN_OFFLINE??"");
  const credentials=new URL("../../brookmere/.env.local",import.meta.url);
  if (!offline && !process.env.OPENAI_API_KEY && existsSync(credentials)) process.loadEnvFile(fileURLToPath(credentials));
  const port=Number(process.env.LAST_SEEN_PORT??8874);
  const app=createApp({apiKey:offline?"":process.env.OPENAI_API_KEY,model:process.env.LAST_SEEN_MODEL??DEFAULT_DIALOGUE_MODEL});
  app.on("error",error=>{console.error(error.code==="EADDRINUSE"?"The local game port is in use.":"The game server could not start.");process.exitCode=1;});
  app.listen(port,"127.0.0.1",()=>console.log("Last Seen: Now | http://127.0.0.1:"+app.address().port+"/"));
}
