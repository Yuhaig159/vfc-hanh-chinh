import {beforeAll,afterAll,it,expect} from 'vitest';
import {createDatabase} from './helpers/db-fixture.mjs';
let db:any;
beforeAll(async()=>{db=await createDatabase();},90000);
afterAll(async()=>{await db?.close();});
it('indexes every public foreign key on its leading column',async()=>{
 const r=await db.query(`select c.conrelid::regclass::text||'.'||c.conname fk from pg_constraint c
  where c.contype='f' and c.connamespace='public'::regnamespace
  and not exists(select 1 from pg_index i where i.indrelid=c.conrelid and i.indkey[0]=c.conkey[1])`);
 expect(r.rows.map((x:any)=>x.fk)).toEqual([]);
});
it('has no duplicate indexes on the same table and expression',async()=>{
 const r=await db.query(`select indrelid::regclass::text t,array_agg(indexrelid::regclass::text) names from pg_index
  where indrelid::regclass::text like 'public.%' or indrelid in(select oid from pg_class where relnamespace='public'::regnamespace)
  group by indrelid,indkey::text,coalesce(pg_get_expr(indexprs,indrelid),''),coalesce(pg_get_expr(indpred,indrelid),''),indisunique having count(*)>1`);
 expect(r.rows).toEqual([]);
});
it('keeps the shipment cost range constraint validated',async()=>{
 const r=await db.query(`select convalidated from pg_constraint where conname='shipment_cost_web_range'`);
 expect(r.rows[0].convalidated).toBe(true);
});
