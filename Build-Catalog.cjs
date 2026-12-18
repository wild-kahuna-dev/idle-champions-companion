const fs=require("fs"),path=require("path");
process.chdir(__dirname);
const read=f=>JSON.parse(fs.readFileSync(f,"utf8").replace(/^\uFEFF/,""));
const d=read(process.argv[2]||"C:/Program Files (x86)/Steam/steamapps/common/IdleChampions/IdleDragons_Data/StreamingAssets/downloaded_files/cached_definitions.json");
const source=process.argv[3]||path.join(process.env.USERPROFILE,"Downloads/idle_champions_user_details.json");
const x=read(source).details;
if(!Array.isArray(x.heroes)||!x.heroes.length||!Array.isArray(x.loot)||!x.loot.length||!x.modron_saves) throw Error("Incomplete account export");
const account=require("crypto").createHash("sha256").update(String(x.heroes[0].user_id)).digest("hex");
if(!x.heroes[0].user_id || (fs.existsSync("Catalog.json")&&read("Catalog.json").Account&&read("Catalog.json").Account!==account))throw Error("Account mismatch");
const all=key=>Object.keys(d).filter(k=>k.startsWith(key+"_")).flatMap(k=>d[k]);
const upgrades=all("upgrade_defines").filter(o=>o.specialization_name),items=all("loot_defines");
const byId=(arr,id)=>arr.find(o=>o.id===id);
const heroes=d.hero_defines.filter(h=>h.seat_id>=1&&h.seat_id<=12).map(h=>{
 const owned=Object.values(x.heroes).some(t=>+t.hero_id===h.id&&+t.owned);
 const gear=Array.from({length:6},(_,i)=>{
  const l=Object.values(x.loot).find(t=>+t.hero_id===h.id&&+t.slot_id===i+1);
  const def=items.find(t=>t.hero_id===h.id&&t.slot_id===i+1&&t.rarity===(l?+l.rarity:4));
  const Level=l?+l.enchant+1:0, Max=+(Array.isArray(def?.max_level)?def.max_level[+l?.gild]:def?.max_level)||0;
  const step=Level<100?25:100;
  const Goal=Level?Math.max(Level,Math.min(Max||999999,(Math.floor(Level/step)+1)*step)):0;
  return {Slot:i+1,Name:l&&def?def.name:"Slot "+(i+1),Level,Goal,Max,Rarity:+l?.rarity||0,Gild:+l?.gild||0,Priority:([[75,4],[58,4]].some(([id,slot])=>id===h.id&&slot===i+1)&&Level)?1:0};
 });
 return {Id:h.id,Name:h.name,Seat:h.seat_id,Owned:owned,Gear:gear,Options:upgrades.filter(t=>t.hero_id===h.id).map(t=>({Id:t.id,Level:t.required_level,Name:t.specialization_name}))};
});
const missions=d.adventure_defines.map(a=>{
 const c=byId(d.campaign_defines,a.campaign_id);
 const base=byId(d.adventure_defines,a.variant_adventure_id);
 return {Id:a.id,Campaign:a.campaign_id,Name:(a.name==="Free Play"&&base?base.name+" • Free Play":a.name)+"  ["+a.id+"]",CampaignName:c?.name||"Other",Free:a.repeatable&&/free play/i.test(a.name)};
});
const cores=Object.values(x.modron_saves).map(t=>{
 const c=d.modron_core_defines.find(c=>c.core_id==t.core_id);
 const Nodes=[];
 // Minimum area of the board that needs to be unlocked, assuming freely available pipes.
 const grid=c.grid_base.map((row,y)=>row.map((v,x)=>{
   const tile=d.modron_tile_defines.find(t=>t.tile_id==v);
   return {tile,level:+c.grid_levels[y][x],ports:+v===0?[1,1,1,1]:tile?.ports||[],at:tile?.name.includes("Generator")?1:Infinity};
 }));
 let changed=true;
 while(changed){
   changed=false;
   grid.forEach((row,y)=>row.forEach((cell,x)=>{
     if(!isFinite(cell.at)||cell.tile?.name.includes("Endpoint"))return;
     [[-1,0],[0,-1],[1,0],[0,1]].forEach(([dx,dy],i)=>{
       const to=grid[y+dy]?.[x+dx];
       if(!to||!cell.ports[i]||!to.ports[(i+2)%4])return;
       const level=Math.max(cell.at,to.level);
       const route=(cell.path||[[x+1,y+1]]).concat([[x+dx+1,y+dy+1]]);
       if(level<to.at||(level===to.at&&to.path&&route.length<to.path.length)){to.at=level;to.path=route;changed=true;}
     });
   }));
 }
 c.grid_base.forEach((row,y)=>row.forEach((tile,col)=>{
 const def=d.modron_tile_defines.find(a=>a.tile_id==tile);
 if(def&&/Automation|Endpoint|Generator/.test(def.name))Nodes.push({Route:(grid[y][col].path||[]).map(pt=>pt.join(",")).join("  >  "),X:col+1,Y:y+1,Unlock:isFinite(grid[y][col].at)?grid[y][col].at:"?",Name:def.name.replace(/^Endpoint Component ?/,"").replace(/[()]/g,"")});
 }));
 Nodes.sort((a,b)=>{const rank=n=>/Automation/.test(n.Name)?0:/Speed|Quest|Unaffiliated/.test(n.Name)?1:2;return rank(a)-rank(b)||a.Unlock-b.Unlock;});
 return {Nodes,Area:+t.area_goal,Id:+t.core_id,Name:c.properties.name,Party:+t.instance_id,Level:1+c.exp_thresholds.filter(v=>v<=+t.exp_total).length};
});
const pots=d.buff_defines.filter(t=>/^(Small|Medium|Large|Huge) Potion of /.test(t.name)).map(t=>({Id:t.id,Name:t.name,Qty:+(Object.values(x.buffs).find(v=>+v.buff_id==t.id)?.inventory_amount||0)}));
if(heroes.flatMap(h=>h.Gear).filter(g=>g.Level).length!==x.loot.length)throw Error("Unmapped item");
const catalog={Account:account,Modified:Math.floor(fs.statSync(source).mtimeMs),Items:x.loot.length,Heroes:heroes,Missions:missions,Cores:cores,Potions:pots,Snapshot:fs.statSync(source).mtime.toLocaleDateString("en-US")};

const tsv=rows=>"\uFEFF"+rows.map(row=>row.map(a=>String(a).replace(/[\t\n\r]/g," ")).join("\t")).join("\r\n");
fs.writeFileSync("Options.tsv",tsv(heroes.flatMap(h=>h.Options.map(o=>[h.Id,h.Name,h.Seat,o.Level,o.Id,o.Name]))));
fs.writeFileSync("Missions.tsv",tsv(missions.map(m=>[m.Id,m.Campaign,m.Name,Number(m.Free)])));
if(!fs.existsSync("Parties.json")){
 const old=fs.existsSync("choices.tsv") ? fs.readFileSync("choices.tsv","utf8").trim().split(/\r?\n/).map(a=>a.split("\t")) : [];
 const Parties=[1,2,3].map(Id=>{
 const rows=old.filter(r=>+r[0]===Id);
 const Team=[...new Set(rows.map(t=>+t[1]))].map(Hero=>{
  const g=rows.filter(t=>+t[1]===Hero);
  const Specs=[...new Set(g.map(t=>+t[4]))].map(Level=>{
   const opts=g.filter(t=>+t[4]===Level&&+t[7]);
   return {Level,Choice:opts.length===1?+opts[0][5]:0};
  });
  return {Hero,Specs,Cap:0};
 });
 if (!Team.length) { const starter=heroes.filter(h=>h.Owned)[Id-1]||heroes.find(h=>h.Owned); if(!starter)throw Error("No owned champion in export"); Team.push({Hero:starter.Id,Specs:[],Cap:0}); }
 return {Id,Name:["","Asharra","Dragonborn / Tiefling","Speed farming"][Id],Team,Core:[0,6,1,3][Id],Goal:0,Mission:0,Map:0,Favorite:0,Strict:0,RequireCore:0,Interval:10,Plans:[],Budgets:[]};
 });
 fs.writeFileSync("Parties.json",JSON.stringify({Version:1,Parties},null,2));
}
console.log(heroes.length,missions.filter(m=>m.Free).length,cores.length,pots.length,catalog.Items);

fs.writeFileSync("Potions.tsv",tsv(pots.map(t=>[t.Id,t.Name])));

fs.writeFileSync("Catalog.next",JSON.stringify(catalog));fs.renameSync("Catalog.next","Catalog.json");
