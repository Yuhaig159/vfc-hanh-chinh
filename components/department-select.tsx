import type {SelectHTMLAttributes} from 'react';
import {organizationTree} from '@/lib/organization';
import type {Row} from '@/lib/types';
type Props=SelectHTMLAttributes<HTMLSelectElement>&{departments:Row[];allowGroups?:boolean;includeInactive?:boolean;emptyLabel?:string};
export function DepartmentSelect({departments,allowGroups=false,includeInactive=false,emptyLabel='Chọn đơn vị',...props}:Props){
 const selected=String(props.value??props.defaultValue??''),tree=organizationTree(departments),roots=tree.filter(d=>d.depth===0),options=tree.filter(d=>(d.is_active||includeInactive||d.id===selected)&&(!d.is_group||allowGroups));
 return <select {...props} aria-label={props['aria-label']??'Phòng ban'}><option value="">{emptyLabel}</option>{roots.map(root=>{const rows=options.filter(d=>d.path_ids[0]===root.id);return rows.length>0&&<optgroup label={root.name} key={root.id}>{rows.map(d=><option key={d.id} value={d.id}>{(d.is_group?'Toàn bộ ':'')+d.path_names.join(' › ')}{d.is_active?'':' · Ngừng sử dụng'}</option>)}</optgroup>;})}</select>;
}
