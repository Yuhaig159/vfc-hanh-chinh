'use client';
import {useState} from 'react';
import {Trash2} from 'lucide-react';
import {Modal,useCommand} from './ui';
import {DepartmentSelect} from './department-select';
import {DirectoryConfirmation} from './directory-confirmation';
import {organizationDescendants} from '@/lib/organization';
import type {Row} from '@/lib/types';
export function OrganizationRemove({row,departments}:{row:Row;departments:Row[]}){
 const [open,setOpen]=useState(false),[target,setTarget]=useState(''),[pending,setPending]=useState<Row|null>(null),cmd=useCommand(),blocked=organizationDescendants(departments,row.id);
 if(row.system_key||!row.is_active)return null;
 return <><button type="button" className="icon-button" aria-label={'Xóa '+row.name} title={'Xóa '+row.name} onClick={()=>{cmd.clear();setOpen(true);}}><Trash2 size={16}/></button><Modal open={open} title={'Xóa '+row.name} onClose={()=>setOpen(false)}><p>Đơn vị và các cấp trực thuộc sẽ ngừng sử dụng. Các chứng từ trước đây vẫn được giữ để tra cứu.</p><label className="field"><span>Chuyển nhân sự đang làm việc sang (nếu có)</span><DepartmentSelect departments={departments.filter(d=>!blocked.has(d.id))} value={target} onChange={e=>setTarget(e.target.value)} emptyLabel="Chọn đơn vị tiếp nhận"/></label>{cmd.feedback}<div className="dialog-actions"><button type="button" className="button secondary" onClick={()=>setOpen(false)}>Đóng</button><button type="button" className="button primary" onClick={()=>setPending({kind:'departments',id:row.id,version:row.version,replacement_id:target})}>Kiểm tra và tiếp tục</button></div></Modal><DirectoryConfirmation operation="directory.delete" payload={pending} busy={cmd.busy} onClose={()=>setPending(null)} onConfirm={async p=>{const result=await cmd.run('directory.delete',p,'Đã ngừng sử dụng đơn vị và cấp trực thuộc.');setPending(null);if(result)setOpen(false);}}/></>;
}
