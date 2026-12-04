import {OrganizationDirectory} from '@/components/organization-directory';
import {ItemDirectory} from '@/components/item-directory';
import {AllocationProfile} from '@/components/allocations/profile';
import Link from 'next/link';
import {ImportDataButton} from '@/components/import-data-button';
import {DepartmentSelect} from '@/components/department-select';
import {notFound} from 'next/navigation';
import {read} from '@/lib/server';
import {PageHeader,Tabs,ExportLink} from '@/components/page';
import {DirectoryEditor} from '@/components/directory-editor';
import {Empty} from '@/components/ui';
import type {Directory,Row} from '@/lib/types';
const configs:Record<string,{kind:string;title:string;columns:[string,string][]}>={
 'nhan-su':{kind:'employees',title:'Nhân sự',columns:[['employee_code','Mã nhân sự'],['full_name','Họ và tên'],['department','Phòng ban'],['position_name','Chức vụ'],['job_title','Chức danh']]},
 'phong-ban':{kind:'departments',title:'Cơ cấu tổ chức',columns:[['code','Mã phòng ban'],['name','Tên phòng ban']]},
 'nguoi-nhan':{kind:'contacts',title:'Danh bạ người nhận',columns:[['full_name','Người nhận'],['organization_name','Công ty / đơn vị'],['phone','Điện thoại'],['address_line','Địa chỉ']]},
 'mat-hang':{kind:'items',title:'Mặt hàng',columns:[['code','Mã vật tư'],['name','Tên mặt hàng'],['unit','Đơn vị cơ sở'],['min_stock','Mức tối thiểu']]},
 'don-vi':{kind:'units',title:'Đơn vị tính',columns:[['code','Mã đơn vị'],['name','Tên đơn vị']]},
 'nhom-hang':{kind:'groups',title:'Nhóm vật tư',columns:[['name','Tên nhóm']]},
 'quy-doi':{kind:'conversions',title:'Quy đổi đóng gói',columns:[['item','Mặt hàng'],['unit_conversion','Đơn vị đóng gói'],['factor','Bằng đơn vị cơ sở']]},
};
export default async function DirectoryPage({params,searchParams}:{params:Promise<{section:string}>;searchParams:Promise<Row>}){
 const {section}=await params,config=configs[section];if(!config)notFound();
 const [directory,p]=await Promise.all([read<Directory>('directory',{scope:config.kind==='departments'?'departments':config.kind==='employees'?'water':config.kind==='contacts'?'mail':'stock'}),searchParams]),people=config.kind==='employees';
 if(config.kind==='departments')return <OrganizationDirectory directory={{departments:directory.departments}} tabs={<Tabs items={Object.entries(configs).map(([path,c])=>({href:'/danh-muc/'+path,label:c.title,active:path===section}))}/>}/>;
 const data=people?await read('people',{...p,limit:50}):null;
 const all=(directory as unknown as Record<string,Row[]>)[config.kind]??[];
 const listed=all.filter(r=>p.inactive==='1'||r.is_active!==false);
 const rows:Row[]=people?data.rows:config.kind==='departments'?listed.filter(d=>!d.parent_id).flatMap(d=>[d,...listed.filter(child=>child.parent_id===d.id)]):listed;
 const total=people?Number(data.total):rows.length,page=people?Number(data.page):1,pages=Math.max(1,Math.ceil(total/50));
 const link=(n:number)=>'/danh-muc/'+section+'?'+new URLSearchParams({...p,page:String(n)});
 return <><PageHeader title={config.title} description={people?'Tra cứu theo mã nhân sự, họ tên, phòng ban, chức vụ hoặc chức danh.':config.kind==='departments'?'Các khu vực của Bán hàng và Tiếp thị thương mại được quản lý riêng theo từng nhánh.':'Thông tin gợi ý khi nhập. Thay đổi danh mục không đổi lịch sử đã ghi nhận.'}>{config.kind!=='conversions'&&<ImportDataButton kind={config.kind}/>}<ExportLink kind={'directory-'+config.kind}/><DirectoryEditor kind={config.kind} directory={directory}/></PageHeader>
 <Tabs items={Object.entries(configs).map(([path,c])=>({href:'/danh-muc/'+path,label:c.title,active:path===section}))}/>
 {config.kind==='items'?<ItemDirectory directory={directory} params={p}/>:<section className="panel"><form className="filters">{people&&<><label className="filter-field filter-search"><span>Tìm nhân sự</span><input name="q" defaultValue={p.q??''} placeholder="Mã, họ tên, chức vụ hoặc chức danh…"/></label><label className="filter-field"><span>Phòng ban</span><DepartmentSelect departments={directory.departments} name="department" defaultValue={p.department??''} allowGroups includeInactive emptyLabel="Tất cả đơn vị"/></label></>}<label className="filter-field"><span>Trạng thái</span><select name="inactive" defaultValue={p.inactive??''}><option value="">Đang sử dụng</option><option value="1">Tất cả, gồm ngừng dùng</option></select></label><button className="button secondary">Xem</button></form>
 <div className="table-wrap"><table><thead><tr>{config.columns.map(([k,v])=><th key={k}>{v}</th>)}<th>Trạng thái</th><th scope="col"><span className="sr-only">Thao tác</span></th></tr></thead><tbody>{rows.map(r=><tr key={r.id} className={r.is_group?'department-parent':undefined}>{config.columns.map(([k])=><td key={k}>{k==='department'?r.department_name??directory.departments.find(x=>x.id===r.department_id)?.display_name:k==='unit'?directory.units.find(x=>x.id===r.base_unit_id)?.name:k==='item'?directory.items.find(x=>x.id===r.item_id)?.name:k==='unit_conversion'?directory.units.find(x=>x.id===r.unit_id)?.name:k==='name'&&r.parent_id?<span className="department-child">{r[k]}</span>:r[k]??'—'}</td>)}<td>{r.is_group?'Nhánh · '+(r.is_active?'Đang sử dụng':'Ngừng sử dụng'):r.is_active===false?'Ngừng sử dụng':'Đang sử dụng'}</td><td><DirectoryEditor kind={config.kind} directory={directory} initial={r}/>{people&&<AllocationProfile person={r}/>}</td></tr>)}</tbody></table>{!rows.length&&<Empty/>}</div>
 <div className="table-foot"><span>{total} {people?'nhân sự':'mục'} · Ngừng sử dụng để giữ lịch sử.</span>{people&&<div className="pagination"><span>Trang {page}/{pages}</span>{page>1&&<Link className="button secondary" href={link(page-1)}>Trang trước</Link>}{page<pages&&<Link className="button secondary" href={link(page+1)}>Trang sau</Link>}</div>}</div></section>}{people&&<p className="list-note">Mỗi trang tải 50 người. Bấm Nhập Excel ngay trên trang này để bổ sung danh sách nhân sự. Cấp phát dùng mã nhân sự; người gửi thư được nhập tên trực tiếp.</p>}</>;
}
