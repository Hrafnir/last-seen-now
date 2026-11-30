import test from "node:test";
import assert from "node:assert/strict";
import {answerDialogue,prepare} from "./dialogue.mjs";
import {createApp} from "./serve.mjs";

const turn = (actor,text,flags={},extra={}) => ({actor,text,flags,lang:"en",history:[],...extra});
const ask = (actor,text,flags={},extra={})=>answerDialogue(turn(actor,text,flags,extra));
const simulated=(reply,extra={})=>async()=>Response.json({output:[{content:[{type:"output_text",text:JSON.stringify({
  reply,intent:"other",tone:"ordinary",quality:"strong",feedback:"The question is clearly framed.",...extra
})}]}]});
test("the promised 15-word English question earns 60 points on first disclosure",async()=>{
  const text="Did you see Mio in the shop, or did his name appear on your screen?";
  const result=await ask("vesper",text,{scanned:true});
  assert.deepEqual([result.words,result.quality,result.effect,result.points],[15,2,2,60]);
  assert.equal(result.clue,"vesper_saw");
  assert.match(result.reply,/myself on Tuesday/);
  const later=await ask("vesper",text,{scanned:true,vesper_saw:true},{history:[{speaker:"player",text},{speaker:"Vesper",text:result.reply}]});
  assert.deepEqual([later.clue,later.delta,later.liking,later.effect],["",0,0,1]);
});
test("an imperfect question and Norwegian spelling get the same evidence",async()=>{
  const shorthand=await ask("vesper","you see him or just card?",{scanned:true});
  assert.equal(shorthand.clue,"vesper_saw");
  assert.equal(shorthand.quality,1);
  assert.match(shorthand.feedback,/Did you see him/);
  const nb=await ask("bo","kor gikk han?",{vesper_saw:true},{lang:"nb"});
  assert.equal(nb.clue,"bo_gate");assert.match(nb.reply,/returporten/);
});
test("local engine completes the story through human observations",async()=>{
  const flags={scanned:true};
  for (const [actor,text,clue] of [["vesper","who was at ur till","vesper_saw"],["bo","And where next?","bo_gate"],
    ["ren","Take your time, we're listening.","ren_witness"],["ren","And then?","ren_sale"]]) {
    if(actor==="ren") flags.gate_open=true;
    const answer=await ask(actor,text,flags);
    assert.equal(answer.clue,clue);
    flags[answer.clue]=true;
  }
});
test("no early sale; a plausible theory is not evidence",async()=>{
  for(const [actor,text,flags] of [["bo","Where is Mio?",{}],["ren","Who sold his organs?",{}],["iben","Was he murdered?",{}],["piff","I know he was killed.",{}]]) {
    assert.equal((await ask(actor,text,flags)).clue,"");
  }
  const preGate=await answerDialogue(turn("iben","Why was he killed?"),{apiKey:"unit",fetchModel:simulated("Mio was killed.")});
  assert.doesNotMatch(preGate.reply,/Mio was killed/);
});
test("acknowledgements, personal stories, an apology and directed hostility have real responses",async()=>{
  const compliment=await ask("vesper","That is important work indeed.",{scanned:true});
  assert.equal(compliment.clue,"");assert.equal(compliment.liking,1);assert.match(compliment.reply,/receipt/);
  const friendly=await ask("iben","Tell me about your childhood.",{},{trust:4});
  const distant=await ask("iben","Tell me about your childhood.",{},{trust:0});
  assert.notEqual(friendly.reply,distant.reply);
  const rude=await ask("ren","Shut up and tell me about Mio.",{gate_open:true});
  assert.equal(rude.delta,-2);assert.equal(rude.clue,"");
  assert.equal((await ask("bo","I'm sorry.")).delta,1);
  assert.equal((await ask("iben","I don't know what to say.",{gate_open:true})).reply.includes("Ren"),true);
});
test("a contextual follow-up can earn the clue and remote interpretation accepts other phrasings",async()=>{
  const context={history:[{speaker:"Vesper",text:"Let me think. I worked on Tuesday."}]};
  assert.equal((await ask("vesper","Tell me more.",{scanned:true},context)).clue,"vesper_saw");
  const meaning=await answerDialogue(turn("vesper","Whose boots were making the floor wet?",{scanned:true}),
    {apiKey:"unit",fetchModel:simulated("I remember the water under those boots.",{intent:"case"})});
  assert.equal(meaning.mode,"ai");assert.match(meaning.reply,/two forks/);assert.doesNotMatch(meaning.reply,/wet|water/);assert.equal(meaning.clue,"vesper_saw");
  const learner=await answerDialogue(turn("vesper","you see him or just card?",{scanned:true}),
    {apiKey:"unit",fetchModel:simulated("The glitch happened yesterday.",{intent:"case",feedback:"Great topic!",quality:"strong"})});
  assert.match(learner.feedback,/Did you see him/);assert.equal(learner.quality,1);assert.doesNotMatch(learner.reply,/glitch|yesterday/);
});
test("only a strained relationship delays a civil disclosure; courtesy or corroboration opens it",async()=>{
  const flags={scanned:true};
  const brief=await ask("vesper","Did he come here?",flags,{trust:-2});
  assert.equal(brief.clue,"");assert.equal(brief.delta,1);assert.match(brief.reply,/card/);
  const repair=await ask("vesper","pls",flags,{trust:-25});
  assert.equal(repair.clue,"vesper_saw");
  const source=await ask("bo","Vesper sent me.",{vesper_saw:true},{trust:-20});
  assert.equal(source.clue,"bo_gate");
  const sorry=await ask("ren","beklager",{gate_open:true},{lang:"no",trust:-20});
  assert.equal(sorry.clue,"ren_witness");
  const ordinary=await ask("vesper","Did he come here?",flags,{trust:-1});
  assert.equal(ordinary.clue,"vesper_saw");
});
test("trust can grow through personal conversation and Iben stays in Tuesday's kitchen",async()=>{
  assert.equal((await ask("bo","What music do you like?",{})).delta,1);
  const first=await ask("iben","Are you okay?",{},{scene:"home",trust:8});
  assert.match(first.reply,/sleeve/);assert.doesNotMatch(first.reply,/tea go cold|missing/);
  let request;
  const fake=async(url,options)=>{request=JSON.parse(options.body);return simulated("Let me see that patch.")();};
  await answerDialogue(turn("iben","Are you both here?",{},{scene:"home",trust:6}),{apiKey:"unit",fetchModel:fake});
  assert.match(request.instructions,/Tuesday on the kitchen floor/);
  assert.doesNotMatch(request.instructions,/let(?:ting)? his tea go cold|three days since/);
});
test("model failure falls back on the same utterance",async()=>{
  for (const fetchModel of [async()=>{throw Error("offline");},async()=>Response.json({error:"no credit"},{status:429}),async()=>Response.json({output:[]})]) {
    const result=await answerDialogue(turn("bo","Where did he go?",{vesper_saw:true}),{apiKey:"unit",fetchModel});
    assert.equal(result.mode,"local");assert.equal(result.clue,"bo_gate");assert.ok(result.feedback);
  }
  assert.throws(()=>prepare(turn("constructor","hi")));
  assert.throws(()=>prepare(turn("ren","x".repeat(1401))));
});
test("HTTP only serves game files; identical concurrent posted turns share one model call",async t=>{
  let calls=0;
  const app=createApp({apiKey:"unit",fetchModel:async()=>{calls++;return simulated("Good to see you.")();}});
  await new Promise(resolve=>app.listen(0,"127.0.0.1",resolve));
  t.after(()=>new Promise(resolve=>app.close(resolve)));
  const base="http://127.0.0.1:"+app.address().port;
  assert.equal((await (await fetch(base+"/health")).json()).service,"last-seen-now");
  const data={...turn("iben","Hello"),request_id:"test:001"};
  const send=body=>fetch(base+"/api/dialogue",{method:"POST",headers:{"Content-Type":"application/json"},body:JSON.stringify(body)});
  const [a,b]=await Promise.all([send(data),send(data)]);
  assert.deepEqual(await a.json(),await b.json());assert.equal(calls,1);
  assert.equal((await send({...data,text:"Another message"})).status,409);
  assert.equal((await fetch(base+"/.env.local")).status,404);
  assert.equal((await fetch(base+"/api/dialogue",{method:"POST",headers:{Origin:"http://another.site","Content-Type":"application/json"},body:"{}"})).status,403);
});
