import canon from "../game/resident_memories.json" with {type:"json"};

const compile = topic => ({...topic, words:new RegExp(topic.pattern,"iu")});
const dossiers = Object.fromEntries(Object.entries(canon)
  .filter(([id]) => id !== "grief")
  .map(([id,bio]) => [id,{...bio,topics:bio.topics.map(compile)}]));
const grief = compile(canon.grief);
const normalize = value => String(value ?? "").toLowerCase().replace(/[’‘]/gu, "'").replace(/[^\p{L}\p{N}']+/gu, " ").trim();
const askingMore = /^(?:(?:can you |could you |please )?(?:tell me more|go on|keep going|say more|continue)|what else|why|really|and then|more|(?:kan du )?(?:fortell(?:e)?(?: meg)?(?: litt)? mer|si mer|fortsette?)|hvorfor|hva mer|virkelig)$/u;
const introduction = /\b(?:about yourself|who are you|your story|what are you like|what do you like|om deg selv|om deg sjøl|hvem er du|historien din|hva liker du)\b/u;
const pause = /^(?:(?:sorry|unnskyld|beklager) )?(?:wait(?: a (?:sec|second|minute))?|hold on|one (?:sec|second|moment)|let me finish|i wasn't finished|i was still talking|(?:to )?interrupt|(?:for å )?avbryte|vent(?: litt| et øyeblikk)?|ett øyeblikk|la meg snakke ferdig|jeg var ikke ferdig)(?: please| takk)?$/u;
const pupil = speaker => ["player","student","you","user","spiller","du"].includes(normalize(speaker));
function personalTopics(turn) {
  const bio = Object.hasOwn(dossiers,turn.actor) && dossiers[turn.actor];
  if (!bio || (turn.actor === "ren" && !turn.flags?.gate_open)) return [];
  if (turn.actor === "iben" && turn.scene === "home" && !turn.flags?.scanned) return [];
  if (turn.actor === "iben" && turn.flags?.ren_witness) return [bio.topics[0],bio.topics[1],grief];
  return bio.topics;
}

function historySubject(turn, topics) {
  // A short follow-up belongs to the most recent exchange. Don't revive a
  // personal topic from before a subsequent interview about the case.
  const prior = turn.history ?? [];
  for (let i = prior.length - 1; i >= 0; i--) {
    const row = prior[i];
    const text = normalize(row?.text);
    if (pupil(row?.speaker)) {
      return topics.find(topic => topic.words.test(text)) ?? (introduction.test(text) ? topics[0] : null);
    }
    if (normalize(row?.speaker) !== turn.actor) continue;
    for (const topic of topics) {
      for (const memory of [topic.first,topic.more,topic.privateMemory]) {
        if ([memory.en,memory.no].some(value => normalize(value) === text)) return topic;
      }
    }
  }
  return null;
}

export function backgroundFor(turn) {
  const topics = personalTopics(turn);
  if (!topics.length) return "";
  const bio = dossiers[turn.actor];
  const current = normalize(turn.text);
  const direct = topics.find(topic => topic.words.test(current)) ?? (askingMore.test(current) ? historySubject(turn,topics) : null);
  const notes = topics.map(topic => {
    const details = [topic.first.en];
    if (direct === topic) {
      details.push(topic.more.en);
      if (turn.trust >= 3) details.push(topic.privateMemory.en);
    }
    return topic.name + " — " + details.join(" ");
  });
  const trust = turn.trust < 0 ? "Keep answers short. A respectful new question deserves a fresh answer." :
    "Offer one related memory at a time. Follow the pupil's train of thought, and answer before asking them anything back.";
  return [bio.voice,bio.limit,trust,...notes].join("\n");
}

export function personalReplyFor(turn) {
  const topics = personalTopics(turn);
  if (!topics.length) return null;
  const lang = turn.lang === "no" ? "no" : "en";
  const text = normalize(turn.text);
  if (pause.test(text)) return dossiers[turn.actor].pause[lang];
  const topic = topics.find(item => item.words.test(text)) ??
    (introduction.test(text) ? topics[0] : askingMore.test(text) ? historySubject(turn,topics) : null);
  if (!topic) return null;
  const prior = (turn.history ?? []).filter(row => normalize(row?.speaker) === turn.actor).map(row => normalize(row.text));
  const memories = [topic.first,topic.more];
  if (turn.trust >= 3) memories.push(topic.privateMemory);
  const next = memories.find(memory => ![memory.en,memory.no].some(value => prior.includes(normalize(value))));
  return next?.[lang] ?? null;
}
