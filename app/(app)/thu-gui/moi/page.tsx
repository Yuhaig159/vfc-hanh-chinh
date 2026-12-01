import {read} from '@/lib/server';
import {PageHeader} from '@/components/page';
import {ShipmentForm} from '@/components/shipment-form';
import type {Row} from '@/lib/types';
export default async function NewShipment({searchParams}:{searchParams:Promise<Row>}){const p=await searchParams;const [directory,invoices,initial]=await Promise.all([read('directory',{scope:'mail'}),read('invoices'),p.nhanban?read('shipment',{id:p.nhanban}):Promise.resolve(undefined)]);return <><PageHeader section="Thư gửi" title={initial?'Nhân bản thư gửi':'Thêm thư gửi'} description="Nhập thông tin đã có, phần còn thiếu có thể lưu nháp và bổ sung sau."/><ShipmentForm directory={directory} invoices={invoices} initial={initial} clone={!!initial}/></>;}
