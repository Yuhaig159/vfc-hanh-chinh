'use client';
import Link from 'next/link';
import {useEffect,useState} from 'react';
import {ActionBar} from '@/components/action-bar';
import {PeoplePicker} from '@/components/people-picker';
import {DateField} from '@/components/date-field';
import {useCommand,Busy} from '@/components/ui';
import {allocationCategoryRank,allocationKinds,allocationStates,canChooseAllocation} from '@/lib/allocations';
import {quantity,date} from '@/lib/format';
import {InlineWorkProfile,StockChoiceFields,allocationChoice,choiceReady,useAllocationWorkflow} from './workflow-fields';
import type {Directory,Row} from '@/lib/types';

export function PersonIssue({directory,config,stock,initialPerson=''}:{directory:Directory;config:Row;stock:Row[];initialPerson?:string}){
 const [person,setPerson]=useState(initialPerson);
 return <section className="panel allocation-person" id="cap-theo-nguoi"><div className="panel-heading"><div><h2>Cấp theo người</h2><p>Chọn người, chọn đồ thực giao và ghi chung một phiếu xuất.</p></div></div><div className="allocation-person-picker field"><label>Nhân sự cần cấp</label><PeoplePicker value={person} onChange={setPerson} initial={directory.employees} ariaLabel="Nhân sự cần cấp đồng phục"/></div>
  {person?<PersonIssueSheet key={person} personId={person} directory={directory} config={config} stock={stock}/>:<p className="panel-subnote">Chọn một nhân sự để xem định mức và những món còn được nhận.</p>}
 </section>;
}

function PersonIssueSheet({personId,directory,config,stock}:{personId:string;directory:Directory;config:Row;stock:Row[]}){
 const [kind,setKind]=useState('periodic'),[approval,setApproval]=useState<Row>({reason:'',manager_name:'',confirmation_note:''}),[day,setDay]=useState(directory.today),[choices,setChoices]=useState<Row>({}),[result,setResult]=useState<Row|null>(null),[ack,setAck]=useState(false),cmd=useCommand(),load=useAllocationWorkflow({person:personId,date:day,kind}),record=load.data?.rows[0],person=record?.snapshot;
 useEffect(()=>{if(record&&window.location.hash.startsWith('#allocation-row-'))document.getElementById(window.location.hash.slice(1))?.scrollIntoView({block:'center'});},[record]);
 const rows=[...(record?.evaluations??[])].sort((a:Row,b:Row)=>allocationCategoryRank(a.category.id)-allocationCategoryRank(b.category.id)),excluded=rows.filter((r:Row)=>['not_applicable','inactive'].includes(r.evaluation.status)),visible=rows.filter((r:Row)=>!['not_applicable','inactive'].includes(r.evaluation.status)),chosen=rows.filter((row:Row)=>choices[row.category.id]?.selected&&canChooseAllocation(row.evaluation.status));
 const value=(row:Row)=>choices[row.category.id]??allocationChoice(row,person);
 const set=(id:string,v:Row)=>setChoices(old=>({...old,[id]:v}));
 async function deliver(){if(!person||!chosen.length)return;const r=await cmd.run('allocation.person_deliver',{employee_id:person.id,employee_version:person.version,date:day,kind,...approval,acknowledged:ack,rows:chosen.map((row:Row)=>{const v=value(row);return {category_id:row.category.id,quantity:Number(v.quantity),size:v.size,components:v.components.map((p:Row)=>({...p,per_unit:Number(p.per_unit)}))};})},'Đã ghi phiếu xuất cho các món đã chọn.');if(r){setResult(r);setChoices({});load.reload();}}
 return <div className="allocation-person-sheet">
  <div className="allocation-person-date"><label className="field"><span>Ngày giao</span><DateField value={day} max={directory.today} required onChange={value=>{setDay(value);setChoices({});setResult(null);}}/></label>{load.data&&<p className="form-note">Tính các lần đã cấp từ {date(load.data.history_from)}.</p>}</div>
  {load.loading&&<p role="status">Đang xem các món được cấp…</p>}{load.error&&<p className="notice error" role="alert">{load.error}</p>}{!load.loading&&load.data&&!record&&<p className="notice warning">Nhân sự này không làm việc tại ngày giao đã chọn. Kiểm tra lại ngày giao hoặc thông tin nhân sự.</p>}
  <details className="allocation-person-advanced"><summary>Nâng cao</summary><div className="form-grid"><label className="field"><span>Hình thức cấp</span><select value={kind} onChange={e=>{setKind(e.target.value);setChoices({});}}>{Object.entries(allocationKinds).map(([id,name])=><option key={id} value={id}>{name}</option>)}</select></label>{kind!=='periodic'&&([['reason','Lý do cấp thêm'],['manager_name','Người quản lý đã đồng ý'],['confirmation_note','Căn cứ đã có']] as [string,string][]).map(([id,label])=><label className="field" key={id}><span>{label} *</span><input maxLength={1000} value={approval[id]} onChange={e=>setApproval(old=>({...old,[id]:e.target.value}))}/></label>)}</div></details>
  {person&&<>
   <InlineWorkProfile key={person.version} person={person} expanded={load.data!.issues.profile>0} onSaved={()=>{setChoices({});load.reload();}}/>
   <div className="table-wrap allocation-person-table"><table><thead><tr><th><span className="sr-only">Chọn món</span></th><th>Loại đồ</th><th className="numeric">Định mức</th><th className="numeric">Đã nhận</th><th className="numeric">Còn được nhận</th><th>Mặt hàng và cỡ xuất kho</th><th>Lần này</th></tr></thead><tbody>
    {visible.map((row:Row)=>{const c=row.category,ev=row.evaluation,v=value(row),enabled=canChooseAllocation(ev.status);return <tr key={c.id} id={'allocation-row-'+c.id} className={v.selected?'is-selected':!enabled?'allocation-unavailable':''}>
     <td><input type="checkbox" aria-label={'Cấp '+c.name} disabled={!enabled||cmd.busy} checked={!!v.selected} onChange={e=>set(c.id,{...v,selected:e.target.checked})}/></td>
     <td><strong>{c.name}</strong><small>{ev.manual?'Thủ kho quyết định lượng cấp':enabled&&choiceReady(v,c)?'Đã chọn mặt hàng và cỡ':allocationStates[ev.status]??ev.status}</small>{!enabled&&<small>{ev.reason}</small>}</td>
     <td className="numeric">{ev.quota==null?enabled?'Theo nhu cầu':'—':quantity(ev.quota)+' '+c.unit}</td><td className="numeric">{ev.used==null?'—':quantity(ev.used)}</td><td className="numeric">{ev.remaining==null?enabled?'Nhập lượng thực cấp':'—':quantity(ev.remaining)}</td>
     <td>{enabled?<StockChoiceFields row={row} person={person} value={v} onChange={next=>set(c.id,next)} directory={directory} config={{...config,recipes:load.data!.recipes??config.recipes}} stock={stock}/>:<span className="muted">{ev.status==='exhausted'?'Đã cấp đủ trong kỳ':'—'}</span>}</td>
     <td><label className="field"><span className="sr-only">Số lượng {c.name}</span><input aria-label={'Số lượng cấp '+c.name} className="allocation-qty" type="number" min="1" max={ev.remaining??1000000} step="1" value={v.quantity} disabled={!enabled||cmd.busy} onChange={e=>set(c.id,{...v,quantity:e.target.value,selected:true})}/><small>{c.unit}</small></label></td>
    </tr>;})}
   </tbody></table></div>
   {excluded.length>0&&<details className="allocation-excluded"><summary>{excluded.length} loại không thuộc diện cấp của người này</summary><ul>{excluded.map((r:Row)=><li key={r.category.id}>{r.category.name}</li>)}</ul></details>}
   <div className="allocation-person-submit"><label className="check-label"><input type="checkbox" checked={ack} onChange={e=>setAck(e.target.checked)}/>Đã có chữ ký người nhận</label><p className="form-note">Mặt hàng và cỡ bạn chọn sẽ được nhớ cho lần cấp sau. Có thể in phiếu rồi bổ sung ký nhận.</p>{cmd.feedback}<ActionBar className="form-actions"><span className="form-note left">Đã chọn {chosen.length} món cho {person.full_name}</span><button type="button" className="button primary" disabled={cmd.busy||load.loading||!day||kind!=='periodic'&&Object.values(approval).some(v=>!String(v).trim())||!chosen.length||chosen.some((r:Row)=>!choiceReady(value(r),r.category)||!Number.isInteger(Number(value(r).quantity))||Number(value(r).quantity)<=0||r.evaluation.remaining!=null&&Number(value(r).quantity)>Number(r.evaluation.remaining))} onClick={()=>void deliver()}><Busy busy={cmd.busy}>Ghi một phiếu xuất cho {chosen.length} món</Busy></button></ActionBar></div>
  </>}
  {result&&<div className="notice success allocation-issue-result" role="status"><strong>Đã ghi phiếu xuất.</strong><Link className="text-link" href={'/kho/phieu/'+result.documents[0]}>Mở phiếu xuất</Link><Link className="button secondary" href={'/kho/dong-phuc/'+result.campaign_id+'/ky-nhan'}>In và ký nhận</Link></div>}
 </div>;
}
