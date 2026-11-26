import {pageMember} from '@/lib/server';
import {PageHeader} from '@/components/page';
import {SettingsTabs} from '@/components/settings-tabs';
import {StoragePanel} from '@/components/storage-panel';
export default async function StorageSettings(){await pageMember();return <><PageHeader title="Lưu trữ và sao lưu" description="Dung lượng đang dùng, bộ nhớ đệm và các bản sao lưu."/><SettingsTabs active="luu-tru"/><div className="settings-data-grid"><StoragePanel/></div></>;}
