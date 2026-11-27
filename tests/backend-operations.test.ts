import {beforeAll,afterAll,it,expect} from 'vitest';
import {randomUUID,randomBytes} from 'node:crypto';
import {createDatabase,seed,command,read,memberIds,asUser} from '../scripts/db-core.mjs';
import {captureCloudBackup} from '../scripts/cloud-backup.mjs';
import {verifyCloudRestore} from '../scripts/verify-cloud-backup.mjs';
import {openBackup} from '../scripts/backup-format.mjs';
let db:any;
const actor=memberIds[0],cmd=(op:string,p:any)=>command(db,actor,op,p,randomUUID());
beforeAll(async()=>{db=await createDatabase();await seed(db);},90000);
afterAll(async()=>{await db?.close();});
it('blocks every new attachment write at the RPC boundary',async()=>{
 for(const op of ['blob.prepare','blob.commit','attachment.add','attachment.add_blob'])await expect(cmd(op,{})).rejects.toThrow('FILE_UPLOAD_DISABLED');
});
it('stores a direct invoice number, exports it and clears the missing-invoice filter',async()=>{
 const d=await read(db,actor,'directory'),s=await cmd('shipment.save',{status:'sent',sent_date:'2026-11-26',sender_name:'qa_Gửi',department_id:d.departments.find((x:any)=>x.code==='NSHC').id,recipient_name:'qa_Nhận',recipient_address:'qa_Nơi nhận',cost_status:'unknown',invoice_number:'  HĐ-2026-001  '});
 expect(s.invoice_number).toBe('HĐ-2026-001');expect((await read(db,actor,'shipment',{id:s.id})).invoice_number).toBe('HĐ-2026-001');
 expect((await read(db,actor,'shipments',{year:2026,missing:'invoice',limit:20000})).rows.some((x:any)=>x.id===s.id)).toBe(false);
});
it('keeps shared export ownership when a competing request is rejected or released',async()=>{
 const a=randomUUID(),b=randomUUID();await cmd('export.acquire',{lease_id:a});await expect(cmd('export.acquire',{lease_id:b})).rejects.toThrow('RATE_LIMITED');
 await cmd('export.release',{lease_id:b});await expect(cmd('export.acquire',{lease_id:b})).rejects.toThrow('RATE_LIMITED');
 await cmd('export.release',{lease_id:a});await cmd('export.acquire',{lease_id:b});await cmd('export.release',{lease_id:b});
});
it('expires abandoned export locks and separates users',async()=>{
 await db.query('insert into private.export_leases values($1,$2,now()-interval \'1 second\')',[actor,randomUUID()]);
 const token=randomUUID();await cmd('export.acquire',{lease_id:token});await command(db,memberIds[1],'export.acquire',{lease_id:randomUUID()},randomUUID());await cmd('export.release',{lease_id:token});
});
it('denies member and anonymous access to full backup snapshots',async()=>{
 await expect(asUser(db,actor,(tx:any)=>tx.query('select public.ops_backup_snapshot()'))).rejects.toThrow(/permission denied/);
 await expect(asUser(db,null,(tx:any)=>tx.query('select public.ops_backup_snapshot()'))).rejects.toThrow(/permission denied/);
 await expect(asUser(db,actor,(tx:any)=>tx.query("select public.ops_backup_status('{\"state\":\"success\"}')"))).rejects.toThrow(/permission denied/);
});
it('encrypts a cloud snapshot and rehearses exact application-row restore in a new database',async()=>{
 const snapshot=(await db.query('select public.ops_backup_snapshot() snapshot')).rows[0].snapshot,key=randomBytes(32);
 const {sealed}=await captureCloudBackup({client:{rpc:async()=>({data:snapshot,error:null})},key,source:'qa-local'});
 expect(sealed.includes(Buffer.from('qa_Gửi'))).toBe(false);const restored=await openBackup(sealed,key);const result=await verifyCloudRestore(restored);expect(result.ok).toBe(true);expect(result.tables).toBeGreaterThan(50);
 sealed[sealed.length-1]^=1;await expect(openBackup(sealed,key)).rejects.toThrow();
},90000);
it('checks readiness through the database and requires membership',async()=>{
 expect(await read(db,actor,'readiness')).toMatchObject({ok:true,uploads_enabled:false});await expect(read(db,null,'readiness')).rejects.toThrow('AUTH_REQUIRED');
});
