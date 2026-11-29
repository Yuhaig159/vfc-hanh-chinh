import {beforeAll,afterAll,it,expect} from 'vitest';
import {randomUUID} from 'node:crypto';
import {createDatabase,seed,command,read,memberIds,asUser} from '../scripts/db-core.mjs';
let db:any,payload:any;
const actor=memberIds[0],cmd=(op:string,p:any)=>command(db,actor,op,p,randomUUID());
beforeAll(async()=>{db=await createDatabase();await seed(db);const d=await read(db,actor,'directory');payload={status:'sent',sent_date:d.today,sender_name:'qa_RPC',department_id:d.departments.find((d:any)=>d.code==='NSHC').id,recipient_name:'qa_Recipient',recipient_address:'qa_Address',cost_status:'confirmed',cost_amount:0};},90000);
afterAll(async()=>{await db?.close();});
it('accepts zero and the documented maximum at the authenticated RPC boundary',async()=>{
 for(const amount of [0,1000000000000]){const r=await cmd('shipment.save',{...payload,cost_amount:amount});expect(r.cost_amount).toBe(amount);}
});
it('rejects excessive or unsafe money before any shipment or request is committed',async()=>{
 const before=(await db.query('select count(*)::int n from public.shipments')).rows[0].n;
 for(const amount of ['1000000000001','9007199254740993',-1,1.5,null,{},'1e40'])await expect(cmd('shipment.save',{...payload,cost_amount:amount})).rejects.toThrow('VALIDATION');
 expect((await db.query('select count(*)::int n from public.shipments')).rows[0].n).toBe(before);
});
it('enforces string types and lengths without trusting the browser or web action',async()=>{
 for(const [field,limit] of [['recipient_name',240],['recipient_org_name',240],['recipient_phone',40],['recipient_address',2000],['recipient_country',80],['tracking_code',100],['note',4000]] as const){
  await expect(cmd('shipment.save',{...payload,[field]:'x'.repeat(limit+1)})).rejects.toThrow('VALIDATION');
  await expect(cmd('shipment.save',{...payload,[field]:{unexpected:true}})).rejects.toThrow('VALIDATION');
 }
});
it('applies the same guard to nested shipment imports and rolls back the entire batch',async()=>{
 const before=(await db.query('select count(*)::int n from public.shipments')).rows[0].n;
 await expect(cmd('import.commit',{kind:'shipments',file_name:'qa_rpc.xlsx',hash:'a'.repeat(64),rows:[payload,{...payload,cost_amount:'9007199254740993'}]})).rejects.toThrow('VALIDATION');
 expect((await db.query('select count(*)::int n from public.shipments')).rows[0].n).toBe(before);
});
it('does not expose the validator or pre-validation dispatch to members',async()=>{
 for(const sql of ["select private.validate_shipment_input('{}')","select private.dispatch_before_rpc_input_validation('shipment.save','{}')"])await expect(asUser(db,actor,(tx:any)=>tx.query(sql))).rejects.toThrow(/permission denied/);
});
it('rejects null and array command payloads',async()=>{for(const p of [null,[]])await expect(cmd('shipment.save',p)).rejects.toThrow('VALIDATION');});
