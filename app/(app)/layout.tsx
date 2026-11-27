import {pageMember,read} from '@/lib/server';
import {DataSync} from '@/components/data-sync';
import {Shell} from '@/components/shell';
export const dynamic='force-dynamic';
export default async function AppLayout({children}:{children:React.ReactNode}){const [member,status]=await Promise.all([pageMember(),read('app_status')]);return <Shell sandbox={process.env.VFC_TEST_DATA==='true'} member={member} today={status.today}><DataSync initial={status}/>{children}</Shell>;}
