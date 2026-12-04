import Link from 'next/link';
import {read} from '@/lib/server';
import {PageHeader} from '@/components/page';
import {PrintButton} from '@/components/record-actions';
import {AnnualAcknowledgement} from '@/components/allocations/annual-ack';
import {allocationCategoryRank} from '@/lib/allocations';
import {date,quantity} from '@/lib/format';
import type {Row} from '@/lib/types';
export default async function AnnualPrint({params,searchParams}:{params:Promise<{id:string}>;searchParams:Promise<Row>}){
 const {id}=await params,p=await searchParams,actual=p.mode==='actual',scope=Object.fromEntries(['industry','unit','area','q','category_id'].filter(key=>p[key]).map(key=>[key,p[key]]));
 const [data,config]=await Promise.all([read(actual?'allocation_annual_receipt':'allocation_annual',{id,...scope,...(!actual&&p.problem?{problem:p.problem}:{}),limit:5000,page:1}),read('allocation_config')]);
 const rows:Row[]=actual?data.rows:data.rows.filter((r:Row)=>Object.values(r.items).some((i:any)=>Number(i.quantity)>0)).map((r:Row)=>({employee_id:r.employee_id,employee_code:r.snapshot.employee_code,full_name:r.snapshot.full_name,...r.snapshot.annual_source,sizes:r.snapshot.size_profile,quantities:Object.fromEntries(Object.entries(r.items).map(([key,value]:[string,any])=>[key,value.quantity]))}));
 const categories:Row[]=config.categories.filter((c:Row)=>(!p.category_id||c.id===p.category_id)&&rows.some(r=>Number(r.quantities[c.id])>0)).sort((a:Row,b:Row)=>allocationCategoryRank(a.id)-allocationCategoryRank(b.id));
 const groups=new Map<string,Row[]>();for(const row of rows){const key=JSON.stringify([row.industry,row.unit]);groups.set(key,[...(groups.get(key)??[]),row]);}
 return <div className="annual-signature-sheet"><PageHeader title={actual?'Danh sách cấp phát và ký nhận':'Danh sách dự kiến cấp phát'} description={data.run.name}><Link className="button secondary" href={'/kho/dong-phuc?id='+id}>Về đợt cấp</Link><PrintButton label="In danh sách theo đơn vị"/></PageHeader><p>{actual?'Số lượng đã ghi giao thực tế. Chữ ký do người nhận ký trực tiếp.':'Bảng chuẩn bị, chưa ghi xuất kho. Chỉ ký khi thực nhận; ghi giao trên app sau khi đối chiếu số phát thực tế.'} Ngày tính định mức: {date(data.run.cutoff)}.</p>
  {[...groups].map(([key,people])=>{const unitCategories=categories.filter(c=>people.some(person=>Number(person.quantities[c.id])>0));return <section className="annual-print-section" key={key}><h2>{people[0].industry} · {people[0].unit}</h2><p>{quantity(people.length)} nhân viên</p><div className="table-wrap"><table><thead><tr><th>STT</th><th>Họ tên / Mã nhân viên</th>{unitCategories.map(c=><th key={c.id}>{c.name}<small>{c.unit}</small></th>)}<th className="allocation-signature-col">Chữ ký người nhận</th></tr></thead><tbody>{people.map((r,index)=><tr key={r.employee_id}><td>{index+1}</td><td><strong>{r.full_name}</strong><small>{r.employee_code}</small></td>{unitCategories.map(c=><td key={c.id}>{Number(r.quantities[c.id])>0?quantity(r.quantities[c.id]):'—'}{r.sizes?.[c.id]&&<small>Cỡ {r.sizes[c.id]}</small>}</td>)}<td className="allocation-signature-col"/></tr>)}</tbody></table></div></section>;})}
  {!rows.length&&<p className="notice">Không có số lượng {actual?'đã giao':'dự kiến'} trong phạm vi này.</p>}
  {actual&&rows.length>0&&<AnnualAcknowledgement run={data.run} scope={scope} allSigned={rows.every(r=>r.acknowledged)}/>}
 </div>;
}
