import {pageMember,read} from '@/lib/server';
import {Shell} from '@/components/shell';
export const dynamic='force-dynamic';
export default async function AppLayout({children}:{children:React.ReactNode}){const member=await pageMember();const directory=await read('directory');return <Shell sandbox={process.env.VFC_TEST_DATA==='true'} member={member} today={directory.today}>{children}</Shell>;}
