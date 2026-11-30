import {mkdir, writeFile} from "node:fs/promises";
import {randomInt} from "node:crypto";
import {join} from "node:path";
import {answerDialogue} from "../server/dialogue.mjs";

// Run with node --env-file=<approved server env file> tools/compare-dialogue.mjs <results directory>.
// Only fictional pupil messages go to the API. Each actor has an independent, growing history.
const directory=process.argv[2];
if (!directory || !process.env.OPENAI_API_KEY) throw Error("Supply an output directory and the game server's OPENAI_API_KEY.");
const episodes=[
  {actor:"bo",scene:"alley",lang:"en",flags:{scanned:true,vesper_saw:true},questions:[
    "Did Mio ever make you laugh?", "Why do you still remember that?", "Hang on. Last time you saw him, where did he go?", "I mean, what could YOU actually see on the other side?"]},
  {actor:"vesper",scene:"kiosk",lang:"no",flags:{scanned:true},questions:[
    "Hva gjør du når siste kunde endelig har gått?", "Det høres ut som du trenger litt fred. Var det sånn du mente det?", "Jeg blander dagene. Var det Mio som leverte jakka på torsdag?", "Men du snakket faktisk med ham tidligere i uka, sant?"]},
  {actor:"iben",scene:"street",lang:"en",flags:{scanned:true},questions:[
    "You keep checking your phone. Want me to hold it for a bit?", "I miss him too. Can we just sit a minute?", "his card lit up when i held it. how can it say hes here?", "Okay. If I freeze when we talk to Vesper, what would you do?"]},
  {actor:"piff",scene:"kiosk",lang:"en",flags:{scanned:true},questions:[
    "Do patrol robots ever get a day off?", "Is that your answer or what somebody programmed you to say?", "My friend is missing and his card still works. Would that count as seeing him?", "Say it like I'm thirteen. What should I write down?"]},
  {actor:"ren",scene:"yard",lang:"no",flags:{gate_open:true},questions:[
    "Kan vi sitte litt først? Du ser helt utslitt ut.", "Hvordan er det å jobbe om natta her egentlig?", "Nå vil jeg gjerne høre hva du selv så den tirsdagen.", "Du trenger ikke si alt en gang til. Hva kan vi gjøre for deg nå?"]}
];
const models=["gpt-5.4-mini","gpt-5.4"];
await mkdir(directory,{recursive:true});
const traces=Object.fromEntries(models.map(m=>[m,[]]));
async function episodeRun(model,episode){
  const turns=[],history=[],flags={...episode.flags};let trust=2;
  for(const text of episode.questions){
    let usage=null;
    const start=Date.now();
    const a=await answerDialogue({actor:episode.actor,scene:episode.scene,lang:episode.lang,flags,trust,text,history},{
      model,apiKey:process.env.OPENAI_API_KEY,onUsage:u=>{usage=u;}
    });
    turns.push({text,reply:a.reply,source:a.reply_source,mode:a.mode,clue:a.clue,ms:Date.now()-start,
      input:usage?.input_tokens??0,cached:usage?.input_tokens_details?.cached_tokens??0,output:usage?.output_tokens??0});
    history.push({speaker:"player",text},{speaker:episode.actor,text:a.reply});
    if(a.clue)flags[a.clue]=true;
    trust+=a.delta;
  }
  return turns;
}
const blind=[],key={};
for(const e of episodes){
  const order=randomInt(2)?models:[...models].reverse();
  const pair=await Promise.all(order.map(m=>episodeRun(m,e)));
  key[e.actor]={A:order[0],B:order[1]};
  blind.push({actor:e.actor,turns:e.questions.map((q,i)=>({pupil:q,A:pair[0][i].reply,B:pair[1][i].reply}))});
  order.forEach((m,i)=>traces[m].push({actor:e.actor,turns:pair[i]}));
  await writeFile(join(directory,"blind.json"),JSON.stringify(blind,null,2));
  await writeFile(join(directory,"results.json"),JSON.stringify({key,traces},null,2));
  console.log(e.actor,pair.map(rows=>rows.filter(row=>row.mode==="ai").length).join("/"));
}
