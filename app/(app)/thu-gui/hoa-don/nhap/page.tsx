import {redirect} from 'next/navigation';
import type {Row} from '@/lib/types';
/** Nhập hóa đơn nay là cửa sổ con trong tab Hóa đơn; giữ đường dẫn cũ để mở thẳng cửa sổ đó. */
export default async function OpenInvoiceWizard({searchParams}:{searchParams:Promise<Row>}){const p=await searchParams;redirect('/thu-gui/hoa-don?nhap=1'+(typeof p.ngay==='string'&&/^\d{4}-\d{2}-\d{2}$/.test(p.ngay)?'&ngay='+p.ngay:''));}
