import Link from 'next/link';
import {read} from '@/lib/server';
import {PageHeader,ExportLink} from '@/components/page';
import {StockTabs} from '@/components/stock-tabs';
import {Inventory} from '@/components/inventory';
import type {Row} from '@/lib/types';
export default async function Stock({searchParams}:{searchParams:Promise<Row>}){const [p,rows,dir]=await Promise.all([searchParams,read<Row[]>('stock'),read('directory',{scope:'meta'})]);return <><PageHeader title="Kho vật tư" description="Quản lý số lượng tại kho chính và kho phụ."><ExportLink kind="stock"/><Link className="button primary" href="/kho/cap-phat">Cấp / Cho / Hủy</Link></PageHeader><StockTabs active="ton-kho"/><Inventory rows={rows} asOf={dir.initial_stock_date} initial={p}/></>;}
