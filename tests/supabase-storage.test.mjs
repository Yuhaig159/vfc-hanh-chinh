import {beforeAll,afterAll,it,expect} from 'vitest';
import {randomUUID} from 'node:crypto';
import {createDatabase,seed,command,memberIds} from '../scripts/db-core.mjs';
let db;beforeAll(async()=>{db=await createDatabase();await seed(db);},90000);afterAll(async()=>{await db?.close();});
it('does not reserve or commit Supabase files after uploads have been removed',async()=>{
 for(const op of ['blob.prepare','blob.commit','attachment.add_blob','attachment.add'])await expect(command(db,memberIds[0],op,{provider:'supabase'},randomUUID())).rejects.toThrow('FILE_UPLOAD_DISABLED');
 expect(Number((await db.query('select count(*) n from public.file_objects')).rows[0].n)).toBe(0);
});
