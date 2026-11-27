'use client';
import {ActionBar} from '@/components/action-bar';
import {useState} from 'react';
import {Trash2} from 'lucide-react';
import {Modal,useCommand} from './ui';
import {DepartmentSelect} from './department-select';
import {DirectoryConfirmation} from './directory-confirmation';
import {organizationDescendants} from '@/lib/organization';
import type {Row} from '@/lib/types';
export function OrganizationRemove({row,departments,onDeleted}:{row:Row;departments:Row[];onDeleted?:(r:Row)=>void}){
 const [open,setOpen]=useState(false),[target,setTarget]=useState(''),[pending,setPending]=useState<Row|null>(null),cmd=useCommand(),blocked=organizationDescendants(departments,row.id);
 if(row.system_key)return null;
 return <><button type="button" className="icon-button" aria-label={'Xóa '+row.name} title={'Xóa '+row.name} onClick={()=>{cmd.clear();setTarget('');setOpen(true);}}><Trash2 size={16}/></button><Modal open={open} title={'Xóa '+row.name} onClose={()=>{if(!cmd.busy)setOpen(false);}}><p>Đơn vị và toàn bộ cấp trực thuộc sẽ bị xóa hẳn khỏi danh mục. Không thể khôi phục bằng nút sửa.</p><label className="field"><span>Đơn vị tiếp nhận dữ liệu liên quan (nếu có)</span><DepartmentSelect departments={departments.filter(d=>!blocked.has(d.id))} value={target} onChange={e=>setTarget(e.target.value)} emptyLabel="Chọn đơn vị tiếp nhận"/></label><p className="form-note">Nếu có nhân sự, chứng từ hoặc bình nước chưa thu vỏ, cần chọn đơn vị tiếp nhận. Tên và nội dung trên chứng từ đã ghi nhận vẫn được giữ nguyên.</p>{cmd.feedback}<ActionBar className="dialog-actions"><button type="button" className="button secondary" disabled={cmd.busy} onClick={()=>setOpen(false)}>Đóng</button><button type="button" className="button primary" disabled={cmd.busy} onClick={()=>setPending({kind:'departments',delete_mode:'permanent',id:row.id,version:row.version,replacement_id:target})}>Kiểm tra và tiếp tục</button></ActionBar></Modal><DirectoryConfirmation operation="directory.delete" payload={pending} busy={cmd.busy} onClose={()=>setPending(null)} onConfirm={async p=>{const result=await cmd.run('directory.delete',p,'Đã xóa đơn vị và cấp trực thuộc.');setPending(null);if(result){setOpen(false);onDeleted?.(result);}}}/></>;
}
