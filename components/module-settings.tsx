'use client';
import {createContext,useCallback,useContext,useEffect,useRef,useState} from 'react';
import {usePathname,useRouter,useSearchParams} from 'next/navigation';
import {Settings} from 'lucide-react';
import {Modal} from './ui';
import {DialogActionsContext} from './action-bar';
import {WaterSettingsContent} from './water/settings';
import {AllocationSettingsContent} from './allocations/settings-content';
import {ImportWizard} from './import-wizard';
import {ImportDataButton} from './import-data-button';
import {ExportLink} from './page';
import {importHomes,type SettingsModule} from '@/lib/module-settings';
import {dateTime} from '@/lib/format';
import type {Row} from '@/lib/types';
type Target={module:SettingsModule|'import';focus?:string;importKind?:string};
const OpenSettings=createContext<(target:Target)=>void>(()=>{});
const titles={water:'Thiết lập nước uống',allocation:'Thiết lập đồng phục và BHLĐ',stock:'Thiết lập và đối chiếu kho',import:'Nhập dữ liệu Excel'};
export function ModuleSettingsButton({module,focus,label,children,className='button secondary'}:{module:SettingsModule;focus?:string;label?:string;children?:React.ReactNode;className?:string}){const open=useContext(OpenSettings);return <button type="button" className={className} onClick={()=>open({module,focus})}><Settings size={16}/>{children??label??titles[module]}</button>;}
export function ModuleSettingsProvider({children}:{children:React.ReactNode}){
 const [target,setTarget]=useState<Target|null>(null),[data,setData]=useState<Row|null>(null),[loading,setLoading]=useState(false),[error,setError]=useState(''),[query,setQuery]=useState(''),[page,setPage]=useState(1),[revision,setRevision]=useState(0),dirty=useRef(false),body=useRef<HTMLDivElement>(null),router=useRouter(),search=useSearchParams(),pathname=usePathname(),searchKey=search.toString();
 const open=useCallback((next:Target)=>{setTarget(next);setData(null);setError('');setQuery('');setPage(1);dirty.current=false;},[]);
 useEffect(()=>{const kind=search.get('setup');if(['water','allocation','stock'].includes(kind??''))open({module:kind as SettingsModule,focus:search.get('settingsSection')??undefined});else if(kind==='import'){const selected=search.get('importKind')??'employees';if(importHomes[selected]===pathname)open({module:'import',importKind:selected});}},[searchKey,pathname,open]);
 useEffect(()=>{if(!target||target.module==='import')return;const c=new AbortController();setLoading(true);setError('');fetch('/api/module-settings?'+new URLSearchParams({kind:target.module,q:query,page:String(page)}),{cache:'no-store',signal:c.signal}).then(async r=>{const d=await r.json();if(!r.ok){if(r.status===401)window.dispatchEvent(new Event('vfc-auth-required'));throw Error(d.message??'Chưa tải được thiết lập.');}setData(d);}).catch(e=>{if(!c.signal.aborted)setError(e.message);}).finally(()=>{if(!c.signal.aborted)setLoading(false);});return()=>c.abort();},[target,query,page,revision]);
 useEffect(()=>{if(!target)return;const changed=()=>{dirty.current=true;if(target.module!=='import')setRevision(v=>v+1);};window.addEventListener('vfc-data-change',changed);return()=>window.removeEventListener('vfc-data-change',changed);},[target]);
 useEffect(()=>{if(data&&target?.focus==='policy')body.current?.querySelector<HTMLElement>('[data-settings-section="policy"]')?.scrollIntoView({block:'start'});},[data,target]);
 function close(){const deepLink=search.has('setup');setTarget(null);if(deepLink){const url=new URL(window.location.href);for(const key of ['setup','settingsSection','importKind'])url.searchParams.delete(key);window.history.replaceState(null,'',url.pathname+url.search+url.hash);}if(dirty.current||deepLink){router.refresh();window.dispatchEvent(new Event('vfc-module-settings-saved'));}}
 return <OpenSettings.Provider value={open}>{children}<Modal wide open={!!target} onClose={close} title={target?titles[target.module]:''} className="module-settings-window"><div ref={body}>
 {target?.module==='import'?<ImportWizard initialKind={target.importKind} allowedKinds={[target.importKind??'employees']}/>:<>
 {loading&&<p role="status">Đang tải thiết lập…</p>}{error&&<div className="notice error" role="alert"><span>{error}</span><button className="button secondary" onClick={()=>setRevision(v=>v+1)}>Thử lại</button></div>}
 <DialogActionsContext.Provider value={{target:null}}><fieldset className="module-settings-content" disabled={loading||!!error} inert={loading||!!error}>
 {data&&target?.module==='water'&&<WaterSettingsContent data={data.water}/>}
 {data&&target?.module==='allocation'&&<AllocationSettingsContent config={data.config} directory={data.directory} history={data.history} query={query} page={page} focus={target.focus} onFilter={(q:string,p:number)=>{setQuery(q);setPage(p);}}/>}
 {data&&target?.module==='stock'&&<><section className="panel"><div className="panel-heading"><div><h2>Nhập dữ liệu kho</h2><p>Bổ sung mặt hàng hoặc nhập số tồn ban đầu ngay tại Kho vật tư.</p></div></div><div className="settings-body module-settings-tools"><ImportDataButton kind="items" kinds={['items','opening']} label="Nhập Excel dữ liệu kho"/><ExportLink kind="stock" label="Xuất tồn kho"/></div></section><section className="panel"><div className="panel-heading"><h2>Đối chiếu dữ liệu kho</h2></div><div className="settings-body"><div className="summary-line"><span>Số dư khớp sổ</span><strong>{data.integrity.balance_ok?'Khớp':'Cần kiểm tra'}</strong></div><div className="summary-line"><span>Biến động kho hợp lệ</span><strong>{data.integrity.history_ok?'Đạt':'Cần kiểm tra'}</strong></div>{Number(data.integrity.negative_count)>0&&<p>{data.integrity.negative_count} mặt hàng có số tồn âm.</p>}<p className="form-note">Kiểm tra lúc {dateTime(data.integrity.as_of)}. Không tự sửa dữ liệu khi phát hiện lệch.</p></div></section></>}
 </fieldset></DialogActionsContext.Provider></>}
 </div></Modal></OpenSettings.Provider>;
}
