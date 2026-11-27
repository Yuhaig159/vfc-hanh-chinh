import 'server-only';
import ExcelJS from 'exceljs';
import {money,date,label} from './format';
import type {Row} from './types';
export async function workbookBuffer(title:string,columns:[string,string][],rows:Row[],note:string){
 const workbook=new ExcelJS.Workbook();workbook.creator='VFC';const sheet=workbook.addWorksheet(title.slice(0,31),{views:[{state:'frozen',ySplit:4}]});
 sheet.addRow([title]);sheet.mergeCells(1,1,1,Math.max(columns.length,1));sheet.getCell('A1').font={bold:true,size:16,color:{argb:'FF14695C'}};
 sheet.addRow([note]);sheet.mergeCells(2,1,2,Math.max(columns.length,1));sheet.addRow([]);sheet.addRow(columns.map(x=>x[1]));sheet.getRow(4).font={bold:true,color:{argb:'FFFFFFFF'}};sheet.getRow(4).fill={type:'pattern',pattern:'solid',fgColor:{argb:'FF14695C'}};sheet.getRow(4).height=26;
 for(const r of rows)sheet.addRow(columns.map(([key])=>{const v=r[key];if(v===null||v===undefined)return '';if(typeof v==='number')return Number.isSafeInteger(v)||!Number.isInteger(v)?v:String(v);if(typeof v==='boolean')return v?'Có':'Không';return String(v);}));
 sheet.columns.forEach((c,n)=>{c.width=Math.min(55,Math.max(16,columns[n][1].length+4));});sheet.autoFilter={from:{row:4,column:1},to:{row:Math.max(4,rows.length+4),column:columns.length}};
 sheet.eachRow((r,n)=>{if(n>4){r.font={size:11,color:{argb:'FF14695C'}};r.alignment={vertical:'top',wrapText:true};}});
 return new Uint8Array(await workbook.xlsx.writeBuffer());
}
export const shipmentColumns:[string,string][]=[['code','Mã nội bộ'],['sent_date','Ngày gửi'],['sender_name','Người gửi'],['department_code','Phòng ban'],['recipient_org_name','Công ty nhận'],['recipient_name','Người nhận'],['recipient_phone','Điện thoại'],['recipient_address','Địa chỉ'],['tracking_code','Mã vận đơn'],['cost_amount','Cước VND'],['cost_status','Tình trạng cước'],['adjustments','Điều chỉnh VND'],['invoice_no','Số hóa đơn'],['speed','Tốc độ'],['delivery_receipt','Báo phát'],['scope','Phạm vi'],['parcel','Loại bưu gửi'],['goods_description','Nội dung hàng hóa'],['status','Trạng thái'],['note','Ghi chú']];
export function translated(rows:Row[]){return rows.map(r=>({...r,invoice_no:r.invoice_number||r.invoice_no||'',sent_date:date(r.sent_date),cost_status:label(r.cost_status),speed:label(r.speed),scope:label(r.scope),parcel:label(r.parcel),status:label(r.status)}));}
