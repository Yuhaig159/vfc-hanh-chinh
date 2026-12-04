import {searchText} from './format';
import type {Row} from './types';

export const allocationIndustries=['Ngành Nông dược','Ngành KTR - PCO'];
// Organization labels are independent of the sector used to calculate quotas.
export function allocationIndustry(value:unknown):string{
 const text=String(value??'').trim(),normalized=searchText(text);
 if(/(^|[^a-z0-9])(pco|ktr?|kt)([^a-z0-9]|$)|khu trung/.test(normalized))return 'Ngành KTR - PCO';
 if(/nong duoc|(^|[^a-z0-9])nod([^a-z0-9]|$)/.test(normalized))return 'Ngành Nông dược';
 return text;
}
export function allocationBranchOptions(rows:Row[],industry:string):string[]{
 if(!industry)return [];
 return [...new Set<string>(rows.filter(r=>allocationIndustry(r.industry)===industry).map(r=>String(r.unit??'')).filter(Boolean))].sort((a,b)=>a.localeCompare(b,'vi',{numeric:true}));
}
export function allocationAreaOptions(rows:Row[],industry:string,unit:string):string[]{
 if(!industry||!unit)return [];
 return [...new Set<string>(rows.filter(r=>allocationIndustry(r.industry)===industry&&r.unit===unit).map(r=>String(r.area??'').trim()).filter(Boolean))].sort((a,b)=>a.localeCompare(b,'vi',{numeric:true}));
}
