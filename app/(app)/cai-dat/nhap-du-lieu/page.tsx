import {SettingsTabs} from '@/components/settings-tabs';
import {PageHeader} from '@/components/page';
import {BackLink} from '@/components/back-link';
import {ImportWizard} from '@/components/import-wizard';
export default async function ImportSettings({searchParams}:{searchParams:Promise<{kind?:string}>}){const p=await searchParams;return <><PageHeader title="Nhập dữ liệu" description="Dùng khi thiết lập ban đầu hoặc bổ sung dữ liệu hàng loạt."><BackLink href="/cai-dat" label="Về cài đặt"/></PageHeader><SettingsTabs active="nhap-du-lieu"/><ImportWizard initialKind={p.kind}/></>;}
