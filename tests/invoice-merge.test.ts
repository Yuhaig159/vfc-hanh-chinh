import {beforeAll,afterAll,it,expect} from 'vitest';
import {randomUUID} from 'node:crypto';
import {createDatabase,seed,command,read,memberIds} from './helpers/db-fixture.mjs';
let db:any,dept:string;const actor=memberIds[0];
const cmd=(op:string,p:any,key=randomUUID())=>command(db,actor,op,p,key);
const ship=(extra:any={})=>cmd('shipment.save',{status:'sent',sent_date:'2026-11-25',sender_name:'qa_Gửi',department_id:dept,recipient_name:'qa_Nhận',recipient_address:'qa_Địa chỉ',cost_status:'confirmed',cost_amount:10000,...extra});
const get=(id:string)=>read(db,actor,'shipment',{id});
const invoices=()=>read(db,actor,'invoices');
const byNo=async(no:string)=>(await invoices()).find((i:any)=>i.invoice_no===no);
beforeAll(async()=>{db=await createDatabase();await seed(db);const d=await read(db,actor,'directory',{scope:'departments'});dept=d.departments.find((x:any)=>x.code==='NSHC').id;},90000);
afterAll(async()=>{await db?.close();});

it('creates one invoice record from a day batch, with optional date and total',async()=>{
 const a=await ship({tracking_code:'QAMRG0001VN'}),b=await ship({tracking_code:'QAMRG0002VN',cost_amount:15000});
 const r=await cmd('shipment.invoice_batch',{invoice_number:'M-100',invoice_date:'2026-11-27',total_amount:'25000',shipment_ids:[a.id,b.id]});
 const inv=await byNo('M-100');
 expect(inv).toMatchObject({invoice_date:'2026-11-27',status:'open'});expect(Number(inv.total_amount)).toBe(25000);
 expect(Number(inv.shipment_count)).toBe(2);expect(Number(inv.allocated)).toBe(25000);expect(Number(inv.difference)).toBe(0);
 expect((await get(a.id)).invoice_id).toBe(r.invoice_id);
});
it('adds later shipments to the same invoice and records a missing total',async()=>{
 const c=await ship({tracking_code:'QAMRG0003VN'});
 await cmd('shipment.invoice_batch',{invoice_number:'m-100',shipment_ids:[c.id]});
 const inv=await byNo('M-100');expect(Number(inv.shipment_count)).toBe(3);expect((await get(c.id)).invoice_number).toBe('M-100');
 await cmd('shipment.invoice_batch',{invoice_number:'M-100',total_amount:'35000',shipment_ids:[c.id]});
 expect(Number((await byNo('M-100')).total_amount)).toBe(35000);
});
it('leaves the total empty until the document arrives and blocks reconciling without it',async()=>{
 const d=await ship({tracking_code:'QAMRG0004VN'});
 await cmd('shipment.invoice_batch',{invoice_number:'M-200',shipment_ids:[d.id]});
 const inv=await byNo('M-200');expect(inv.total_amount).toBeNull();expect(inv.difference).toBeNull();
 await expect(cmd('invoice.reconcile',{id:inv.id,reason:'qa'})).rejects.toThrow('INVOICE_TOTAL_REQUIRED');
});
it('links an invoice typed on the shipment form, and moves the link when the number changes',async()=>{
 const e=await ship({tracking_code:'QAMRG0005VN',invoice_number:'M-300'});
 const first=await byNo('M-300');expect((await get(e.id)).invoice_id).toBe(first.id);
 const s=await get(e.id);
 await cmd('shipment.save',{...s,id:e.id,version:s.version,department_id:dept,invoice_number:'M-301',reason:'qa_Sửa số'});
 expect((await get(e.id)).invoice_id).toBe((await byNo('M-301')).id);
 expect(await byNo('M-300')).toBeUndefined();
});
it('removes an empty auto-created invoice when its last shipment is cleared',async()=>{
 const f=await ship({tracking_code:'QAMRG0006VN'});
 await cmd('shipment.invoice_batch',{invoice_number:'M-400',shipment_ids:[f.id]});
 const s=await get(f.id);
 await cmd('shipment.invoice_clear',{shipment_id:f.id,version:s.version,reason:'qa_Nhầm số'});
 expect(await byNo('M-400')).toBeUndefined();
});
it('keeps an invoice that has a total even after its shipments are cleared',async()=>{
 const g=await ship({tracking_code:'QAMRG0007VN'});
 await cmd('shipment.invoice_batch',{invoice_number:'M-500',total_amount:'10000',shipment_ids:[g.id]});
 const s=await get(g.id);await cmd('shipment.invoice_clear',{shipment_id:g.id,version:s.version,reason:'qa_Nhầm thư'});
 expect(Number((await byNo('M-500')).shipment_count)).toBe(0);
});
it('renames an invoice everywhere and refuses a number that is already used',async()=>{
 const inv=await byNo('M-200');
 await expect(cmd('invoice.save',{id:inv.id,version:inv.version,invoice_no:'m-100',issuer:inv.issuer,series:'',invoice_date:'',total_amount:''})).rejects.toThrow('INVOICE_NUMBER_TAKEN');
 await cmd('invoice.save',{id:inv.id,version:inv.version,invoice_no:'M-201',issuer:inv.issuer,series:'',invoice_date:'2026-11-28',total_amount:'10000'});
 const ship4=(await read(db,actor,'shipments',{from:'2026-11-01',to:'2026-11-30',q:'QAMRG0004VN'})).rows[0];
 expect(ship4.invoice_number).toBe('M-201');
});
it('keeps edits of a shipment in a reconciled invoice working when the number is unchanged',async()=>{
 const inv=await byNo('M-100');await cmd('invoice.reconcile',{id:inv.id,reason:'qa_Đã đối chiếu'});
 const row=(await read(db,actor,'shipments',{from:'2026-11-01',to:'2026-11-30',q:'QAMRG0001VN'})).rows[0];const s=await get(row.id);
 await cmd('shipment.save',{...s,id:s.id,version:s.version,department_id:dept,note:'qa_Ghi chú mới',reason:'qa_Bổ sung'});
 await expect(cmd('shipment.save',{...(await get(s.id)),id:s.id,version:(await get(s.id)).version,department_id:dept,invoice_number:'M-999',reason:'qa'})).rejects.toThrow('INVOICE_RECONCILED');
 const d=await ship({tracking_code:'QAMRG0008VN'});
 await expect(cmd('shipment.invoice_batch',{invoice_number:'M-100',shipment_ids:[d.id]})).rejects.toThrow('INVOICE_RECONCILED');
});
