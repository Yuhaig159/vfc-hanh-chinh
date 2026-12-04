import type {Metadata} from 'next';
import {PageHeader} from '@/components/page';
import {Handbook} from '@/components/handbook';
export const metadata:Metadata={title:'Sổ tay hướng dẫn'};
export default async function HandbookPage({searchParams}:{searchParams:Promise<{muc?:string}>}){const p=await searchParams;return <><PageHeader title="Sổ tay hướng dẫn" description="Tra cứu thao tác và 200 tình huống đã kiểm tra. Tìm bằng tên việc, thông báo hoặc mã QA."><a className="button secondary" href="/api/user-guide" download>Tải hướng dẫn</a></PageHeader><Handbook initialTopic={p.muc}/></>;}
