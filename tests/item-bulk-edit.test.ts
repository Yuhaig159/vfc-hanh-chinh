import {beforeAll,afterAll,it,expect} from 'vitest';
import {randomUUID} from 'node:crypto';
import {createDatabase,seed,command,read,memberIds} from '../scripts/db-core.mjs';
let db:any,dir:any;
const actor=memberIds[0],get=(kind:string,p:any={})=>read(db,actor,kind,p);
const row=(i:any)=>({id:i.id,version:i.version,code:i.code,name:i.name,base_unit_id:i.base_unit_id,min_stock:Number(i.min_stock),is_active:i.is_active});
const items=async()=>(await get('directory')).items.sort((a:any,b:any)=>a.id.localeCompare(b.id));
async function reviewed(p:any){const r=await get('directory_impact',{operation:'directory.bulk_save',payload:p});return {...p,confirmation:'Tôi đồng ý',impact_token:r.token};}
const save=(rows:any[],key=randomUUID())=>reviewed({kind:'items',rows}).then(p=>command(db,actor,'directory.bulk_save',p,key));
async function failure(rows:any[]){try{await save(rows);throw Error('Unexpected success');}catch(e:any){expect(e.message).toBe('ITEM_BATCH_ROW_ERROR');return JSON.parse(e.detail);}}
beforeAll(async()=>{db=await createDatabase();await seed(db);dir=await get('directory');},90000);
afterAll(async()=>{await db?.close();});
it('requires membership, typed acceptance and a real reviewed impact',async()=>{
 const p={kind:'items',rows:[row((await items())[0])]};
 await expect(command(db,null,'directory.bulk_save',p)).rejects.toThrow('AUTH_REQUIRED');
 await expect(command(db,actor,'directory.bulk_save',p)).rejects.toThrow('CONFIRMATION_REQUIRED');
 await expect(command(db,actor,'directory.bulk_save',{...p,confirmation:'Tôi đồng ý',impact_token:'invented'})).rejects.toThrow('DIRECTORY_IMPACT_CHANGED');
});
it('rejects duplicate identifiers, missing items, unsupported fields and oversized batches',async()=>{
 const i=row((await items())[0]);
 await expect(save([i,i])).rejects.toThrow('VALIDATION');
 await expect(save([{...i,id:randomUUID()}])).rejects.toThrow('NOT_FOUND');
 await expect(save([{...i,spec:'not part of the editable table'}])).rejects.toThrow('VALIDATION');
 await expect(save(Array.from({length:501},()=>i))).rejects.toThrow('ITEM_BATCH_LIMIT');
});
it('saves multiple rows, retains hidden catalogue fields and leaves stock and old documents unchanged',async()=>{
 let all=await items();const first=all[0],second=all[1];
 await db.query("update public.items set spec='qa_Quy cách giữ nguyên',note='qa_Ghi chú giữ nguyên',qty_scale=2 where id=$1",[first.id]);all=await items();const before=all.find((i:any)=>i.id===first.id),balances=(await db.query('select * from public.stock_balances order by item_id,warehouse_id')).rows,snapshots=(await db.query('select item_id,item_name,item_code,unit_name from public.stock_document_lines order by id')).rows;
 const p=[{...row(before),name:'qa_Đã sửa nhanh thứ nhất',min_stock:12.5},{...row(second),name:'qa_Đã sửa nhanh thứ hai',min_stock:7}],impact=await get('directory_impact',{operation:'directory.bulk_save',payload:{kind:'items',rows:p}});
 expect(impact.items).toBe(2);expect(impact.references).toBeGreaterThan(0);
 const r=await save(p);expect(r.count).toBe(2);const saved=r.rows.find((i:any)=>i.id===first.id);expect(saved.version).toBe(before.version+1);expect(saved.spec).toBe(before.spec);expect(saved.note).toBe(before.note);expect(saved.qty_scale).toBe(2);expect(saved.group_id).toBe(before.group_id);
 expect((await db.query('select * from public.stock_balances order by item_id,warehouse_id')).rows).toEqual(balances);expect((await db.query('select item_id,item_name,item_code,unit_name from public.stock_document_lines order by id')).rows).toEqual(snapshots);
});
it('allows shared item codes in a confirmed bulk edit while preserving separate identities',async()=>{
 const all=await items(),before=all.slice(0,2),stock=(await db.query('select * from public.stock_balances order by item_id,warehouse_id')).rows;
 const saved=await save([{...row(before[0]),name:'qa_Same code first',code:all[2].code},{...row(before[1]),code:all[2].code.toLowerCase()}]);
 expect(saved.count).toBe(2);expect(new Set(saved.rows.map((i:any)=>i.id)).size).toBe(2);expect((await db.query('select * from public.stock_balances order by item_id,warehouse_id')).rows).toEqual(stock);
});
it('preserves base-unit guards and rolls back the batch on a forbidden unit change',async()=>{
 const all=await items(),first=all[0],second=all[1],unit=dir.units.find((u:any)=>u.id!==second.base_unit_id);
 const detail=await failure([{...row(first),name:'qa_Do not save first'},{...row(second),base_unit_id:unit.id}]);expect(detail.cause).toBe('BASE_UNIT_LOCKED');expect((await items()).slice(0,2)).toEqual(all.slice(0,2));
});
it('reports stale rows without overwriting newer data or saving other rows',async()=>{
 const all=await items(),p=[{...row(all[0]),name:'qa_Stale proposed name'},{...row(all[1]),name:'qa_Other pending name'}];
 await save([{...row(all[0]),name:'qa_Newer saved name'}]);const before=await items(),detail=await failure(p);expect(detail).toMatchObject({item_id:all[0].id,cause:'STALE_VERSION'});expect(await items()).toEqual(before);
});
it('rejects a changed impact after review, preserving pending row versions',async()=>{
 const all=await items(),p=await reviewed({kind:'items',rows:[{...row(all[0]),min_stock:99}]});
 await save([{...row(all[1]),min_stock:17}]);await expect(command(db,actor,'directory.bulk_save',p)).rejects.toThrow('DIRECTORY_IMPACT_CHANGED');expect((await items())[0].version).toBe(all[0].version);
});
it('replays the same accepted request once without duplicate writes or audit records',async()=>{
 const first=(await items())[0],p=await reviewed({kind:'items',rows:[{...row(first),min_stock:18}]}),key=randomUUID();
 const a=await command(db,actor,'directory.bulk_save',p,key),b=await command(db,actor,'directory.bulk_save',p,key);expect(b).toEqual(a);expect((await items())[0].version).toBe(first.version+1);
});
it('enforces numeric and unit validation even when bypassing frontend validation',async()=>{
 const first=(await items())[0];for(const patch of [{min_stock:-1},{min_stock:0.0001},{min_stock:1000000001},{base_unit_id:randomUUID()},{code:''},{name:''}]){const detail=await failure([{...row(first),...patch}]);expect(['VALIDATION','UNIT_NOT_CONVERTIBLE']).toContain(detail.cause);}
 expect((await items())[0]).toEqual(first);
});
it('can change unused base units and item status while preserving non-table fields',async()=>{
 const p={kind:'items',code:'QA-UNUSED-BULK',name:'qa_Chưa có phát sinh',base_unit_id:dir.units[0].id,spec:'qa_Giữ quy cách',note:'qa_Giữ ghi chú',qty_scale:1};const review=await get('directory_impact',{operation:'directory.save',payload:p}),created=await command(db,actor,'directory.save',{...p,confirmation:'Tôi đồng ý',impact_token:review.token});
 const current=(await items()).find((i:any)=>i.id===created.id),saved=(await save([{...row(current),base_unit_id:dir.units[1].id,is_active:false}])).rows[0];expect(saved.base_unit_id).toBe(dir.units[1].id);expect(saved.is_active).toBe(false);expect(saved.spec).toBe(p.spec);expect(saved.note).toBe(p.note);expect(saved.qty_scale).toBe(1);
});
