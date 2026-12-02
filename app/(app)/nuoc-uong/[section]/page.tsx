import {notFound,redirect} from 'next/navigation';
import {waterSections,safeWaterReturn} from '@/lib/water';
import {WaterScreen} from '@/components/water/screen';
import type {Row} from '@/lib/types';
export default async function WaterSection({params,searchParams}:{params:Promise<{section:string}>;searchParams:Promise<Row>}){
 const {section}=await params,p=await searchParams;
 if(section==='dat-nuoc')redirect(safeWaterReturn('/nuoc-uong/lich-dat?'+new URLSearchParams(Object.entries(p).filter(([,v])=>typeof v==='string') as [string,string][])));
 if(section==='vo-binh')redirect('/nuoc-uong');
 if(!waterSections.some(([path])=>path===section&&path))notFound();
 return <WaterScreen section={section} params={p}/>;
}
