import {NextRequest,NextResponse} from 'next/server';
import ExcelJS from 'exceljs';
import {requireMember,read} from '@/lib/server';
import {requireOrigin,detectFile} from '@/lib/files';
import {readForm,errorStatus} from '@/lib/http';
import {boundedWorkbook} from '@/lib/archive-limits';
import {uploadLimitBytes,requestLimitBytes} from '@/lib/upload-limits';
import {AppError,errorResult} from '@/lib/errors';
import {annualMapping,normalizeAnnualRows} from '@/lib/allocation-annual';
import type {Row} from '@/lib/types';
export async function POST(req:NextRequest){try{
 requireOrigin(req);await requireMember();if(Number(req.headers.get('content-length')??0)>requestLimitBytes)throw new AppError('FILE_REJECTED');
 const form=await readForm(req),file=form.get('file');if(!(file instanceof File)||!file.size||file.size>uploadLimitBytes||!file.name.toLowerCase().endsWith('.xlsx'))throw new AppError('FILE_REJECTED');
 const bytes=new Uint8Array(await file.arrayBuffer());if(!detectFile(bytes).includes('spreadsheet'))throw new AppError('FILE_REJECTED');boundedWorkbook(bytes);const book=new ExcelJS.Workbook();await book.xlsx.load(bytes as any);const sheet=book.worksheets[0];if(!sheet||sheet.rowCount>5010||sheet.columnCount>60)throw new AppError('IMPORT_INVALID');
 const cell=(row:number,col:number)=>{const value=sheet.getRow(row).getCell(col).value;if(value instanceof Date)return value.toISOString().slice(0,10);if(value&&typeof value==='object')throw new AppError('IMPORT_INVALID');const text=String(value??'').trim();if(text.length>2000)throw new AppError('IMPORT_INVALID');return text;};
 let header=Number(form.get('header')||0);if(!header){header=1;for(let row=1;row<=Math.min(10,sheet.rowCount);row++){const headers=Array.from({length:sheet.columnCount},(_,i)=>cell(row,i+1)),map=annualMapping(headers);if(map.employee_code>=0&&(form.get('mode')==='sizes'||map.full_name>=0)){header=row;break;}}}
 if(!Number.isInteger(header)||header<1||header>10)throw new AppError('IMPORT_INVALID');const headers=Array.from({length:sheet.columnCount},(_,i)=>cell(header,i+1)),mapping=form.get('mapping')?JSON.parse(String(form.get('mapping'))):annualMapping(headers);
 if(Object.values(mapping).some(v=>!Number.isInteger(v)||Number(v)<-1||Number(v)>=headers.length))throw new AppError('IMPORT_INVALID');
 const grid:string[][]=[];for(let row=header+1;row<=sheet.rowCount;row++){const values=Array.from({length:sheet.columnCount},(_,i)=>cell(row,i+1));if(values.some(Boolean))grid.push(values);}if(!grid.length||grid.length>5000)throw new AppError('IMPORT_INVALID');const rows=normalizeAnnualRows(grid,mapping,String(form.get('mode')??'roster'));
 const reference=await read('allocation_annual',{preview:'true',id:String(form.get('id')??'')}),norm=(value:string)=>value.replace(/\s/g,'').toUpperCase(),oldCodes=new Set<string>(reference.rows.map((row:Row)=>norm(row.snapshot.employee_code))),newCodes=new Set(rows.map(row=>norm(row.source.employee_code)));
 const aliases=new Map<string,Row>(reference.aliases.map((alias:Row)=>[alias.group_key,alias.profile])),oldAreas=new Map<string,string>(reference.rows.map((r:Row)=>[norm(r.snapshot.employee_code),r.snapshot.annual_source?.area??'']));
 for(const row of rows){const group=row.source.group_key,unit=row.source.unit||'Chưa ghi đơn vị',area=row.source.area_provided?row.source.area:oldAreas.get(norm(row.source.employee_code));const profile=(area?aliases.get(group+'|unit:'+unit+'|area:'+area)??aliases.get(group+'|area:'+area):undefined)??aliases.get(group+'|unit:'+unit)??aliases.get(group);if(profile)row.source.work_profile=profile;if(form.get('mode')==='sizes'&&!oldCodes.has(norm(row.source.employee_code)))row.errors.push('Mã nhân viên không thuộc danh sách đang cập nhật');}
 const diff={added:rows.filter(row=>!oldCodes.has(norm(row.source.employee_code))).length,existing:rows.filter(row=>oldCodes.has(norm(row.source.employee_code))).length,removed:[...oldCodes].filter(code=>!newCodes.has(code)).length};
 return NextResponse.json({headers,mapping,header,file_name:file.name,rows,total:rows.length,diff,failed:rows.filter(r=>r.errors.length).length},{headers:{'Cache-Control':'no-store'}});
 }catch(e){return NextResponse.json(errorResult(e),{status:errorStatus(e)});}}
