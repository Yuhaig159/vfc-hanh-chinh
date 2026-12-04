import {allocationCategories,defaultBlueClass} from './allocations';
import {searchText} from './format';
import {parseDateInput} from './date-time';
import type {Row} from './types';
import {uniformComponents} from './uniform-cycle';

export const annualFields:[string,string,boolean][]=[['employee_code','Mã nhân viên',true],['full_name','Họ và tên',true],['industry','Nhóm ngành',true],['unit','Phòng ban/Chi nhánh',false],['area','Khu vực/Bộ phận',false],['job_title','Chức danh',false],['position_name','Chức vụ',false],['gender','Giới tính',false],['joined_on','Ngày vào làm',false],['left_on','Ngày nghỉ việc',false],...uniformComponents.filter(([, , , ,size])=>size).map(([, ,name,key])=>['size_'+key,'Cỡ '+name,false] as [string,string,boolean])];
const aliases:Record<string,string[]>={employee_code:['ma nhan vien','ma nhan su','ma nv','msnv','mnv','employee code'],full_name:['ho va ten','ho ten','ten nhan vien','full name'],industry:['nhom nganh','nhom nganh/khoi','nganh/khoi','nganh hoac khoi','nganh','khoi','sector'],unit:['phong ban/chi nhanh (don vi)','don vi','phong ban','phong ban/chi nhanh','phong ban chi nhanh','chi nhanh','department'],area:['khu vuc/bo phan','khu vuc bo phan','khoi/bo phan','khoi bo phan','khu vuc','bo phan','region','area'],job_title:['chuc danh','cong viec','job title'],position_name:['chuc vu','position'],gender:['gioi tinh','gender'],joined_on:['ngay vao lam','ngay vao cong ty'],left_on:['ngay nghi viec']};
export const annualNorm=(value:unknown)=>searchText(value).replace(/[._–—-]/g,' ').replace(/\s*\/\s*/g,'/').replace(/\s+/g,' ').trim();
export function annualMapping(headers:string[]){return Object.fromEntries(annualFields.map(([key,label])=>{const legacy=allocationCategories.find(([id])=>key==='size_'+id);return [key,headers.findIndex(h=>[annualNorm(label),...(aliases[key]??[]),...(legacy?[annualNorm('Cỡ '+legacy[1])]:[])].includes(annualNorm(h.replace(/\s*\*$/,''))))];}));}
export function annualGroupKey(row:Row){const profile=suggestAnnualProfile(row);return [row.industry,profile.sector||row.unit,row.job_title,row.position_name].map(annualNorm).join('|');}
export function suggestAnnualProfile(row:Row):Row{
 const industry=annualNorm(row.industry),title=annualNorm([row.job_title,row.position_name].filter(Boolean).join(' '));
 const unit=annualNorm(row.unit),isPco=(v:string)=>/\bpco\b/.test(v),isKt=(v:string)=>/khu trung|\bktr?\b/.test(v);
 const combined=isPco(industry)&&isKt(industry),sectorSource=combined?unit:industry;
 const sector=isPco(sectorSource)&&!isKt(sectorSource)?'PCO':isKt(sectorSource)&&!isPco(sectorSource)?'KT':/\bnod\b|nong duoc/.test(industry)?'NOD':/ho tro|chuc nang|van phong cong ty/.test(industry)?'SUPPORT':'';
 let role='';
 if(/thu kho|nhan vien kho|warehouse/.test(title))role='warehouse';
 else if(/truong tram|pho tram/.test(title))role='station_lead';
 else if(/truong nhom/.test(title))role='team_lead';
 else if(/bao ve|an ninh/.test(title))role='security';
 else if(/tap vu|ve sinh/.test(title))role='cleaning';
 else if(/lai xe nang/.test(title))role='forklift_driver';
 else if(/lai xe con|tai xe con/.test(title))role='car_driver';
 else if(/lai xe|tai xe/.test(title)&&['PCO','KT'].includes(sector))role='service_driver';
 else if(/phong lab|thi nghiem|kiem nghiem/.test(title))role='lab';
 else if(/tt log|giao nhan/.test(title))role='logistics';
 else if(/truong.*ky thuat|pho.*ky thuat/.test(title)&&sector==='PCO')role='technical_head';
 else if(/chuyen vien ky thuat/.test(title)&&sector==='PCO')role='technical_specialist';
 else if(/ky thuat hien truong/.test(title))role='field_technician';
 else if(/cong nhan dich vu|nhan vien dich vu/.test(title))role='field_worker';
 else if(/co dien|\bkcs\b/.test(title))role='production_support';
 else if(/cong nhan san xuat/.test(title))role='production_worker';
 else if(/ky thuat toa nha/.test(title))role='building_technical';
 else if(/sales|marketing|kinh doanh|tiep thi|ban hang/.test(title))role='sales_marketing';
 else if(/giam doc|truong phong|pho phong|quan ly/.test(title))role='management';
 else if(/van phong|ke toan|nhan su|hanh chinh|thu ky|tro ly/.test(title))role='office';
 const profile:Row={sector,role,blue_class:defaultBlueClass(sector,role),confirmed:!!sector&&!!role};
 return profile;
}
export function normalizeAnnualRows(grid:string[][],mapping:Record<string,number>,mode='roster'){
 const seen=new Set<string>();return grid.map((values,index)=>{
  const source:Row={};for(const [key] of annualFields)source[key]=String(values[mapping[key]]??'').trim();
  const errors:string[]=[];for(const [key,label,required] of annualFields)if(required&&(mode!=='sizes'||key==='employee_code')&&!source[key])errors.push('Thiếu '+label.toLowerCase());
  const identity=source.employee_code.replace(/\s/g,'').toUpperCase();if(seen.has(identity))errors.push('Trùng mã nhân viên trong file');seen.add(identity);
  source.area_provided=Number.isInteger(mapping.area)&&mapping.area>=0;
  if(source.employee_code.length>80||source.full_name.length>240||source.industry.length>240||source.unit.length>240||source.area.length>240||source.job_title.length>240||source.position_name.length>240)errors.push('Thông tin dài quá giới hạn');
  for(const key of ['joined_on','left_on'])if(source[key]){source[key]=parseDateInput(source[key]);if(!source[key])errors.push('Ngày chưa hợp lệ');}
  if(source.joined_on&&source.left_on&&source.left_on<source.joined_on)errors.push('Ngày nghỉ việc trước ngày vào làm');
  const gender=annualNorm(source.gender);source.gender_provided=!!gender;source.gender=!gender?'chua_ro':({nam:'nam',nu:'nu',khac:'khac','chua ro':'chua_ro',male:'nam',female:'nu'} as Row)[gender];if(!source.gender)errors.push('Giới tính chưa hợp lệ');
  source.size_profile=Object.fromEntries(annualCategoriesWithSize().filter(id=>source['size_'+id]).map(id=>[id,source['size_'+id]]));
  if(Object.values(source.size_profile).some(size=>String(size).length>80))errors.push('Cỡ dài quá giới hạn');
  source.group_key=annualGroupKey(source);source.work_profile=suggestAnnualProfile(source);
  return {row:index+1,source,errors};
 });
}
function annualCategoriesWithSize(){return [...new Set([...allocationCategories.filter(([, , ,size])=>size).map(([id])=>id),...uniformComponents.filter(([, , , ,size])=>size).map(([, , ,key])=>key)])];}
