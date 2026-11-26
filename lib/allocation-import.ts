import {allocationCategories,sectors,workRoles,blueClasses,allocationKinds} from './allocations';
import {searchText} from './format';
import type {Row} from './types';
export const profileImportFields:[string,string,boolean][]=[['sector','Ngành hoặc khối',false],['work_role','Công việc thực tế',false],['blue_class','Nhóm áo xanh',false],['field_work','Làm việc hiện trường',false],['fumigation_work','Trực tiếp công tác khử trùng',false],['packing_work','Sản xuất nhà máy đóng gói',false],['hospitality','PCO khách sạn resort nhà hàng',false],['profile_confirmed','Đã xác nhận công việc',false],...allocationCategories.map(([id,name])=>['size_'+id,'Cỡ '+name,false] as [string,string,boolean])];
export function normalizeProfileImport(raw:Row,result:Row,errors:string[]){
 const profile:Row={},sizes:Row={};
 for(const [key,field,choices] of [['sector','sector',sectors],['work_role','role',workRoles],['blue_class','blue_class',blueClasses]] as [string,string,Record<string,string>][]){if(!raw[key])continue;const found=Object.entries(choices).find(([k,v])=>searchText(raw[key])===searchText(v)||searchText(raw[key])===searchText(k));if(!found)errors.push('Chưa nhận diện được '+profileImportFields.find(x=>x[0]===key)?.[1].toLowerCase()+'. Dùng đúng lựa chọn trong mẫu.');else profile[field]=found[0];}
 for(const field of ['field_work','fumigation_work','packing_work','hospitality','profile_confirmed']){if(!raw[field])continue;const value=searchText(raw[field]);if(!['co','khong','yes','no','true','false','1','0'].includes(value))errors.push('Trường xác nhận dùng Có hoặc Không.');else profile[field==='profile_confirmed'?'confirmed':field]=['co','yes','true','1'].includes(value);}
 if(Object.keys(profile).length&&!('confirmed'in profile))profile.confirmed=false;
 if(Object.keys(profile).length)result.work_profile=profile;
 for(const [id] of allocationCategories)if(raw['size_'+id]){if(raw['size_'+id].length>80)errors.push('Cỡ trang phục quá dài.');sizes[id]=raw['size_'+id];}
 if(Object.keys(sizes).length)result.size_profile=sizes;
}
export function flattenProfile(e:Row):Row{const p=e.work_profile??{},r:Row={};r.sector=sectors[p.sector]??'';r.work_role=workRoles[p.role]??'';r.blue_class=blueClasses[p.blue_class]??'';for(const key of ['field_work','fumigation_work','packing_work','hospitality'])r[key]=p[key]===true?'Có':p[key]===false?'Không':'';r.profile_confirmed=p.confirmed===true?'Có':'Không';for(const [id] of allocationCategories)r['size_'+id]=e.size_profile?.[id]??'';return r;}
export function importCategory(value:string){return allocationCategories.find(([id,name])=>searchText(value)===searchText(name)||value===id)?.[0];}
export function importAllocationKind(value:string){return Object.entries(allocationKinds).find(([key,name])=>searchText(value)===searchText(name)||value===key)?.[0];}
