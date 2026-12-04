import type {Row} from './types';
export const organizationTypes:Record<string,string>={executive:'Ban Điều hành',division:'Nhóm ngành',sector:'Ngành',branch:'Chi nhánh',group:'Nhóm / Khối',department:'Phòng ban',team:'Bộ phận',region:'Khu vực'};
export const organizationParents:Record<string,string[]>={sector:['division'],branch:['division','sector','group'],group:['executive','division','sector','branch','group'],department:['executive','division','sector','branch','group','department'],team:['executive','division','sector','branch','group','department','team'],region:['division','sector','branch','group']};
export function organizationTree(rows:Row[]){
 rows=rows.filter(r=>r.is_active!==false||!['kt','pco'].includes(r.system_key));
 const byId=new Map(rows.map(r=>[r.id,r])),children=new Map<string,Row[]>();
 for(const r of rows){const parent=byId.has(r.parent_id)?r.parent_id:'';const list=children.get(parent)??[];list.push(r);children.set(parent,list);}
 for(const list of children.values())list.sort((a,b)=>Number(a.sort_order??1000)-Number(b.sort_order??1000)||a.name.localeCompare(b.name,'vi'));
 const ordered:Row[]=[],seen=new Set<string>();
 function walk(id:string,parents:Row[]){for(const r of children.get(id)??[]){if(seen.has(r.id))continue;seen.add(r.id);const path=[...parents,r];ordered.push({...r,depth:parents.length,path_ids:path.map(p=>p.id),path_names:path.map(p=>p.name),parent_name:parents.at(-1)?.name??'',child_count:children.get(r.id)?.length??0});walk(r.id,path);}}
 walk('',[]);return ordered;
}
export function organizationDescendants(rows:Row[],id:string){return new Set(organizationTree(rows).filter(r=>r.path_ids.includes(id)).map(r=>r.id));}
