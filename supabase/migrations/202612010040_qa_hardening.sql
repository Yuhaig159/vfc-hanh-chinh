-- QA 01/12/2026: F-07, F-09, F-10. Không đổi dữ liệu; chỉ quyền, ràng buộc, index và policy.

-- F-07: hàm event trigger do Supabase tạo ngoài migration; chỉ thu quyền nếu hàm tồn tại.
do $$ begin
 if to_regprocedure('public.rls_auto_enable()') is not null then
  revoke execute on function public.rls_auto_enable() from public, anon, authenticated;
 end if;
end $$;

-- F-09: đã xác minh 0 dòng vượt ngưỡng trên production trước khi validate.
alter table public.shipments validate constraint shipment_cost_web_range;

-- F-10a: index trùng trên departments (giữ departments_code_norm từ core).
drop index if exists public.department_code_normalized;

-- F-10b: policy gọi auth.uid() một lần cho mỗi truy vấn thay vì mỗi dòng.
alter policy member_select on public.app_members using(user_id=(select auth.uid()) and private.member());
alter policy preference_select on public.user_preferences using(user_id=(select auth.uid()) and private.member());

-- F-10c: index cho các khóa ngoại chưa có index.
create index if not exists allocation_campaigns_policy_id_fk_idx on public.allocation_campaigns(policy_id);
create index if not exists allocation_deliveries_category_id_fk_idx on public.allocation_deliveries(category_id);
create index if not exists allocation_deliveries_document_id_fk_idx on public.allocation_deliveries(document_id);
create index if not exists allocation_history_category_id_fk_idx on public.allocation_history(category_id);
create index if not exists allocation_members_employee_id_fk_idx on public.allocation_members(employee_id);
create index if not exists allocation_rules_category_id_fk_idx on public.allocation_rules(category_id);
create index if not exists allocation_rules_policy_id_fk_idx on public.allocation_rules(policy_id);
create index if not exists item_unit_conversions_unit_id_fk_idx on public.item_unit_conversions(unit_id);
create index if not exists items_base_unit_id_fk_idx on public.items(base_unit_id);
create index if not exists items_group_id_fk_idx on public.items(group_id);
create index if not exists shipment_cost_adjustments_shipment_id_fk_idx on public.shipment_cost_adjustments(shipment_id);
create index if not exists shipments_contact_id_fk_idx on public.shipments(contact_id);
create index if not exists shipments_invoice_id_fk_idx on public.shipments(invoice_id);
create index if not exists stock_balances_warehouse_id_fk_idx on public.stock_balances(warehouse_id);
create index if not exists stock_count_lines_item_id_fk_idx on public.stock_count_lines(item_id);
create index if not exists stock_counts_warehouse_id_fk_idx on public.stock_counts(warehouse_id);
create index if not exists stock_document_lines_item_id_fk_idx on public.stock_document_lines(item_id);
create index if not exists stock_document_lines_unit_id_fk_idx on public.stock_document_lines(unit_id);
create index if not exists stock_documents_department_id_fk_idx on public.stock_documents(department_id);
create index if not exists stock_documents_target_warehouse_id_fk_idx on public.stock_documents(target_warehouse_id);
create index if not exists stock_documents_warehouse_id_fk_idx on public.stock_documents(warehouse_id);
create index if not exists stock_initial_records_warehouse_id_fk_idx on public.stock_initial_records(warehouse_id);
create index if not exists stock_ledger_document_id_fk_idx on public.stock_ledger(document_id);
create index if not exists stock_ledger_line_id_fk_idx on public.stock_ledger(line_id);
create index if not exists stock_period_snapshots_item_id_fk_idx on public.stock_period_snapshots(item_id);
create index if not exists stock_period_snapshots_warehouse_id_fk_idx on public.stock_period_snapshots(warehouse_id);
create index if not exists water_document_lines_product_id_fk_idx on public.water_document_lines(product_id);
create index if not exists water_documents_count_id_fk_idx on public.water_documents(count_id);
create index if not exists water_documents_department_id_fk_idx on public.water_documents(department_id);
create index if not exists water_documents_employee_id_fk_idx on public.water_documents(employee_id);
create index if not exists water_documents_supplier_id_fk_idx on public.water_documents(supplier_id);
create index if not exists water_movements_document_id_fk_idx on public.water_movements(document_id);
create index if not exists water_movements_line_id_fk_idx on public.water_movements(line_id);
create index if not exists water_order_lines_product_id_fk_idx on public.water_order_lines(product_id);
create index if not exists water_orders_supplier_id_fk_idx on public.water_orders(supplier_id);
create index if not exists water_schedules_supplier_id_fk_idx on public.water_schedules(supplier_id);
