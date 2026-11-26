import {readFile,mkdir,writeFile} from 'node:fs/promises';
import {createHash} from 'node:crypto';
import {resolve} from 'node:path';
import {root} from './db-core.mjs';

// Converts the verified read-only analysis to a private review dataset, never a ledger seed.
export function sourceBatchHash(data){const {prepared_at,...evidence}=data;return createHash('sha256').update(JSON.stringify(evidence)).digest('hex');}
export async function stageWarehouseSources(db){
 const file=resolve(root,'.local/source-data/two-warehouses.json');
 let data;try{data=JSON.parse(await readFile(file,'utf8'));}catch(e){if(e.code==='ENOENT')return;throw e;}
 // Preparing the same sources again must retain all existing human confirmations.
 if((await db.query("select hash from public.warehouse_source_batches where data-'prepared_at'=$1::jsonb-'prepared_at' limit 1",[JSON.stringify(data)])).rows.length)return;
 const hash=sourceBatchHash(data);
 await db.query('insert into public.warehouse_source_batches(hash,data) values($1,$2::jsonb) on conflict(hash) do nothing',[hash,JSON.stringify(data)]);
}
if(process.argv.includes('--prepare')){
 const dir=resolve(root,'.local/analysis/two-warehouses');
 const [cut,analysis,sources]=await Promise.all(['cutoff-analysis','analysis','source-extract'].map(async n=>JSON.parse(await readFile(resolve(dir,n+'.json'),'utf8'))));
 for(const source of sources){const hash=createHash('sha256').update(await readFile(source.path)).digest('hex');if(hash!==source.sha256)throw new Error('Source file changed: '+source.file);}
 const norm=s=>String(s??'').normalize('NFKC').replace(/\s+/g,' ').trim().toLocaleLowerCase('vi');
 const rows=cut.inventory_candidates.flatMap(inv=>inv.rows.map(r=>{
  const id=`${r.warehouse}-${r.sheet==='Tổng áo'?'shirt':'general'}-${r.row}`;
  const shirt=r.name.match(/^Áo (nam|nữ) tay (dài|ngắn) (\d+)$/i);
  return {...r,id,file:inv.file,source_cell:`${inv.sheet}!${inv.sheet==='Tổng áo'||r.warehouse==='secondary'?'B':'C'}${r.row}`,proposed_opening:Number(r.candidate_cutoff_if_opening_precedes_history),proposed_closing:Number(r.candidate_end),gender:shirt?.[1]??null,sleeve:shirt?.[2]??null,size:shirt?.[3]??null,flags:[...(r.name==='Bao thư nhỏ'?['summary_gap']:[]),...(Number(r.candidate_end)<0?['negative']:[])]};
 }));
 const history=analysis.details.flatMap(d=>d.records.map(r=>{
  const warehouse=d.source.startsWith('001')?'main':'secondary';
  const shirt=d.sheet.includes('áo');const receipt=d.sheet==='NK'||d.sheet==='Nhập kho áo';
  const candidates=rows.filter(x=>x.warehouse===warehouse&&(x.sheet==='Tổng áo')===shirt&&norm(x.name)===norm(r.item));
  return {id:`${warehouse}-${d.sheet}-${r.row}`,warehouse,file:d.source,sheet:d.sheet,row:r.row,date:r.date,person:r.person,role:r.role_or_department,item:r.item,item_id:candidates.length===1?candidates[0].id:null,qty:Number(r.qty),type:receipt?'receipt':'issue',purpose:r.purpose,recipient:shirt&&!receipt?r.extra_i:null,reference:shirt&&!receipt?r.extra_j:warehouse==='secondary'&&!receipt?r.extra_i:null,note:shirt&&!receipt?r.extra_k:receipt?r.extra_j:warehouse==='main'?r.extra_i:r.extra_j,archived:r.date<=cut.cutoff,zero:Number(r.qty)===0};
 }));
 if(rows.length!==180||history.length!==283)throw new Error('Unexpected source counts');
 const data={cutoff:cut.cutoff,prepared_at:new Date().toISOString(),sources:sources.map(s=>({file:s.file,sha256:s.sha256})),rows,history,issues:[{id:'envelope',title:'Bao thư nhỏ: lệch 1.230',description:'Bảng tổng hợp ghi tồn 8.158; tính từ lịch sử còn 6.928. Cần xác nhận số tồn tại ngày chốt.',item_id:rows.find(r=>r.name==='Bao thư nhỏ').id},{id:'shirt-total',title:'Tổng tồn đầu áo bỏ sót 9',description:'Ô C58 cộng 584, trong khi cộng đủ các dòng là 593. Bản đối chiếu dùng từng dòng.'},{id:'negative',title:'Áo nữ tay dài 43: tồn tính −1',description:'Chốt tính thử là 0; xuất thêm 1 ngày 23/11/2026. Cần bổ sung căn cứ hoặc sửa dòng nguồn trước khi ghi sổ.',item_id:rows.find(r=>r.name==='Áo nữ tay dài 43').id}]};
 await mkdir(resolve(root,'.local/source-data'),{recursive:true});await writeFile(resolve(root,'.local/source-data/two-warehouses.json'),JSON.stringify(data));console.log(`Prepared private source review: ${rows.length} items, ${history.length} movements`);
}
