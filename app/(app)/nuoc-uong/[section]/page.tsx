import {notFound} from 'next/navigation';
import {waterSections} from '@/lib/water';
import {WaterScreen} from '@/components/water/screen';
import type {Row} from '@/lib/types';
export default async function WaterSection({params,searchParams}:{params:Promise<{section:string}>;searchParams:Promise<Row>}){const {section}=await params;if(!waterSections.some(([path])=>path===section&&path))notFound();return <WaterScreen section={section} params={await searchParams}/>;}
