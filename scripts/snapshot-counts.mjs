// Static table names only. Keep old backup packages readable after adding modules.
const waterTables=['water_settings','water_products','water_suppliers','water_documents','water_document_lines','water_movements','water_balances','water_return_allocations','water_orders','water_order_lines','water_schedules','water_schedule_exceptions','water_counts','water_periods'];
export async function snapshotCounts(db,{includeWater=true,includePeople=true,includeAllocation=true}={}){
 const result=(await db.query('select (select count(*) from public.items) items,(select count(*) from public.shipments) shipments,(select count(*) from public.stock_ledger) ledger')).rows[0];
 if(includeWater&&(await db.query("select to_regclass('public.water_settings') present")).rows[0].present){
  result.water={};
  for(const table of waterTables){result.water[table]=(await db.query(`select count(*) count,md5(coalesce(jsonb_agg(row_data order by row_data::text),'[]'::jsonb)::text) checksum from (select to_jsonb(t) row_data from public.${table} t) q`)).rows[0];}
 }
 if(includePeople){
  result.people={};
  for(const table of ['departments','employees'])result.people[table]=(await db.query(`select count(*) count,md5(coalesce(jsonb_agg(row_data order by row_data::text),'[]'::jsonb)::text) checksum from (select to_jsonb(t) row_data from public.${table} t) q`)).rows[0];
 }
 if(includeAllocation&&(await db.query("select to_regclass('public.allocation_campaigns') present")).rows[0].present){
  result.allocations={};
  for(const table of ['allocation_policies','allocation_categories','allocation_rules','allocation_recipes','allocation_history','allocation_campaigns','allocation_members','allocation_deliveries'])result.allocations[table]=(await db.query(`select count(*) count,md5(coalesce(jsonb_agg(row_data order by row_data::text),'[]'::jsonb)::text) checksum from (select to_jsonb(t) row_data from public.${table} t) q`)).rows[0];
 }
 return result;
}
