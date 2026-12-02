import {beforeAll,afterAll,it,expect} from 'vitest';
import {randomUUID} from 'node:crypto';
import {createDatabase,seed,command,read,memberIds} from './helpers/db-fixture.mjs';
let db:any,dept:string;const actor=memberIds[0];
const cmd=(op:string,p:any,key=randomUUID())=>command(db,actor,op,p,key);
const batch=(p:any={})=>read(db,actor,'invoice_batch',p);
const ship=(extra:any={})=>cmd('shipment.save',{status:'sent',sent_date:'2026-11-24',sender_name:'qa_Gửi',department_id:dept,recipient_name:'qa_Nhận',recipient_address:'qa_Địa chỉ',cost_status:'confirmed',cost_amount:12000,...extra});
const get=async(id:string)=>read(db,actor,'shipment',{id});
let a:any,b:any,c:any,other:any,draft:any;
beforeAll(async()=>{db=await createDatabase();await seed(db);const d=await read(db,actor,'directory',{scope:'departments'});dept=d.departments.find((x:any)=>x.code==='NSHC').id;
 a=await ship({tracking_code:'QAINV0001VN'});b=await ship({tracking_code:'QAINV0002VN'});c=await ship({tracking_code:'QAINV0003VN',cost_status:'unknown',cost_amount:null});
 other=await ship({sent_date:'2026-11-23',tracking_code:'QAINV0004VN'});draft=await ship({status:'draft',sent_date:null,tracking_code:null});},90000);
afterAll(async()=>{await db?.close();});

it('requires a member to read the batch',async()=>{await expect(read(db,null,'invoice_batch')).rejects.toThrow('AUTH_REQUIRED');});
it('lists sent shipments without an invoice, grouped by send date',async()=>{
 const d=await batch({date:'2026-11-24'});
 const ids=d.shipments.map((s:any)=>s.id);
 expect(ids).toEqual(expect.arrayContaining([a.id,b.id,c.id]));expect(ids).not.toContain(other.id);expect(ids).not.toContain(draft.id);
 const day=d.days.find((x:any)=>x.sent_date==='2026-11-24');expect(Number(day.shipments)).toBeGreaterThanOrEqual(3);
});
it('writes one invoice number to every selected shipment without a reason',async()=>{
 const r=await cmd('shipment.invoice_batch',{invoice_number:'  0001234 ',shipment_ids:[a.id,b.id]});
 expect(r.invoice_number).toBe('0001234');expect(r.updated).toBe(2);
 expect((await get(a.id)).invoice_number).toBe('0001234');expect((await get(b.id)).invoice_number).toBe('0001234');
 const d=await batch({date:'2026-11-24'});expect(d.shipments.map((s:any)=>s.id)).toEqual([c.id]);
 expect(d.entered).toEqual([expect.objectContaining({invoice_number:'0001234'})]);
});
it('is idempotent for the same number and the same request',async()=>{
 const key=randomUUID();const p={invoice_number:'0001234',shipment_ids:[a.id]};
 expect((await cmd('shipment.invoice_batch',p,key)).updated).toBe(0);
 expect((await cmd('shipment.invoice_batch',p,key)).updated).toBe(0);
});
it('refuses to overwrite a different invoice number',async()=>{
 await expect(cmd('shipment.invoice_batch',{invoice_number:'9999999',shipment_ids:[a.id,c.id]})).rejects.toThrow('INVOICE_ALREADY_LINKED');
 expect((await get(c.id)).invoice_number??null).toBeNull();
});
it('rejects drafts, unknown ids and empty numbers without partial writes',async()=>{
 await expect(cmd('shipment.invoice_batch',{invoice_number:'0005555',shipment_ids:[c.id,draft.id]})).rejects.toThrow('INVOICE_SHIPMENT_NOT_SENT');
 await expect(cmd('shipment.invoice_batch',{invoice_number:'0005555',shipment_ids:[c.id,randomUUID()]})).rejects.toThrow('NOT_FOUND');
 await expect(cmd('shipment.invoice_batch',{invoice_number:'   ',shipment_ids:[c.id]})).rejects.toThrow('VALIDATION');
 await expect(cmd('shipment.invoice_batch',{invoice_number:'x'.repeat(101),shipment_ids:[c.id]})).rejects.toThrow('VALIDATION');
 await expect(cmd('shipment.invoice_batch',{invoice_number:'0005555',shipment_ids:[]})).rejects.toThrow('VALIDATION');
 expect((await get(c.id)).invoice_number??null).toBeNull();
});
it('links an open invoice record with the same number for reconciliation',async()=>{
 const inv=await cmd('invoice.save',{invoice_no:'0007777',invoice_date:'2026-11-26',total_amount:12000});
 await cmd('shipment.invoice_batch',{invoice_number:'0007777',shipment_ids:[c.id]});
 const s=await get(c.id);expect(s.invoice_number).toBe('0007777');expect(s.invoice_id).toBe(inv.id);
});
it('clears a wrong number with a reason and keeps an audit trail',async()=>{
 const s=await get(b.id);
 await expect(cmd('shipment.invoice_clear',{shipment_id:b.id,version:s.version,reason:''})).rejects.toThrow('REASON_REQUIRED');
 await expect(cmd('shipment.invoice_clear',{shipment_id:b.id,version:s.version-1,reason:'qa_Nhầm số'})).rejects.toThrow('STALE_VERSION');
 await cmd('shipment.invoice_clear',{shipment_id:b.id,version:s.version,reason:'qa_Nhầm số'});
 const after=await get(b.id);expect(after.invoice_number??null).toBeNull();
 expect(JSON.stringify(after.audit)).toContain('qa_Nhầm số');
});
it('does not clear a shipment that belongs to a reconciled invoice',async()=>{
 const inv=(await read(db,actor,'invoices')).find((i:any)=>i.invoice_no==='0007777');
 await cmd('invoice.reconcile',{id:inv.id,reason:'qa_Đã đối chiếu'});
 const s=await get(c.id);
 await expect(cmd('shipment.invoice_clear',{shipment_id:c.id,version:s.version,reason:'qa_Thử'})).rejects.toThrow('INVOICE_RECONCILED');
});
it('bumps the shared revision so other sessions refresh',async()=>{
 const before=await read(db,actor,'runtime_status');
 await cmd('shipment.invoice_batch',{invoice_number:'0008888',shipment_ids:[other.id]});
 expect(Number((await read(db,actor,'runtime_status')).revision)).toBeGreaterThan(Number(before.revision));
});
it('includes older pending dates beyond the first 60 and keeps overview totals complete',async()=>{
 for(let index=0;index<65;index++){
  const day=new Date(Date.UTC(2025,0,index+1)).toISOString().slice(0,10);
  await ship({sent_date:day,tracking_code:null});
 }
 const data=await batch();
 expect(data.days.length).toBeGreaterThan(60);
 expect(data.days.some((d:any)=>d.sent_date==='2025-01-01')).toBe(true);
 expect(data.days.reduce((sum:number,d:any)=>sum+Number(d.shipments),0)).toBe(Number(data.pending));
},30000);
