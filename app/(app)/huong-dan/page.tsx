import type {Metadata} from 'next';
import {PageHeader} from '@/components/page';
import {Handbook} from '@/components/handbook';
export const metadata:Metadata={title:'Sổ tay hướng dẫn'};
export default async function HandbookPage({searchParams}:{searchParams:Promise<{muc?:string}>}){const p=await searchParams;return <><PageHeader title="Sổ tay hướng dẫn" description="Chọn việc cần làm, xem các bước rồi mở chức năng."/><Handbook initialTopic={p.muc}/></>;}
