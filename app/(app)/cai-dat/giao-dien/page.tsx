import {cookies} from 'next/headers';
import {pageMember} from '@/lib/server';
import {PageHeader} from '@/components/page';
import {SettingsTabs} from '@/components/settings-tabs';
import {FontSettings} from '@/components/font-settings';
import {fontCookie,parseFont} from '@/lib/fonts';
export const metadata={title:'Giao diện'};
export default async function AppearanceSettings(){await pageMember();const font=parseFont((await cookies()).get(fontCookie)?.value);return <><PageHeader title="Giao diện" description="Chọn font chữ hiển thị trong ứng dụng."/><SettingsTabs active="giao-dien"/><FontSettings current={font}/></>;}
