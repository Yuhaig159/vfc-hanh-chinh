import {readFile} from 'node:fs/promises';
import {fileURLToPath} from 'node:url';
import {createDatabase} from './db-core.mjs';
import {openBackup,checksum} from './backup-format.mjs';
const canonical=rows=>rows.map(r=>JSON.stringify(Object.fromEntries(Object.entries(r).sort(([a],[b])=>a.localeCompare(b))))).sort();
export async function verifyCloudRestore(snapshot){
 if(snapshot.format!=='vfc-cloud-backup-1')throw Error('BACKUP_FORMAT_INVALID');
 const db=await createDatabase();let tables=0,rows=0;
 try{
  const names=Object.keys(snapshot.tables);if(names.some(n=>! /^(public|private)\.[a-z_]+$/.test(n)))throw Error('BACKUP_TABLE_INVALID');
  const known=(await db.query("select schemaname||'.'||tablename name from pg_tables where schemaname in('public','private')")).rows.map(x=>x.name).sort();
  if(JSON.stringify(known)!==JSON.stringify([...names].sort()))throw Error('BACKUP_SCHEMA_MISMATCH');
  await db.transaction(async tx=>{
   await tx.exec('set local session_replication_role=replica');await tx.exec('truncate '+names.join(',')+' cascade');
   for(const user of snapshot.auth_users??[])await tx.query('insert into auth.users(id,email) values($1,$2) on conflict(id) do nothing',[user.id,user.email]);
   for(const [name,data] of Object.entries(snapshot.tables)){
    const columns=(await tx.query("select attname from pg_attribute where attrelid=$1::regclass and attnum>0 and not attisdropped and attgenerated='' order by attnum",[name])).rows.map(x=>'"'+x.attname+'"').join(',');
    if(data.length)await tx.query(`insert into ${name} (${columns}) overriding system value select ${columns} from jsonb_populate_recordset(null::${name},$1::jsonb)`,[JSON.stringify(data)]);
   }
   for(const sequence of snapshot.sequences??[]){if(!/^(public|private)$/.test(sequence.schemaname)||!/^[_a-z0-9]+$/.test(sequence.sequencename))throw Error('BACKUP_SEQUENCE_INVALID');if(sequence.last_value!==null)await tx.query('select setval($1::regclass,$2::bigint,true)',[sequence.schemaname+'.'+sequence.sequencename,sequence.last_value]);}
   // Validate every single-column reference even though data was restored without ordering constraints.
   const refs=(await tx.query("select conrelid::regclass::text child,confrelid::regclass::text parent,a.attname childcol,b.attname parentcol from pg_constraint c join pg_attribute a on a.attrelid=c.conrelid and a.attnum=c.conkey[1] join pg_attribute b on b.attrelid=c.confrelid and b.attnum=c.confkey[1] where contype='f' and connamespace in('public'::regnamespace,'private'::regnamespace) and array_length(conkey,1)=1")).rows;
   for(const r of refs){const missing=(await tx.query(`select count(*) n from ${r.child} c left join ${r.parent} p on p."${r.parentcol}"=c."${r.childcol}" where c."${r.childcol}" is not null and p."${r.parentcol}" is null`)).rows[0].n;if(Number(missing))throw Error('BACKUP_REFERENCE_MISMATCH');}
  });
  for(const [name,data] of Object.entries(snapshot.tables)){const restored=(await db.query('select to_jsonb(t) value from '+name+' t')).rows.map(r=>r.value);if(JSON.stringify(canonical(restored))!==JSON.stringify(canonical(data)))throw Error('BACKUP_ROW_MISMATCH '+name);tables++;rows+=data.length;}
  for(const file of snapshot.files??[]){const bytes=Buffer.from(file.bytes,'base64');if(checksum(bytes)!==file.sha256||bytes.length!==Number(file.size))throw Error('BACKUP_FILE_MISMATCH');}
  return {ok:true,tables,rows,files:snapshot.files?.length??0,auth_users:snapshot.auth_users?.length??0,auth_note:'Password hashes are preserved encrypted; local rehearsal validates application rows and references, not a live Supabase Auth sign-in.'};
 }finally{await db.close();}
}
if(process.argv[1]===fileURLToPath(import.meta.url)){
 const snapshot=await openBackup(await readFile(process.argv[2]),Buffer.from(process.env.CLOUD_BACKUP_KEY??'','base64'));console.log(JSON.stringify(await verifyCloudRestore(snapshot)));
}
