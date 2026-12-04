import {NextRequest,NextResponse} from 'next/server';
import {randomUUID} from 'node:crypto';
import {requireMember,read,execute} from '@/lib/server';
import {errorStatus} from '@/lib/http';
import {errorResult,AppError} from '@/lib/errors';
import {workbookBuffer} from '@/lib/excel';
import {annualFields} from '@/lib/allocation-annual';
import {allocationCategoryRank} from '@/lib/allocations';
import type {Row} from '@/lib/types';
export async function GET(req:NextRequest){let lease:string|undefined;try{
 await requireMember();const token=randomUUID();await execute('export.acquire',{lease_id:token},randomUUID());lease=token;
 const p=Object.fromEntries(req.nextUrl.searchParams),kind=p.kind;let rows:Row[]=[],columns:[string,string][]=[],title='';
 if(kind==='template'){title='Danh sách cấp phát năm';columns=annualFields.map(([key,label])=>[key,label]);rows=[{employee_code:'NV-MAU',full_name:'Nguyễn Văn An',industry:'Khối hỗ trợ',unit:'Phòng NSHC',area:'Hành chính',job_title:'Nhân viên hành chính',gender:'Nam',size_blue_shirt:'M'}];}
 else{
  const data=await read('allocation_annual',{...p,limit:5000,page:1});if(!data.run)throw new AppError('NOT_FOUND');
  if(kind==='needs'){title='Nhu cầu vật tư cấp phát';columns=[['item_code','Mã vật tư'],['item_name','Mặt hàng'],['unit','Đơn vị tính'],['needed','Cần giao thêm'],['on_hand','Tồn kho chính'],['shortage','Cần bổ sung']];rows=data.stock;}
  else if(kind==='roster'){title='Danh sách nhân viên và cỡ';columns=annualFields.map(([key,label])=>[key,label]);rows=data.rows.map((r:Row)=>{const s=r.snapshot,result:Row={...s,...s.annual_source};for(const [id,size] of Object.entries(s.size_profile??{}))result['size_'+id]=size;return result;});}
  else if(kind==='matrix'){title='Bảng tổng cấp phát năm';const config=await read('allocation_config'),cats=config.categories.filter((c:Row)=>!p.category_id||c.id===p.category_id).sort((a:Row,b:Row)=>allocationCategoryRank(a.id)-allocationCategoryRank(b.id));columns=[['employee_code','Mã nhân viên'],['full_name','Họ và tên'],['industry','Nhóm ngành'],['unit','Phòng ban/Chi nhánh'],['area','Khu vực/Bộ phận'],['job_title','Chức danh'],...cats.map((c:Row)=>[c.id,c.name+' ('+c.unit+')'] as [string,string])];rows=data.rows.map((r:Row)=>{const result:Row={...r.snapshot,...r.snapshot.annual_source};for(const c of cats){const item=r.items[c.id],evaluation=item?.evaluation??{};result[c.id]=['not_applicable','inactive'].includes(evaluation.status)?'—':['needs_profile','needs_review'].includes(evaluation.status)?'Cần xác định':p.metric==='delivered'?item?.delivered??0:p.metric&&p.metric!=='quantity'?evaluation[p.metric]??(p.metric==='quota'?'Theo nhu cầu':''):item?.quantity??0;}return result;});}
  else throw new AppError('VALIDATION');
 }
 const bytes=await workbookBuffer(title,columns,rows,kind==='template'?'Có thể đổi tên cột và đối chiếu khi nhập. Giữ mã nhân viên dạng văn bản; điền cỡ nếu đã có.':'Theo toàn bộ danh sách đang lọc, gồm các trang chưa mở. Chưa phải xác nhận đã giao hàng.');return new NextResponse(bytes,{headers:{'Content-Type':'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet','Content-Disposition':`attachment; filename*=UTF-8''${encodeURIComponent(title+'.xlsx')}`,'Cache-Control':'private, no-store'}});
 }catch(e){return NextResponse.json(errorResult(e),{status:errorStatus(e)});}finally{if(lease)try{await execute('export.release',{lease_id:lease},randomUUID());}catch{}}}
