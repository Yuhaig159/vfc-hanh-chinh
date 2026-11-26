-- Business times use 00:00 through 23:59:59; PostgreSQL otherwise permits 24:00.
alter table public.stock_documents add constraint stock_document_time_24_hour check(business_time is null or business_time<time '24:00:00');
