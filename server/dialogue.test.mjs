import test from "node:test";
import assert from "node:assert/strict";
import {answerDialogue,prepare} from "./dialogue.mjs";
import {createApp} from "./serve.mjs";

const turn = (actor,text,flags={},extra={}) => ({actor,text,flags,lang:"en",history:[],...extra});
const ask = (actor,text,flags={},extra={})=>answerDialogue(turn(actor,text,flags,extra));
const simulated=(reply,extra={})=>async()=>Response.json({output:[{content:[{type:"output_text",text:JSON.stringify({
  reply,intent:"other",evidence:"",tone:"ordinary",quality:"strong",feedback:"The question is clearly framed.",...extra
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
  assert.equal(meaning.mode,"ai");assert.match(meaning.reply,/water under those boots/);assert.equal(meaning.clue,"");
  const learner=await answerDialogue(turn("vesper","you see him or just card?",{scanned:true}),
    {apiKey:"unit",fetchModel:simulated("The glitch happened yesterday.",{intent:"case",feedback:"Great topic!",quality:"strong"})});
  assert.match(learner.feedback,/Did you see him/);assert.equal(learner.quality,1);assert.doesNotMatch(learner.reply,/glitch|yesterday/);
});
test("Mio's name does not turn a personal question into a witness statement",async()=>{
  for (const [lang,question,joke] of [
    ["en","Did Mio ever make you laugh?","He'd cheer for the referee just to wind me up. He knew I couldn't stay cross."],
    ["no","Fikk Mio deg noen gang til å le?","Han heiet på dommeren bare for å erte meg. Han visste at jeg ikke klarte å holde meg alvorlig."]
  ]) {
    const result=await answerDialogue(turn("bo",question,{vesper_saw:true},{lang}),{apiKey:"unit",fetchModel:simulated(joke)});
    assert.equal(result.reply,joke);assert.equal(result.clue,"");assert.equal(result.effect,1);assert.equal(result.reply_source,"ai");
  }
});
test("the pupil can build a witness account over several questions; only the witness's words count",async()=>{
  const flags={gate_open:true,ren_witness:true};
  const first="I kept something from that shift. I couldn't bring myself to throw it away.";
  const partial=await answerDialogue(turn("ren","Did you keep anything?",flags),{apiKey:"unit",fetchModel:simulated(first,{intent:"case",evidence:"ren_sale"})});
  assert.equal(partial.reply,first);assert.equal(partial.clue,"");assert.equal(partial.effect,1);
  const next="The receipt. They left it on the desk.";
  const tell=history=>answerDialogue(turn("ren","What was it?",flags,{history}),{apiKey:"unit",fetchModel:simulated(next,{intent:"case",evidence:"ren_sale"})});
  const complete=await tell([{speaker:"Ren",text:first}]);
  assert.equal(complete.reply,next);assert.equal(complete.clue,"ren_sale");assert.equal(complete.effect,2);
  const theory=await tell([{speaker:"player",text:first}]);
  assert.equal(theory.reply,next);assert.equal(theory.clue,"");
});
test("a minimal personal account credits Bo and Vesper without asking for extra trivia",async()=>{
  for (const [actor,flags,lang,q,line,id] of [
    ["bo",{vesper_saw:true},"en","Last time you saw him, where did he go?","Through the laundry return gate. That's the last place I saw him.","bo_gate"],
    ["bo",{vesper_saw:true},"no","Hvor gikk han?","Inn gjennom returporten. Det var siste gang jeg så ham.","bo_gate"],
    ["vesper",{scanned:true},"en","When did you see him?","Tuesday. We spoke at my till.","vesper_saw"],
    ["vesper",{scanned:true},"no","Men du snakket faktisk med ham tidligere i uka, sant?","Ja, på tirsdag. Jeg snakket med Mio ved disken.","vesper_saw"],
    ["vesper",{scanned:true},"en","Which way did he go?","I saw him head straight to Bo, over by the bike.","vesper_saw"]
  ]) {
    const result=await answerDialogue(turn(actor,q,flags,{lang}),{apiKey:"unit",fetchModel:simulated(line,{intent:"case",evidence:id})});
    assert.equal(result.clue,id);assert.equal(result.reply,line);assert.equal(result.reply_source,"ai");
  }
});
test("inviting a ready Ren to tell what she saw can complete the witness stage; unrelated remarks never do",async()=>{
  for (const [lang,q,line] of [
    ["en","Tell me what you saw that Tuesday.","I spoke to Mio at this door that evening."],
    ["no","Nå vil jeg gjerne høre hva du selv så den tirsdagen.","Jeg snakket med Mio da han kom inn den tirsdagen."]
  ]) {
    const answer=await answerDialogue(turn("ren",q,{gate_open:true},{lang}),{apiKey:"unit",fetchModel:simulated(line,{intent:"case"})});
    assert.equal(answer.clue,"ren_witness");assert.equal(answer.reply_source,"authored");assert.match(answer.reply,/killed|drepte/);assert.ok(answer.reply.startsWith(line));
    const longNight=await answerDialogue(turn("ren","Did Mio make night shifts easier?",{gate_open:true},{lang}),{apiKey:"unit",fetchModel:simulated(line)});
    assert.equal(longNight.reply,line);assert.equal(longNight.clue,"");
    const show=await answerDialogue(turn("ren","What did you see on TV that Tuesday?",{gate_open:true},{lang}),{apiKey:"unit",fetchModel:simulated(line)});
    assert.equal(show.clue,"");
  }
});
test("a witness answering badly cannot pin unsupported or contradictory evidence",async()=>{
  const flags={vesper_saw:true};
  const invented=await answerDialogue(turn("bo","When did you last see him?",flags),
    {apiKey:"unit",fetchModel:simulated("I last saw Mio on Friday, carrying a briefcase.",{intent:"case",evidence:"bo_gate"})});
  assert.doesNotMatch(invented.reply,/Friday|briefcase/);assert.equal(invented.reply_source,"authored");
  const plain=await answerDialogue(turn("bo","Did he make you laugh?",flags),
    {apiKey:"unit",fetchModel:simulated("Constantly. A friend like that gets you through a long night.",{intent:"case",evidence:"bo_gate"})});
  assert.equal(plain.clue,"");assert.equal(plain.reply_source,"ai");
  const denial=await answerDialogue(turn("bo","Can you confirm that Tuesday sighting?",flags),
    {apiKey:"unit",fetchModel:simulated("Tuesday, I was busy with that chain. I never saw him enter the laundry gate.",{intent:"case",evidence:"bo_gate"})});
  assert.equal(denial.clue,"");
});
test("the real Norwegian invitation works without history even when the model misclassifies tone or topic",async()=>{
  const q="Nå vil jeg gjerne høre hva du selv så den tirsdagen.";
  const input=turn("ren",q,{gate_open:true},{scene:"yard",lang:"no",trust:4,history:[]});
  const cases=[
    ["Takk for at du sier det. Jeg lytter.",{tone:"apology",intent:"other"},"authored"],
    ["Ikke snakk sånn til meg.",{tone:"hostile",intent:"other"},"authored"],
    ["Kortleseren hadde en systemfeil.",{tone:"ordinary",intent:"case"},"authored"],
    ["Jeg var der da de drepte ham.",{tone:"hostile",intent:"other"},"ai"]
  ];
  for(const [line,meta,source] of cases) {
    const r=await answerDialogue(input,{apiKey:"unit",fetchModel:simulated(line,meta)});
    assert.equal(r.clue,"ren_witness");assert.equal(r.effect,2);assert.equal(r.reply_source,source);
    assert.match(r.reply,/jeg var der da de drepte ham/i);assert.ok(r.delta>=0);
  }
  const early=await answerDialogue({...input,flags:{}},{apiKey:"unit",fetchModel:simulated("Jeg var der da de drepte ham.",{tone:"ordinary",intent:"case"})});
  assert.equal(early.clue,"");assert.doesNotMatch(early.reply,/drepte ham/);
});
test("the live schema exposes only the active witness's eligible evidence ID",async()=>{
  let prompt;
  const fake=async(_url,options)=>{prompt=JSON.parse(options.body);return simulated("Ask me when you've checked the locker.")();};
  await answerDialogue(turn("vesper","What did you see?",{scanned:true}),{apiKey:"unit",fetchModel:fake});
  assert.deepEqual(prompt.text.format.schema.properties.evidence.enum,["","vesper_saw"]);
  await answerDialogue(turn("iben","Are you all right?"),{apiKey:"unit",fetchModel:fake});
  assert.deepEqual(prompt.text.format.schema.properties.evidence.enum,[""]);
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
test("trust can grow through personal conversation and Tuesday keeps its own timeline",async()=>{
  assert.equal((await ask("bo","What music do you like?",{})).delta,1);
  const first=await ask("iben","Are you okay?",{},{scene:"home",trust:8});
  assert.match(first.reply,/sleeve/);assert.doesNotMatch(first.reply,/tea go cold|missing/);
  let request;
  const fake=async(url,options)=>{request=JSON.parse(options.body);return simulated("Let me see that patch.")();};
  await answerDialogue(turn("iben","Are you both here?",{},{scene:"home",trust:6}),{apiKey:"unit",fetchModel:fake});
  assert.match(request.instructions,/Tuesday in the flat/);
  assert.doesNotMatch(request.instructions,/let(?:ting)? his tea go cold|three days since/);
});
test("Vesper distinguishes the jacket delivery from Mio's visit in both languages, including follow-ups",async()=>{
  for (const [lang,question,dates] of [
    ["en","Who brought it in?",[/Thursday/,/Tuesday/]],
    ["no","Hvem leverte jakka?",[/torsdag/,/tirsdag/]]
  ]) {
    for (const options of [{},{apiKey:"unit",fetchModel:simulated("Mio left it this morning.")}]) {
      for (const alreadyKnown of [false,true]) {
        const flags={scanned:true,vesper_saw:alreadyKnown};
        const answer=await answerDialogue(turn("vesper",question,flags,{lang}),options);
        assert.match(answer.reply,dates[0]);
        if (!alreadyKnown) {assert.match(answer.reply,dates[1]);assert.match(answer.reply,/Bo/);}
        else assert.doesNotMatch(answer.reply,/two forks|to gafler/);
        assert.doesNotMatch(answer.reply,/Ren|this morning/);
        assert.equal(answer.clue,alreadyKnown?"":"vesper_saw");
      }
    }
  }
});
test("Bo follows the full pupil conversation without reissuing his testimony",async()=>{
  const transcript={
    en:["Hi Bo, when did you last see Mio?","Thank you. Do you know what is beyond the gate?","Not what I asked!","What is beyond the gate?","God dammit man! where is Mio!"],
    no:["Hei Bo, når så du Mio sist?","Takk. Vet du hva som er bak porten?","Det var ikke det jeg spurte om!","Hva er bak porten?","For faen, mann! Hvor er Mio!"]
  };
  for (const [lang,lines] of Object.entries(transcript)) {
    for (const options of [{},{apiKey:"unit",fetchModel:simulated("On Tuesday I put the chain on and saw him go through the laundry gate.",{intent:"case"})}]) {
      const history=[], flags={vesper_saw:true}, replies=[];
      for (const [i,line] of lines.entries()) {
        const answer=await answerDialogue(turn("bo",line,flags,{history,lang}),options);
        assert.equal(answer.clue,i===0?"bo_gate":"");
        if (answer.clue) flags[answer.clue]=true;
        if(i>0) {
          assert.ok(answer.delta>=0);
          if(i<4) assert.match(answer.reply,/laundry yard|vaskerigården/i);
          else assert.match(answer.reply,/wish I knew|skulle ønske/i);
          assert.doesNotMatch(answer.reply,/tuesday|tirsdag|chain back on|på kjedet/i);
          if (i===2) assert.match(answer.reply,/\?/);
          if (i===3) assert.doesNotMatch(answer.reply,/\?/);
        }
        history.push({speaker:"player",text:line},{speaker:"Bo",text:answer.reply});
        replies.push(answer.reply);
      }
      assert.equal(new Set(replies).size,5);
    }
  }
});
test("each resident carries a personal topic through two follow-ups in both classroom languages",async()=>{
  for (const actor of ["mio","iben","vesper","bo","ren","piff"]) {
    for (const lang of ["en","no"]) {
      const history=[], replies=[];
      const lines=lang==="en"?["Tell me about yourself.","Tell me more.","Go on."]:["Fortell om deg selv.","Fortell mer.","Hvilke andre ting vil du fortelle om deg selv?"];
      for (const line of lines) {
        const answer=await answerDialogue(turn(actor,line,{gate_open:true,vesper_saw:true},{history,lang,trust:4,scene:actor==="mio"?"home":"alley"}));
        assert.equal(answer.clue,"",actor+" personal conversation should earn no clue");
        assert.equal(answer.reply_source,"local");
        history.push({speaker:"player",text:line},{speaker:actor,text:answer.reply});replies.push(answer.reply);
      }
      assert.equal(new Set(replies).size,3,actor+" "+lang);
    }
  }
});
test("a model can voice earned testimony, answer a gate question and admit a limit",async()=>{
  const cases=[
    ["When did you last see Mio?",{vesper_saw:true},"Tuesday. Mio held my wheel while I fixed the chain. Then I watched him go through the laundry gate.","bo_gate"],
    ["What is beyond the gate?",{vesper_saw:true},"The laundry yard. I drop my empty crates there.",""],
    ["God dammit man! where is Mio!",{vesper_saw:true,bo_gate:true},"I don't know where he is now. I couldn't see him once he was past the gate.",""]
  ];
  for (const [line,flags,reply,expected] of cases) {
    const response=await answerDialogue(turn("bo",line,flags),{apiKey:"unit",fetchModel:simulated(reply,{intent:"case"})});
    assert.equal(response.clue,expected);assert.equal(response.reply,reply);assert.equal(response.reply_source,"ai");
  }
  const lie=await answerDialogue(turn("bo","What is behind the gate?",{bo_gate:true}),{apiKey:"unit",fetchModel:simulated("The laundry yard. I saw Mio inside.")});
  assert.equal(lie.reply_source,"authored");assert.doesNotMatch(lie.reply,/saw Mio inside/);
  const local=await ask("bo","What is inside the gate?",{bo_gate:true});
  assert.equal(local.reply_source,"local");
});
test("finding the kiosk early leaves the scanner to investigate; Ren identifies the laundry worker later",async()=>{
  const early=await ask("vesper","Who handed in the jacket?");
  assert.equal(early.clue,"");assert.match(early.reply,/locker beside my kiosk/);
  const ren=await ask("ren","Was it you who returned it?",{gate_open:true});
  assert.equal(ren.clue,"ren_witness");assert.match(ren.reply,/Thursday/);assert.match(ren.reply,/Tuesday/);
  const later=await ask("ren","Where did you find the jacket?",{gate_open:true,ren_witness:true});
  assert.equal(later.clue,"");assert.match(later.reply,/laundry/);assert.doesNotMatch(later.reply,/parts/);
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
