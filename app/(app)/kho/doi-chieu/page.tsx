import {redirect} from 'next/navigation';
import type {Row} from '@/lib/types';
export default async function PreviousStockPage({searchParams}:{searchParams:Promise<Row>}){const p=await searchParams;const params=new URLSearchParams();if(['main','secondary'].includes(p.warehouse))params.set('warehouse',p.warehouse);if(p.view==='shirts')params.set('view','shirts');redirect('/kho/ton-kho'+(params.size?'?'+params:''));}
