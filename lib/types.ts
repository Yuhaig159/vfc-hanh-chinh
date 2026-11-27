// Database JSON uses the same contract in embedded PostgreSQL and Supabase RPC.
export type Row = Record<string, any>;
export type Directory = {departments:Row[]; employees:Row[]; employee_total?:number; contacts:Row[]; items:Row[]; units:Row[]; groups:Row[]; conversions:Row[]; warehouses:Row[]; today:string;initial_stock_date?:string|null;stock_live?:boolean};
export type Member = {id:string;email:string;display_name:string};
export type ActionResult = {ok:true;data:Row}|{ok:false;code:string;message:string;detail?:Record<string,unknown>};
