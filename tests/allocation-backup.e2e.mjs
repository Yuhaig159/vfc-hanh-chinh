import {chromium,expect} from '@playwright/test';
import {readFile,writeFile} from 'node:fs/promises';
import {resolve} from 'node:path';
import {createHash,randomUUID} from 'node:crypto';
import {restoreBackup} from '../scripts/backup-package.mjs';
import {createDatabase,read,memberIds,DEMO_PASSWORD} from './helpers/db-fixture.mjs';
import {objectPath} from '../scripts/object-store.mjs';
const env=JSON.parse(await readFile('.local/analysis/water-qa-env.json','utf8')),base='http://127.0.0.1:'+env.port;
if(!(await(await fetch(base+'/api/health')).json()).sandbox)throw Error('Separate sample instance required');
const prior=JSON.parse(await readFile('.local/evidence/allocations/results.json','utf8'));
const b=await chromium.launch({channel:'chrome',headless:true}),c=await b.newContext(),p=await c.newPage();
try{
 await p.goto(base+'/login');await p.getByLabel('Email',{exact:true}).fill('huy@vfc.local');await p.getByLabel('Mật khẩu',{exact:true}).fill(DEMO_PASSWORD);await p.getByRole('button',{name:'Đăng nhập',exact:true}).click();await p.waitForURL(base+'/');
 const requested=await c.request.post(base+'/api/backups',{headers:{Origin:base},data:{key:randomUUID()}});expect(requested.ok()).toBe(true);const job=await requested.json();
 let status,snapshot;for(let n=0;n<60;n++){status=await(await c.request.get(base+'/api/backups')).json();const current=status.jobs.find(j=>j.id===job.id);if(current?.state==='failed')throw Error(current.error);if(current?.state==='complete'){snapshot=status.snapshots.find(s=>s.id===current.snapshot_id);break;}await new Promise(r=>setTimeout(r,1000));}expect(snapshot).toBeTruthy();
 const keyResponse=await c.request.get(base+'/api/backups?action=key'),key=Buffer.from((await keyResponse.text()).trim(),'base64'),file=resolve('.local/evidence/allocations/module.vfcbackup'),exported=await c.request.get(base+'/api/backups?action=download&id='+snapshot.id);expect(exported.ok()).toBe(true);await writeFile(file,await exported.body());
 const target=resolve('.local/analysis/allocation-restored-'+Date.now()),restored=await restoreBackup({file,key,targetRoot:target});expect(restored.counts.allocations.allocation_deliveries.count).toBeGreaterThan(0);
 const db=await createDatabase(resolve(target,'.local/postgres-restored'));try{const policy=await read(db,memberIds[0],'allocation_config'),attachment=await read(db,memberIds[0],'policy_attachment'),bytes=await readFile(objectPath(target,attachment.storage_path));expect(createHash('sha256').update(bytes).digest('hex')).toBe(policy.policy.source_sha256);const deliveries=await read(db,memberIds[0],'allocation_deliveries',{id:prior.campaign});expect(deliveries.total).toBe(2);expect(deliveries.rows.every(r=>r.acknowledged)).toBe(true);const receiptAttachments=await read(db,memberIds[0],'allocation_attachments',{id:prior.campaign});const receipt=receiptAttachments.find(r=>r.file_name==='qa-receipt.pdf');expect(receipt).toBeTruthy();expect(await readFile(objectPath(target,receipt.storage_path))).toEqual(await readFile('.local/evidence/allocations/qa-receipt.pdf'));expect((await db.query('select count(*) n from local_runtime.sessions')).rows[0].n).toBe(0);await writeFile('.local/evidence/allocations/backup-proof.json',JSON.stringify({passed:true,files:restored.files,allocation_rows:restored.counts.allocations.allocation_deliveries.count,source_pdf_verified:true,receipt_file_verified:true,receipt_rows:deliveries.total,sessions_cleared:true},null,2));}finally{await db.close();}
 console.log('PASS encrypted backup restores allocation records, receipts and the exact policy PDF without retaining sessions');
}finally{await b.close();}
