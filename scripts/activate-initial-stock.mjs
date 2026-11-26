import {readFile,writeFile,cp,access,mkdir} from 'node:fs/promises';
import {resolve,relative,isAbsolute} from 'node:path';
import {createHash} from 'node:crypto';
import {createDatabase,root} from './db-core.mjs';
import {initialInventory,initializeStock} from './initialize-stock.mjs';
// Stop the web/database processes before running. The previous database is kept
// intact and the active profile switches only after initialization succeeds.
const localRoot=resolve(root,'.local');
let profile;try{profile=JSON.parse(await readFile(resolve(localRoot,'database-profile.json'),'utf8'));}catch(e){if(e.code!=='ENOENT')throw e;}
if(profile?.stock_mode==='initial'){console.log('Initial inventory is already active. No data changed.');process.exit(0);}
try{if((await fetch('http://127.0.0.1:54329/health',{signal:AbortSignal.timeout(1000)})).ok)throw new Error('Stop the local database before initializing');}catch(e){if(e.message==='Stop the local database before initializing')throw e;}
const evidence=JSON.parse(await readFile(resolve(localRoot,'source-data/two-warehouses.json'),'utf8'));
for(const source of evidence.sources){const hash=createHash('sha256').update(await readFile(resolve(root,source.file))).digest('hex');if(hash!==source.sha256)throw new Error('Input data changed; refresh the validated data first');}
const data=initialInventory(evidence);
if(data.rows.length!==180||data.rows.filter(r=>r.warehouse==='main').length!==127||data.rows.filter(r=>r.warehouse==='secondary').length!==53)throw new Error('Unexpected inventory counts');
const suffix=new Date().toISOString().replace(/[^0-9]/g,'').slice(0,17),directory='postgres-initial-'+suffix;
const previous=resolve(localRoot,profile?.database_dir??'postgres'),destination=resolve(localRoot,directory);
for(const target of [previous,destination]){const path=relative(localRoot,target);if(path.startsWith('..')||isAbsolute(path)||!path)throw new Error('Unsafe database location');}
await access(previous);await mkdir(localRoot,{recursive:true});
try{await access(destination);throw new Error('Destination already exists');}catch(e){if(e.code!=='ENOENT')throw e;}
await cp(previous,destination,{recursive:true,errorOnExist:true,force:false});
const db=await createDatabase(destination);let result;
try{result=await initializeStock(db,data,{replaceExisting:true});const balances=(await db.query('select i.name,b.warehouse_id,b.on_hand from public.stock_balances b join public.items i on i.id=b.item_id')).rows;if(balances.length!==180)throw new Error('Incorrect initialized balances');for(const r of data.rows)if(Number(balances.find(b=>b.name===r.name&&b.warehouse_id===r.warehouse)?.on_hand)!==r.quantity)throw new Error('Balance verification failed');}finally{await db.close();}
await writeFile(resolve(localRoot,'initial-inventory-verification.json'),JSON.stringify({at:new Date().toISOString(),date:data.as_of,result,previous_database:relative(localRoot,previous),active_database:directory,digest:data.digest},null,2));
await writeFile(resolve(localRoot,'database-profile.json'),JSON.stringify({database_dir:directory,stock_mode:'initial',as_of:data.as_of},null,2));
console.log(JSON.stringify({active:true,date:data.as_of,...result,previous_database_preserved:true}));
