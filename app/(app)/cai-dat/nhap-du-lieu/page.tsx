import {redirect} from 'next/navigation';
import {importHome} from '@/lib/module-settings';
export default async function PreviousImportSettings({searchParams}:{searchParams:Promise<{kind?:string}>}){const p=await searchParams;redirect(importHome(p.kind??'employees'));}
