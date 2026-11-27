import {beforeAll,afterAll,describe,it,expect} from 'vitest';
import {createDatabase,seed,read,command,memberIds} from './helpers/db-fixture.mjs';
import {vietnamToday} from '../lib/today';
let db:any;
beforeAll(async()=>{db=await createDatabase();await seed(db);});
afterAll(async()=>{await db?.close();});
describe('Small reads and freshness',()=>{
 it('keeps Vietnam business dates at the UTC boundary',()=>{
  expect(vietnamToday(new Date('2026-11-26T16:59:59Z'))).toBe('2026-11-26');
  expect(vietnamToday(new Date('2026-11-26T17:00:00Z'))).toBe('2026-11-27');
 });
 it('denies unauthenticated status and scoped lookups',async()=>{
  await expect(read(db,null,'app_status')).rejects.toThrow('AUTH_REQUIRED');
  await expect(read(db,null,'directory',{scope:'meta'})).rejects.toThrow('AUTH_REQUIRED');
 });
 it('omits stock and contacts from water and retains form lookups',async()=>{
  const full=await read(db,memberIds[0],'directory');
  const water=await read(db,memberIds[0],'directory',{scope:'water'});
  expect(water.items).toEqual([]);expect(water.contacts).toEqual([]);
  expect(water.departments).toEqual(full.departments);expect(water.employees).toEqual(full.employees);
  expect(JSON.stringify(water).length).toBeLessThan(JSON.stringify(full).length);
  const meta=await read(db,memberIds[0],'directory',{scope:'meta'});
  expect(meta.items).toEqual([]);expect(meta.departments).toEqual([]);expect(meta.today).toBe(full.today);
 });
 it('retains stock units and mail recipients in their own forms',async()=>{
  const stock=await read(db,memberIds[0],'directory',{scope:'stock'}),mail=await read(db,memberIds[0],'directory',{scope:'mail'});
  expect(stock.items.length).toBeGreaterThan(0);expect(stock.units.length).toBeGreaterThan(0);expect(stock.contacts).toEqual([]);
  expect(mail.contacts.length).toBeGreaterThan(0);expect(mail.items).toEqual([]);
 });
 it('notifies the other user after a write with a tiny payload',async()=>{
  const before=await read(db,memberIds[1],'app_status');
  await command(db,memberIds[0],'directory.save',{kind:'groups',name:'qa_Đồng bộ'});
  const after=await read(db,memberIds[1],'app_status');
  expect(Number(after.revision)).toBeGreaterThan(Number(before.revision));
  expect(Object.keys(after).sort()).toEqual(['revision','today']);expect(JSON.stringify(after).length).toBeLessThan(100);
 });
 it('preserves the same water quantities in list and detail without shipping the audit twice',async()=>{
  const actor=memberIds[0],settings=(await read(db,actor,'water',{section:'summary'})).settings;
  await command(db,actor,'water.settings',{version:settings.version,bottles_per_case:24,thresholds:[]});
  const configured=(await read(db,actor,'water',{section:'summary'})).settings;
  await command(db,actor,'water.initialize',{version:configured.version,date:'2026-11-26',lines:[{product_id:'tap19',units:0,empty:0,held:0},{product_id:'plain19',units:0,empty:0,held:0},{product_id:'vfc500',cases:0,units:0}]});
  const supplier=await command(db,actor,'water.supplier.save',{name:'qa_Nhà cung cấp'});
  const receipt=await command(db,actor,'water.document.save',{kind:'receipt',date:'2026-11-26',supplier_id:supplier.id,post:true,lines:[{product_id:'plain19',units:3}]});
  const detail=await read(db,actor,'water_document',{id:receipt.id});
  const list=await read(db,actor,'water',{section:'nhap-xuat',from:'2026-11-26',to:'2026-11-27'});
  const row=list.documents.find((x:any)=>x.id===receipt.id);
  expect(row.lines).toEqual(detail.lines);expect(row.status).toBe('posted');
  expect(detail.movements.length).toBeGreaterThan(0);expect(detail.audit.length).toBeGreaterThan(0);
  expect(row).not.toHaveProperty('audit');expect(row).not.toHaveProperty('movements');
  expect(JSON.stringify(row).length).toBeLessThan(JSON.stringify(detail).length);
 });
});
