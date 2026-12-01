import {beforeAll,afterAll,it,expect} from 'vitest';
import {createDatabase} from './helpers/db-fixture.mjs';
let db:any;
const hex=(c:string)=>c.repeat(64);
const pair=(c='a')=>'p:'+hex(c),ip=(c='b')=>'i:'+hex(c);
const guard=(keys:string[],action:string)=>db.transaction(async(tx:any)=>{await tx.exec('set local role anon');return (await tx.query('select public.login_guard($1::text[],$2) wait',[keys,action])).rows[0].wait;});
beforeAll(async()=>{db=await createDatabase();},90000);
afterAll(async()=>{await db?.close();});
it('rejects malformed keys and actions',async()=>{
 await expect(guard(['p:abc'],'fail')).rejects.toThrow('VALIDATION');
 await expect(guard(['x:'+hex('a')],'fail')).rejects.toThrow('VALIDATION');
 await expect(guard([pair()],'drop')).rejects.toThrow('VALIDATION');
 await expect(guard([pair(),ip(),ip('c')],'fail')).rejects.toThrow('VALIDATION');
});
it('locks an email and IP pair after five failures and clears it on success',async()=>{
 const keys=[pair('1'),ip('2')];
 for(let n=0;n<4;n++)expect(await guard(keys,'fail')).toBe(0);
 const wait=await guard(keys,'fail');expect(wait).toBeGreaterThan(14*60);expect(wait).toBeLessThanOrEqual(15*60);
 expect(await guard(keys,'check')).toBeGreaterThan(0);
 await guard(keys,'success');
 expect(await guard(keys,'check')).toBe(0);
});
it('locks an IP across different emails after twenty failures',async()=>{
 const shared=ip('3');
 for(let n=0;n<19;n++)expect(await guard(['p:'+n.toString(16).padStart(64,'0'),shared],'fail')).toBe(0);
 expect(await guard(['p:'+hex('9'),shared],'fail')).toBeGreaterThan(0);
 expect(await guard(['p:'+hex('8'),shared],'check')).toBeGreaterThan(0);
 await guard(['p:'+hex('8'),shared],'success');
 expect(await guard(['p:'+hex('8'),shared],'check')).toBeGreaterThan(0);
});
it('keeps the counter table out of reach of API roles',async()=>{
 await expect(db.transaction(async(tx:any)=>{await tx.exec('set local role anon');return tx.query('select * from private.login_throttle');})).rejects.toThrow(/permission denied/);
 await expect(db.transaction(async(tx:any)=>{await tx.exec('set local role authenticated');return tx.query('delete from private.login_throttle');})).rejects.toThrow(/permission denied/);
});
