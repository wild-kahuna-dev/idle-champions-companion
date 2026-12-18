const fs = require("node:fs"), path = require("node:path");
const root = "C:/admin/games/idle-champions";
const defs = "C:/Program Files (x86)/Steam/steamapps/common/IdleChampions/IdleDragons_Data/StreamingAssets/downloaded_files/cached_definitions.json";
const d = JSON.parse(fs.readFileSync(defs,"utf8").replace(/^\uFEFF/,""));
const upgrades = Object.keys(d).filter(k=>k.startsWith("upgrade_defines")).flatMap(k=>d[k]).filter(t=>t.specialization_name);
const mapping = ["02_Asharra_Formation.md","01_Dragonborn_Formation.md","03_Speed_Farming_Formation.md"];
const lines = [];
for (const [i, file] of mapping.entries()) {
  const md = fs.readFileSync(path.join(root,file),"utf8");
  const table = md.split(/\r?\n/).slice(md.split(/\r?\n/).findIndex(l=>l.startsWith("| Seat |"))+2);
  const seats = new Set();
  for (const row of table) {
    if (!/^\| \d+ \|/.test(row)) break;
    const cols = row.split("|").map(s=>s.trim());
    const name = cols[2].replaceAll("*","");
    if (name==="—") continue;
    const hero = d.hero_defines.find(h=>h.name===name && h.seat_id===Number(cols[1]));
    if (!hero || seats.has(hero.seat_id)) throw Error(file+" invalid seat for "+name);
    seats.add(hero.seat_id);
    const text = cols[i===2?4:5];
    const offered = upgrades.filter(t=>t.hero_id===hero.id);
    const tiers = [...text.matchAll(/(\d+):\s+\*\*/g)];
    if (!tiers.length) throw Error("No tiers for "+name);
    for (const [j,tier] of tiers.entries()) {
      const part = text.slice(tier.index,tiers[j+1]?.index).trim().replace(/;$/,"");
      const level = Number(tier[1]);
      const opts = offered.filter(t=>t.required_level===level);
      const picks = [...part.matchAll(/\*\*(.*?)\*\*/g)].map(m=>m[1]);
      if (!opts.length || !picks.length || picks.some(n=>!opts.some(t=>t.specialization_name===n))) throw Error(name+" "+part);
      let advice = part.replace(/^\d+:\s*/,"").replaceAll("*","");
      if (name==="Jarlaxle") advice=picks[1]+" for gold or "+picks[0]+" for disguise. Check tooltip.";
      for (const t of opts) lines.push([i+1,hero.id,name,hero.seat_id,level,t.id,t.specialization_name,Number(picks.includes(t.specialization_name)),advice].join("\t"));
    }
  }
  if (seats.size!==10) throw Error(file+" unexpected champion count");
}
fs.writeFileSync(path.join(__dirname,"choices.tsv"),"\uFEFF"+lines.join("\r\n")+"\r\n");
console.log(lines.length+" options verified for 30 champions");
