import {it,expect} from 'vitest';
import {randomBytes} from 'node:crypto';
import {captureCloudBackup,legacyObjects} from '../scripts/cloud-backup.mjs';
import {checksum} from '../scripts/backup-format.mjs';
it('includes an older Supabase file without blob metadata and verifies its saved content',async()=>{
 const bytes=Buffer.from('qa existing file'),data={format:'vfc-cloud-backup-1',tables:{'public.attachments':[{provider:'supabase',storage_path:'legacy/qa.pdf',size_bytes:bytes.length}],'public.file_objects':[]}},client={rpc:async()=>({data,error:null}),storage:{from:()=>({download:async()=>({data:new Blob([bytes]),error:null})})}};
 const {snapshot}=await captureCloudBackup({client,key:randomBytes(32),source:'qa',files:legacyObjects});expect(snapshot.files[0].sha256).toBe(checksum(bytes));expect(snapshot.files[0].bytes).toBe(bytes.toString('base64'));
});
it('fails visibly rather than silently omitting an unsupported legacy storage provider',()=>{expect(()=>legacyObjects({tables:{'public.attachments':[{provider:'r2',storage_path:'qa/file',size_bytes:1}]}})).toThrow('BACKUP_LEGACY_FILE_UNAVAILABLE');});
