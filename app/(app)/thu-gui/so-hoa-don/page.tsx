import {redirect} from 'next/navigation';
import type {Row} from '@/lib/types';
/** Đường dẫn cũ; nhập hóa đơn nay là cửa sổ con trong tab Hóa đơn. */
export default async function OldInvoiceBatch({searchParams}:{searchParams:Promise<Row>}){const p=await searchParams;redirect('/thu-gui/hoa-don?nhap=1'+(typeof p.ngay==='string'&&/^\d{4}-\d{2}-\d{2}$/.test(p.ngay)?'&ngay='+p.ngay:''));}
