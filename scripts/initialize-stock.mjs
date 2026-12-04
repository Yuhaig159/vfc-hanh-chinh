import {createHash,randomUUID} from 'node:crypto';
const uuid=value=>{const h=createHash('sha256').update(value).digest('hex');return `${h.slice(0,8)}-${h.slice(8,12)}-4${h.slice(13,16)}-a${h.slice(17,20)}-${h.slice(20,32)}`;};
export function initialInventory(data){
 const rows=data.rows.map((r,n)=>({id:uuid('vfc-initial-stock:'+r.id),code:'VT-'+String(n+1).padStart(4,'0'),name:r.name.trim(),group:r.group,warehouse:r.warehouse,quantity:Number(r.summary_closing),gender:r.gender??null,sleeve:r.sleeve??null,size:r.size??null}));
 if(!rows.length||rows.some(r=>!r.name||!['main','secondary'].includes(r.warehouse)||!Number.isFinite(r.quantity)||Math.abs(r.quantity)>1_000_000_000))throw new Error('Invalid initial inventory');
 if(new Set(rows.map(r=>r.id)).size!==rows.length)throw new Error('Duplicate initial inventory identifiers');
 return {as_of:'2026-11-26',rows,digest:createHash('sha256').update(JSON.stringify(rows)).digest('hex')};
}
/** @param {any} db @param {any} data @param {{actor?:string,replaceExisting?:boolean}} [options] */
export async function initializeStock(db,data,{actor,replaceExisting=false}={}){
 return db.transaction(async tx=>{
  await tx.exec('select pg_advisory_xact_lock(72761)');
  const existing=(await tx.query("select value from public.app_settings where key='initial_stock_digest'")).rows[0]?.value;
  if(existing){if(existing!==data.digest)throw new Error('Initial inventory already set to a different dataset');return {unchanged:true,count:data.rows.length};}
  if(!replaceExisting&&(await tx.query('select 1 from public.stock_ledger limit 1')).rows.length)throw new Error('Refusing to replace an existing ledger');
  const allocations=(await tx.query("select to_regclass('public.allocation_deliveries') present")).rows[0].present;
  if(allocations&&(await tx.query('select 1 from public.allocation_deliveries union all select 1 from public.allocation_recipes limit 1')).rows.length)throw new Error('Refusing to replace stock linked to allocation data');
  const cycleTables=['allocation_cycle_choices','allocation_cycle_reservations','allocation_cycle_order_lines','allocation_cycle_receipts','allocation_cycle_handover_lines','allocation_cycle_handovers','allocation_cycle_exchanges','allocation_cycle_orders'];
  const cyclePresent=(await tx.query("select to_regclass('public.allocation_cycle_orders') present")).rows[0].present;
  if(cyclePresent){for(const table of cycleTables)if((await tx.query('select 1 from public.'+table+' limit 1')).rows.length)throw new Error('Refusing to replace stock linked to annual planning data');}
  if(!actor)actor=(await tx.query('select user_id from public.app_members where is_active order by user_id limit 1')).rows[0]?.user_id;
  if(!actor)throw new Error('An active member is required');
  await tx.query("select set_config('request.jwt.claim.sub',$1,true)",[actor]);
  const archive={};
  const tables=['stock_documents','stock_document_lines','stock_ledger','stock_balances','stock_periods','stock_period_snapshots','stock_counts','stock_count_lines','items','item_groups','item_unit_conversions'];
  for(const table of tables)archive[table]=(await tx.query(`select coalesce(jsonb_agg(to_jsonb(t)),'[]') data from public.${table} t`)).rows[0].data;
  archive.audit=(await tx.query("select coalesce(jsonb_agg(to_jsonb(t)),'[]') data from public.audit_events t where object_type in('stock','count','period','items','groups','conversions','source_review')")).rows[0].data;
  archive.attachments=(await tx.query("select coalesce(jsonb_agg(to_jsonb(t)),'[]') data from public.attachments t where object_type='stock'")).rows[0].data;
  await tx.query('insert into private.initial_stock_archive(reason,payload) values($1,$2::jsonb)',['Khởi tạo tồn kho theo số chốt ngày 26/11/2026',JSON.stringify(archive)]);
  await tx.exec('truncate '+(cyclePresent?cycleTables.map(t=>'public.'+t).join(',')+',':'')+(allocations?'public.allocation_deliveries,':'')+'public.stock_initial_records,public.stock_count_lines,public.stock_counts,public.stock_period_snapshots,public.stock_periods,public.stock_ledger,public.stock_balances,public.stock_document_lines,public.stock_documents,public.item_unit_conversions,public.items,public.item_groups restart identity');
  await tx.exec("alter table public.audit_events disable trigger audit_immutable;delete from public.audit_events where object_type in('stock','count','period','items','groups','conversions','source_review');alter table public.audit_events enable trigger audit_immutable;");
  await tx.exec("delete from public.attachments where object_type='stock';delete from public.operation_requests where op_type like 'stock.%' or op_type like 'count.%' or op_type like 'period.%' or op_type='source.review';delete from public.doc_counters where prefix in('NK','XK','NL','TD','DC','CK','DP','KK');");
  const unit=(await tx.query("insert into public.units(code,name) values('DV','Đơn vị') on conflict(code) do update set code=excluded.code returning id")).rows[0].id;
  const groups=new Map();for(const name of new Set(data.rows.map(r=>r.group))){const id=uuid('vfc-initial-group:'+name);await tx.query('insert into public.item_groups(id,name) values($1,$2)',[id,name]);groups.set(name,id);}
  const docs={};
  for(const warehouse of ['main','secondary']){const id=randomUUID();const docNo=(await tx.query("select private.next_code('TD',$1::date) code",[data.as_of])).rows[0].code;await tx.query("insert into public.stock_documents(id,doc_no,doc_type,status,business_date,business_time,note,posted_at,posted_by,warehouse_id,is_initial_snapshot) values($1,$2,'opening','posted',$3::date,'00:00','Tồn ban đầu chốt ngày 26/11/2026',now(),$4,$5,true)",[id,docNo,data.as_of,actor,warehouse]);docs[warehouse]={id,line:0};}
  for(const r of data.rows){
   await tx.query('insert into public.items(id,code,name,group_id,base_unit_id,qty_scale,min_stock) values($1,$2,$3,$4,$5,3,0)',[r.id,r.code,r.name,groups.get(r.group),unit]);
   await tx.query('insert into public.stock_initial_records(item_id,warehouse_id,quantity,as_of,gender,sleeve,size) values($1,$2,$3,$4,$5,$6,$7)',[r.id,r.warehouse,r.quantity,data.as_of,r.gender,r.sleeve,r.size]);
   await tx.query('insert into public.stock_balances(item_id,warehouse_id,on_hand) values($1,$2,$3)',[r.id,r.warehouse,r.quantity]);
   if(r.quantity!==0){const d=docs[r.warehouse];d.line++;const lineId=randomUUID();await tx.query("insert into public.stock_document_lines(id,document_id,line_no,item_id,item_code,item_name,qty_input,unit_id,unit_name,factor,qty_base,initial_quantity) values($1,$2,$3,$4,$5,$6,$7,$8,'Đơn vị',1,$7,$9)",[lineId,d.id,d.line,r.id,r.code,r.name,Math.abs(r.quantity),unit,r.quantity]);await tx.query("insert into public.stock_ledger(document_id,line_id,item_id,warehouse_id,business_date,business_time,category,qty_delta) values($1,$2,$3,$4,$5,'00:00','opening',$6)",[d.id,lineId,r.id,r.warehouse,data.as_of,r.quantity]);}
  }
  for(const [key,value] of Object.entries({initial_stock_digest:data.digest,initial_stock_date:data.as_of,initial_stock_complete:true,stock_start_date:data.as_of}))await tx.query('insert into public.app_settings(key,value) values($1,$2::jsonb) on conflict(key) do update set value=excluded.value',[key,JSON.stringify(value)]);
  await tx.query("select private.audit('stock.initialize','inventory','initial',null,$1::jsonb,'Chốt tồn ban đầu ngày 26/11/2026')",[JSON.stringify({date:data.as_of,count:data.rows.length,main:data.rows.filter(r=>r.warehouse==='main').length,secondary:data.rows.filter(r=>r.warehouse==='secondary').length,negative:data.rows.filter(r=>r.quantity<0).length})]);
  return {count:data.rows.length,negative:data.rows.filter(r=>r.quantity<0).length};
 });
}
