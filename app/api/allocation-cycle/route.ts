import {NextRequest,NextResponse} from 'next/server';
import {requireMember,read,execute} from '@/lib/server';
import {workbookBuffer} from '@/lib/excel';
import {errorStatus} from '@/lib/http';
import {AppError,errorResult} from '@/lib/errors';
import {randomUUID} from 'node:crypto';
import {allocationIndustry} from '@/lib/allocation-organization';
import {uniformComponents} from '@/lib/uniform-cycle';
import type {Row} from '@/lib/types';
export async function GET(req:NextRequest){let lease:string|undefined;try{
 await requireMember();lease=randomUUID();await execute('export.acquire',{lease_id:lease},randomUUID());
 const p=Object.fromEntries(req.nextUrl.searchParams),data=await read('allocation_cycle',{...p,page:1,limit:5000});if(!data.run)throw new AppError('NOT_FOUND');
 let title='',rows:Row[]=[],columns:[string,string][]=[];
 if(p.kind==='needs'){title='Nhu cầu đặt đồng phục năm '+data.run.year;rows=data.needs;columns=[['item_code','Mã vật tư'],['item_name','Mặt hàng và cỡ'],['unit','Đơn vị'],['needed','Cần cấp tiếp'],['reserved','Tồn đã phân cho kế hoạch'],['incoming','Đã đặt chờ về'],['to_order','Cần đặt thêm']];}
 else if(p.kind==='order'){const order=data.orders.find((o:Row)=>o.id===p.order);if(!order)throw new AppError('NOT_FOUND');title='Đơn đặt '+order.order_no;rows=order.lines;columns=[['item_code','Mã vật tư'],['item_name','Mặt hàng và cỡ'],['unit_name','Đơn vị'],['quantity','Số lượng đặt'],['received','Đã nhận']];}
 else if(p.kind==='matrix'){
  title='Bảng cấp phát năm '+data.run.year;const staff=[...data.people];let page=2;while(staff.length<data.total){const next=await read('allocation_cycle',{...p,page,limit:5000});if(!next.people.length)throw new AppError('EXPORT_TOO_LARGE');staff.push(...next.people);page++;}
  const parts=uniformComponents.filter(([category])=>!p.category_id||category===p.category_id);columns=[['employee_code','Mã nhân viên'],['full_name','Họ và tên'],['industry','Nhóm ngành'],['unit','Phòng ban/Chi nhánh'],['area','Khu vực/Bộ phận'],...parts.flatMap(([category,key,label])=>[[category+'_'+key+'_size','Cỡ '+label],[category+'_'+key+'_given','Đã giao '+label],[category+'_'+key+'_pending','Còn giao '+label]] as [string,string][])];
  rows=staff.map((person:Row)=>{const r:Row={...person.snapshot,...person.snapshot.annual_source,industry:allocationIndustry(person.snapshot.annual_source.industry)};for(const item of person.items){const key=item.category_id+'_'+item.component_key;r[key+'_size']=item.size;r[key+'_given']=Number(item.delivered);r[key+'_pending']=['not_applicable','inactive'].includes(item.state)?'—':Number(item.pending);}return r;});
 }else throw new AppError('VALIDATION');
 const bytes=await workbookBuffer(title,columns,rows,p.kind==='order'?'Nhà cung cấp: '+data.orders.find((o:Row)=>o.id===p.order).supplier_name:'Theo toàn bộ phạm vi đang lọc, bao gồm các trang chưa mở.');
 return new NextResponse(bytes,{headers:{'Content-Type':'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet','Content-Disposition':`attachment; filename*=UTF-8''${encodeURIComponent(title+'.xlsx')}`,'Cache-Control':'private, no-store'}});
 }catch(e){return NextResponse.json(errorResult(e),{status:errorStatus(e)});}finally{if(lease)try{await execute('export.release',{lease_id:lease},randomUUID());}catch{}}}
