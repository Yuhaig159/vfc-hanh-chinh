import {read} from '@/lib/server';
import {PageHeader} from '@/components/page';
import {StockTabs} from '@/components/stock-tabs';
import {CountManager} from '@/components/count-manager';
export default async function Counts(){const [rows,dir]=await Promise.all([read('counts'),read('directory',{scope:'meta'})]);return <><PageHeader title="Kiểm kê kho" description="Đối chiếu số thực tế với sổ kho. Điều chỉnh chênh lệch bằng phiếu có liên kết."/><StockTabs active="kiem-ke"/><CountManager rows={rows} today={dir.today}/></>;}
