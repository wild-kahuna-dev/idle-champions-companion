const fs=require('fs'),path=require('path');
const d=JSON.parse(fs.readFileSync('C:/Program Files (x86)/Steam/steamapps/common/IdleChampions/IdleDragons_Data/StreamingAssets/downloaded_files/cached_definitions.json','utf8').replace(/^\uFEFF/,''));
const members=[[],[],[],[]];
for(const p of JSON.parse(fs.readFileSync(path.join(__dirname,'Parties.json'),'utf8')).Parties)members[p.Id]=p.Team.map(m=>d.hero_defines.find(h=>h.id===m.Hero).name);
fs.writeFileSync(path.join(__dirname,'layout-rosters.tsv'),JSON.parse(fs.readFileSync(path.join(__dirname,'Parties.json'),'utf8')).Parties.map(p=>p.Team.map(m=>m.Hero).sort((a,b)=>a-b).join(',')).join('\r\n'));
const important=[[],['Asharra','Sentry','Tatyana','Korth','Qillek','Tyril','Avren','Sisaspia','Nordom','Freely'],['The Dark Urge','Karlach','Havilar','Mehen','Farideh','Donaar','Orkira','Makos','Lark','Arkhan'],['Hew Maan','Widdle','Briv','Shandie','Nahara','Deekin','Minsc','Ellywick','Melf','Jarlaxle']];
function plan(slots,p){
 const cols=Math.max(...slots.map(s=>s.col)), front=slots.map(t=>t.col===0);
 const team=important[p].filter(n=>members[p].includes(n)).concat(members[p].filter(n=>!important[p].includes(n))).slice(0,slots.length);
 if(team.length!==slots.length)return '';
 const index=Object.fromEntries(team.map((n,i)=>[n,i]));
 const score=pos=>{
  const at=name=>pos[index[name]], adj=(a,b)=>Number(slots[at(a)]?.adj.includes(at(b))||false);
  const col=n=>slots[at(n)]?.col??-10,degree=n=>slots[at(n)]?.adj.length??0;
  const tank=n=>front[at(n)]?1:0,inside=n=>Number(col(n)>0&&col(n)<cols);
  if(p===1)return 40*tank('Sentry')+30*tank('Tatyana')+20*inside('Asharra')+12*adj('Asharra','Sentry')+15*adj('Korth','Asharra')+20*Number(col('Korth')+1===col('Asharra'))+degree('Asharra')-degree('Tyril');
  if(p===2)return 35*tank('Karlach')+35*tank('Havilar')+20*inside('The Dark Urge')+16*Number(col('The Dark Urge')===1)+12*adj('The Dark Urge','Karlach')+10*adj('Mehen','Farideh')-16*adj('Makos','The Dark Urge')+6*inside('Makos')+6*Number(col('Donaar')<=col('The Dark Urge'))-4*adj('Farideh','The Dark Urge')-4*adj('Arkhan','The Dark Urge')+4*inside('Mehen');
  return 30*tank('Briv')+50*Number(col('Hew Maan')<=1)+9*degree('Hew Maan')+7*degree('Widdle')+4*adj('Widdle','Hew Maan')+3*inside('Widdle');
 };
 let best=-Infinity,order;
 for(let start=0;start<team.length;start++){
  const pos=team.map((_,i)=>(i+start)%team.length);
  let now=score(pos),changed=true;
  while(changed){
   changed=false;
   for(let a=0;a<pos.length;a++)for(let b=a+1;b<pos.length;b++){
    [pos[a],pos[b]]=[pos[b],pos[a]];
    const v=score(pos);
    if(v>now){now=v;changed=true}else [pos[a],pos[b]]=[pos[b],pos[a]];
   }
  }
  if(now>best){best=now;order=pos;}
 }
 const columns=[];
 for(let col=0;col<=cols;col++){
  const names=slots.map((s,i)=>({...s,name:team[order.indexOf(i)]})).filter(s=>s.col===col).sort((a,b)=>a.y-b.y).map(s=>s.name);
  columns.push((col===0?'Front':col===cols?'Rear':'Column '+(col+1))+'  /  '+names.join(', '));
 }
 return columns.join('|');
}
const layouts=new Map(),rows=[];
for(const a of d.adventure_defines){
 const c=d.campaign_defines.find(t=>t.id===a.campaign_id);
 const changes=[...(Array.isArray(a.game_changes)?a.game_changes:[]),...(Array.isArray(c?.game_changes)?c.game_changes:[])];
 const slots=changes.find(t=>t.type==='formation')?.formation;
 if(!Array.isArray(slots)||slots.length<9||slots.length>10||!slots.every(s=>Number.isInteger(s.col)&&Array.isArray(s.adj)))continue;
 const sig=JSON.stringify(slots);
 if(!layouts.has(sig))layouts.set(sig,[1,2,3].map(p=>plan(slots,p)));
 const restricted=changes.some(t=>/slot_escort|force_use_heroes|blocked_slot|disable_slot/.test(t.type));
 const plans=restricted?Array(3).fill('Restricted layout. Check locked slots and required champions in game.'):layouts.get(sig);
 rows.push([a.id,a.name.replace(/[\t\n\r]/g,' '),slots.length,...plans].join('\t'));
}
fs.writeFileSync(path.join(__dirname,'layouts.tsv'),'\uFEFF'+rows.join('\r\n'));
console.log(rows.length,'adventures',layouts.size,'layouts');
console.log(rows.find(r=>r.startsWith('1535\t')));
