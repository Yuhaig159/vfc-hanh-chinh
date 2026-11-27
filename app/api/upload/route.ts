import {requireMember} from '@/lib/server';
import {errorResult} from '@/lib/errors';
import {errorStatus} from '@/lib/http';
export async function POST(){try{await requireMember();return Response.json({ok:false,code:'FILE_UPLOAD_DISABLED',message:'Ứng dụng đã ngừng nhận tệp đính kèm. Hãy ghi số chứng từ hoặc ghi chú.'},{status:410,headers:{'Cache-Control':'private, no-store'}});}catch(e){return Response.json(errorResult(e),{status:errorStatus(e)});}}
