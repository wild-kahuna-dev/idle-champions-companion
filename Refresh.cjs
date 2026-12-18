const fs=require('fs'),path=require('path'),cp=require('child_process');
process.chdir(__dirname);
const dir=path.join(process.env.USERPROFILE,'Downloads');
const old=JSON.parse(fs.readFileSync('Catalog.json','utf8'));
const exportsFound=fs.readdirSync(dir).filter(n=>/^idle_champions_user_details( \(\d+\))?\.json$/i.test(n)).map(n=>path.join(dir,n)).filter(f=>fs.lstatSync(f).isFile()).map(f=>[f,Math.floor(fs.statSync(f).mtimeMs)]).sort((a,b)=>b[1]-a[1]);
if(!exportsFound.length||exportsFound[0][1]<=old.Modified)process.exit(0);
const result=cp.spawnSync(process.execPath,['Build-Catalog.cjs','C:/Program Files (x86)/Steam/steamapps/common/IdleChampions/IdleDragons_Data/StreamingAssets/downloaded_files/cached_definitions.json',exportsFound[0][0]],{windowsHide:true,timeout:15000});
process.exit(result.status===0?0:2);
