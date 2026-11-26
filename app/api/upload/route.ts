import {NextRequest,NextResponse} from 'next/server';
import {randomUUID} from 'node:crypto';
import ExcelJS from 'exceljs';
import {execute,requireMember} from '@/lib/server';
import {requireOrigin,detectFile,safeFilename} from '@/lib/files';
import {storeAttachment} from '@/lib/storage';
import {AppError,errorResult} from '@/lib/errors';
import {errorStatus} from '@/lib/http';
import {boundedWorkbook} from '@/lib/archive-limits';
import {uploadLimitBytes,requestLimitBytes} from '@/lib/upload-limits';
export async function POST(req:NextRequest){try{
 requireOrigin(req);await requireMember();if(Number(req.headers.get('content-length')??0)>requestLimitBytes)throw new AppError('FILE_REJECTED');
 const form=await req.formData(),file=form.get('file');if(!(file instanceof File)||file.size===0||file.size>uploadLimitBytes)throw new AppError('FILE_REJECTED');
 const bytes=new Uint8Array(await file.arrayBuffer()),mime=detectFile(bytes);
 const extensions:Record<string,string[]>={'application/pdf':['pdf'],'image/png':['png'],'image/jpeg':['jpg','jpeg'],'image/webp':['webp'],'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet':['xlsx']};
 if(!extensions[mime].includes(file.name.split('.').pop()?.toLowerCase()??''))throw new AppError('FILE_REJECTED');
 if(mime.includes('spreadsheet')){boundedWorkbook(bytes);const w=new ExcelJS.Workbook();await w.xlsx.load(bytes as any);if(!w.worksheets.length)throw new AppError('FILE_REJECTED');}
 const target={object_type:String(form.get('object_type')),object_id:String(form.get('object_id'))};
 const object=await storeAttachment(bytes,mime,target);
 const data=await execute('attachment.add_blob',{...target,id:object.id,name:safeFilename(file.name)},randomUUID());
 return NextResponse.json({ok:true,data},{headers:{'Cache-Control':'private, no-store'}});
 }catch(e){return NextResponse.json(errorResult(e),{status:errorStatus(e)});}}
