import {errorStatus,readJson,readForm} from '@/lib/http';
import {NextRequest,NextResponse} from 'next/server';
import {createHash,randomUUID,createHmac,timingSafeEqual} from 'node:crypto';
import {readFile} from 'node:fs/promises';
import path from 'node:path';
import ExcelJS from 'exceljs';
import {requireMember,read,execute,embedded} from '@/lib/server';
import {requireOrigin,detectFile} from '@/lib/files';
import {normalizeProfileImport,importCategory,importAllocationKind} from '@/lib/allocation-import';
import {organizationTypes,organizationParents} from '@/lib/organization';
import {allPeople} from '@/lib/people';
import {importSpecs} from '@/lib/import-spec';
import {parseDateInput,displayDateInput} from '@/lib/date-time';
import {searchText} from '@/lib/format';
import {boundedWorkbook} from '@/lib/archive-limits';
import {AppError,errorResult} from '@/lib/errors';
import {uploadLimitBytes,requestLimitBytes} from '@/lib/upload-limits';
import type {Row} from '@/lib/types';
const norm=(s:unknown)=>String(s??'').replace(/\s+/g,'').toUpperCase();
async function signingKey(){if(embedded)return readFile(path.join(process.env.VFC_DATA_ROOT??process.cwd(),'.local/runtime-key'),'utf8');const key=process.env.IMPORT_SIGNING_SECRET;if(!key)throw new AppError('DATABASE_UNAVAILABLE');return key;}
export async function POST(req:NextRequest){try{requireOrigin(req);const user=await requireMember();if(Number(req.headers.get('content-length')??0)>requestLimitBytes)throw new AppError('FILE_REJECTED');
 if(req.headers.get('content-type')?.includes('application/json')){
  const p=await readJson(req),signature=createHmac('sha256',await signingKey()).update(String(p.stage)).digest('hex');if(typeof p.signature!=='string'||p.signature.length!==signature.length||!timingSafeEqual(Buffer.from(signature),Buffer.from(p.signature)))throw new AppError('IMPORT_INVALID');const stage=JSON.parse(p.stage);if(stage.user!==user.id||stage.expires<Date.now())throw new AppError('IMPORT_INVALID');if(['departments','employees','contacts','items','units','groups','conversions'].includes(stage.payload.kind)&&p.confirmation!=='Tôi đồng ý')throw new AppError('CONFIRMATION_REQUIRED');const data=await execute('import.commit',{...stage.payload,confirmation:p.confirmation,impact_token:stage.impact_token},p.key);return NextResponse.json({ok:true,data});
 }
 const form=await readForm(req),kind=String(form.get('kind')),spec=importSpecs[kind],file=form.get('file');if(!spec||!(file instanceof File)||file.size>uploadLimitBytes||file.size===0||!file.name.toLowerCase().endsWith('.xlsx'))throw new AppError('FILE_REJECTED');const bytes=new Uint8Array(await file.arrayBuffer());if(!detectFile(bytes).includes('spreadsheet'))throw new AppError('FILE_REJECTED');boundedWorkbook(bytes);const workbook=new ExcelJS.Workbook();await workbook.xlsx.load(bytes as any);if(workbook.worksheets.length>10)throw new AppError('IMPORT_INVALID');const sheet=workbook.worksheets[0];if(!sheet||sheet.rowCount>5004||sheet.columnCount>35)throw new AppError('IMPORT_INVALID');
 const dir=await read('directory'),invoices=await read<Row[]>('invoices'),normalized:Row[]=[],preview:Row[]=[];const roster=['employees','allocation_history'].includes(kind)?await allPeople():[];const peopleByCode=new Map<string,Row>(roster.filter(e=>e.employee_code).map(e=>[norm(e.employee_code),e]));const seen=new Set<string>(),departmentNames=new Set<string>();let header=1;for(let row=1;row<=Math.min(5,sheet.rowCount);row++){if(String(sheet.getRow(row).getCell(1).value??'').replace(/\s*\*$/,'')===spec.fields[0][1]){header=row;break;}}
 const headers=sheet.getRow(header).values as unknown[];const mapping=spec.fields.map(([key,name])=>({key,index:headers.findIndex(v=>String(v??'').trim().replace(/\s*\*$/,'')===name)}));if(mapping.some(({key,index})=>index<1&&spec.fields.find(x=>x[0]===key)?.[2]))throw new AppError('IMPORT_INVALID');
 for(let row=header+1;row<=sheet.rowCount;row++){
  const source=sheet.getRow(row);if(!source.hasValues)continue;const raw:Row={},errors:string[]=[];
  for(const {key,index} of mapping){if(index<1)continue;const value=source.getCell(index).value;if(value&&typeof value==='object'&&!(value instanceof Date)){errors.push('Không nhận công thức hoặc nội dung phức tạp trong ô.');raw[key]='';}else raw[key]=value instanceof Date?value.toISOString().slice(0,10):String(value??'').trim();if(String(raw[key]).length>2000)errors.push('Nội dung ô quá dài.');}
  for(const [key,name,required] of spec.fields)if(required&&!raw[key])errors.push('Thiếu '+name.toLowerCase()+'.');
  const result:Row={...raw};const find=(items:Row[],key:string,value:unknown)=>items.find(x=>norm(x[key])===norm(value));
  if(kind==='departments'){
   result.node_type=Object.entries(organizationTypes).find(([key,name])=>searchText(raw.node_type_name??'')===searchText(name)||raw.node_type_name===key)?.[0]??(raw.node_type_name?'':'department');
   const parent=raw.parent_code?find(dir.departments,'code',raw.parent_code):dir.departments.find((d:Row)=>d.system_key==='nod');result.parent_id=parent?.id;const nameKey=(v:unknown)=>String(v??'').normalize('NFC').trim().replace(/\s+/g,' ').toLocaleLowerCase('vi-VN'),nameIdentity=String(parent?.id)+'|'+nameKey(raw.name);if(departmentNames.has(nameIdentity)||dir.departments.some((d:Row)=>d.parent_id===parent?.id&&nameKey(d.name)===nameKey(raw.name)))errors.push('Tên đơn vị đã có trong cùng cấp quản lý.');departmentNames.add(nameIdentity);
   if(!result.node_type||!parent?.is_active||!organizationParents[result.node_type]?.includes(parent.node_type)||result.node_type==='branch'&&parent.system_key==='kt_pco')errors.push('Kiểm tra loại đơn vị và mã đơn vị quản lý. Chi nhánh KT/PCO cần trực thuộc Khử trùng hoặc PCO.');
  }
  if(kind==='employees'){
   const dep=find(dir.departments,'code',raw.department_code);result.department_id=dep?.id;
   if(!dep?.is_active||dep?.is_group)errors.push('Chọn mã phòng ban hoặc khu vực đang sử dụng, không chọn mã toàn nhánh.');
   const existing=peopleByCode.get(norm(raw.employee_code));if(existing){result.id=existing.id;result.version=existing.version;}
   for(const field of ['joined_on','left_on'])if(raw[field]){result[field]=parseDateInput(raw[field]);if(!result[field])errors.push('Ngày chưa hợp lệ. Dùng dd/mm/yyyy.');else raw[field]=displayDateInput(result[field]);}else delete result[field];
   if(raw.gender){const genders:Record<string,string>={nam:'nam',nu:'nu',khac:'khac','chua ro':'chua_ro',chua_ro:'chua_ro'};result.gender=genders[searchText(raw.gender)];if(!result.gender)errors.push('Giới tính dùng Nam, Nữ, Khác hoặc Chưa rõ.');}else delete result.gender;
   for(const field of ['position_name','job_title'])if(!raw[field])delete result[field];normalizeProfileImport(raw,result,errors);
  }
  if(kind==='allocation_history'){
   result.employee_id=peopleByCode.get(norm(raw.employee_code))?.id;if(!result.employee_id)errors.push('Mã nhân sự chưa có trong danh sách.');
   result.category_id=importCategory(raw.category_name);if(!result.category_id)errors.push('Loại trang phục chưa khớp bảng định mức.');result.kind=importAllocationKind(raw.kind_name);if(!result.kind)errors.push('Hình thức cấp chưa hợp lệ.');result.date=parseDateInput(raw.date??'');if(!result.date||result.date>dir.today)errors.push('Ngày cấp chưa hợp lệ hoặc sau hôm nay.');result.quantity=Number(raw.quantity);if(!Number.isSafeInteger(result.quantity)||result.quantity<=0||result.quantity>1000000)errors.push('Số lượng phải là số nguyên lớn hơn 0.');
  }
  if(kind==='items'){result.base_unit_id=find(dir.units,'code',raw.unit_code)?.id;if(!result.base_unit_id)errors.push('Mã đơn vị chưa tồn tại.');result.qty_scale=Number(raw.qty_scale||0);result.min_stock=Number(raw.min_stock||0);if(!Number.isInteger(result.qty_scale)||result.qty_scale<0||result.qty_scale>3||result.min_stock<0||!Number.isFinite(result.min_stock))errors.push('Độ lẻ hoặc tồn tối thiểu không hợp lệ.');}
  if(kind==='contacts'){result.country=raw.country||'VN';if(dir.contacts.some((x:Row)=>searchText(x.full_name)===searchText(raw.full_name)&&norm(x.phone)===norm(raw.phone)))errors.push('Người nhận cùng tên và điện thoại đã có trong danh bạ.');}
  if(kind==='opening'){result.item_id=find(dir.items,'code',raw.item_code)?.id;result.qty=Number(String(raw.qty).replace(',','.'));if(!result.item_id||!Number.isFinite(result.qty)||result.qty<=0)errors.push('Kiểm tra mã vật tư và số lượng.');result.date=parseDateInput(raw.date??'');if(!result.date)errors.push('Ngày chưa hợp lệ. Dùng dd/mm/yyyy.');else raw.date=displayDateInput(result.date);}
  if(kind==='shipments'){
   result.status='sent';result.sender_name=String(raw.sender_name??'').normalize('NFC').trim().replace(/\s+/g,' ');const dep=find(dir.departments,'code',raw.department_code);result.department_id=dep?.id;if(!dep?.is_active||dep?.is_group)errors.push('Mã phòng ban hoặc khu vực chưa hợp lệ.');if(!result.sender_name)errors.push('Thiếu họ tên người gửi.');result.sent_date=parseDateInput(raw.sent_date??'');if(!result.sent_date)errors.push('Ngày chưa hợp lệ. Dùng dd/mm/yyyy.');else raw.sent_date=displayDateInput(result.sent_date);if(!raw.recipient_org_name&&!raw.recipient_name)errors.push('Thiếu công ty hoặc người nhận.');result.cost_status=raw.cost_amount===''||raw.cost_amount===undefined?'unknown':'confirmed';result.cost_amount=result.cost_status==='unknown'?null:Number(raw.cost_amount.replace(/[.\s]/g,''));if(result.cost_amount!==null&&(!Number.isSafeInteger(result.cost_amount)||result.cost_amount<0))errors.push('Cước phải là số nguyên VND không âm.');result.parcel=searchText(raw.parcel).includes('hang')?'goods':'mail';result.speed=searchText(raw.speed).includes('hoa')?'express':'standard';result.delivery_receipt=['co','yes','true','1'].includes(searchText(raw.delivery_receipt));result.recipient_country=raw.recipient_country||'VN';result.scope=result.recipient_country==='VN'?'domestic':'international';if(result.parcel==='goods'&&!raw.goods_description)errors.push('Hàng hóa cần kê khai nội dung.');result.invoice_number=String(raw.invoice_no??'').trim();if(result.invoice_number.length>100)errors.push('Số hóa đơn không quá 100 ký tự.');if(result.invoice_number)result.invoice_id=find(invoices,'invoice_no',result.invoice_number)?.id??null;
  }
  const identity=norm(kind==='allocation_history'?[raw.employee_code,result.category_id,raw.reference].join('|'):kind==='shipments'?raw.tracking_code:kind==='opening'?raw.item_code:raw.code||raw.employee_code);if(identity){if(seen.has(identity))errors.push('Trùng mã trong tệp.');seen.add(identity);if(kind==='items'&&find(dir.items,'code',raw.code)||kind==='departments'&&find(dir.departments,'code',raw.code))errors.push('Mã đã có trong danh mục.');}
  preview.push({row,values:raw,errors,action:kind==='employees'&&result.id?'update':'create'});normalized.push(result);
 }
 if(!preview.length)throw new AppError('IMPORT_INVALID');const failed=preview.filter(x=>x.errors.length).length;const payload={kind,file_name:file.name,hash:createHash('sha256').update(bytes).digest('hex'),rows:normalized};const impact=['departments','employees','contacts','items','units','groups','conversions'].includes(kind)?await read('directory_impact',{operation:'import.commit',payload}):null;const stage=JSON.stringify({user:user.id,expires:Date.now()+30*60000,payload,impact_token:impact?.token});const signature=createHmac('sha256',await signingKey()).update(stage).digest('hex');return NextResponse.json({preview,valid:preview.length-failed,failed,total:preview.length,updates:preview.filter(r=>r.action==='update').length,...(!failed?{stage,signature}:{})},{headers:{'Cache-Control':'no-store'}});
 }catch(e){return NextResponse.json(errorResult(e),{status:errorStatus(e)});}}
