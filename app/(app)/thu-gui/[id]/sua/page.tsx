import {notFound} from 'next/navigation';
import {read} from '@/lib/server';
import {PageHeader} from '@/components/page';
import {ShipmentForm} from '@/components/shipment-form';
export default async function EditShipment({params}:{params:Promise<{id:string}>}){const {id}=await params;const [directory,invoices,initial]=await Promise.all([read('directory',{scope:'mail'}),read('invoices'),read('shipment',{id})]);if(!initial)notFound();return <><PageHeader section="Thư gửi" title={'Sửa thư '+initial.code} description="Thay đổi được lưu trong lịch sử. Thư đã gửi cần ghi lý do sửa."/><ShipmentForm directory={directory} invoices={invoices} initial={initial}/></>;}
