// Run with node tests/class_client.mjs <godot executable> [exported .pck].
import assert from "node:assert/strict";
import {spawn} from "node:child_process";
import {once} from "node:events";
import {mkdir,mkdtemp} from "node:fs/promises";
import {createServer} from "node:http";
import {dirname,join,resolve} from "node:path";
import {fileURLToPath} from "node:url";

const root=resolve(dirname(fileURLToPath(import.meta.url)),"..");
const exe=process.argv[2] || process.env.GODOT_BIN || "godot";
await mkdir(join(root,".runtime"),{recursive:true});
const profile=await mkdtemp(join(root,".runtime","class-http-"));
const ids=[];
let sessions=0;
const faults=[];
const service=createServer(async (request,response)=>{
  const send=(code,data)=>{
    const content=JSON.stringify(data);
    response.writeHead(code,{"Content-Type":"application/json","Content-Length":Buffer.byteLength(content),"Connection":"close"});
    response.end(content);
  };
  try {
    let raw="";
    for await (const chunk of request) raw+=chunk;
    const body=JSON.parse(raw);
    if (process.env.LSN_FIXTURE_TRACE) console.log("HTTP fixture received",request.method,request.url);
    if (request.url==="/api/session") {
      assert.equal(request.headers.authorization,undefined);
      if (body.code!=="fixture") return send(401,{code:"bad_code"});
      sessions++;
      return send(200,{token:"test-bearer-"+sessions,expires_at:Math.floor(Date.now()/1000)+1800});
    }
    assert.equal(request.url,"/api/dialogue");
    assert.equal(request.headers.authorization,"Bearer test-bearer-"+sessions);
    assert.match(body.request_id,/^[a-f0-9]{32}$/);
    assert.equal(body.actor,"vesper");
    ids.push(body.request_id);
    const attempt=ids.length;
    if (attempt<=3) {
      assert.equal(body.text,"When did you last see Mio?");
      assert.deepEqual(body.history,[]);
    } else {
      assert.deepEqual(body.history.map(row=>row.speaker),["player","vesper"]);
    }
    if (attempt===1) return send(401,{code:"expired"});
    if (attempt===2) return send(503,{code:"upstream"});
    if (attempt===4) return send(200,{reply:"Fixture fallback",mode:"local",reply_source:"local"});
    if (attempt===5) return send(409,{code:"busy"});
    if (attempt===6) return send(409,{code:"already_processed"});
    return send(200,{reply:"Fixture AI reply",mode:"ai",reply_source:"ai",clue:attempt===3?"vesper_saw":"",delta:1,liking:1,words:6,quality:1,effect:attempt===3?2:1,points:attempt===3?12:6,feedback:"Fixture feedback"});
  } catch (error) {faults.push(error);send(500,{code:"fixture_failure"});}
});
service.listen(0,"127.0.0.1");
await once(service,"listening");
try {
  const input=process.argv[3]?["--main-pack",resolve(process.argv[3])]:["--path",join(root,"game")];
  const child=spawn(exe,["--headless",...input,"--script",join(root,"tests","class_client.gd"),"--log-file",join(profile,"test.log")],{stdio:"inherit",windowsHide:true,env:{...process.env,APPDATA:profile,LOCALAPPDATA:profile,XDG_DATA_HOME:profile,LSN_UI_TEST:"isolated",LSN_TEST_SERVICE:"http://127.0.0.1:"+service.address().port}});
  const timeout=setTimeout(()=>child.kill(),35000);
  let code;
  try { [code]=await once(child,"exit"); } finally {clearTimeout(timeout);}
  assert.deepEqual(faults,[]);
  assert.equal(code,0);
  assert.equal(sessions,2);
  assert.equal(ids.length,7);
  assert.ok(ids[0]===ids[1] && ids[1]===ids[2] && ids[3]===ids[4] && ids[4]===ids[5]);
  assert.notEqual(ids[5],ids[6]);
} finally {service.close();}
