import{NextRequest,NextResponse}from'next/server';
import{requireMember}from'@/lib/server';
import{errorStatus}from'@/lib/http';
import{errorResult}from'@/lib/errors';
import{renderUserManual}from'@/lib/user-manual.mjs';
export async function GET(req:NextRequest){try{await requireMember();return new NextResponse(renderUserManual(req.nextUrl.origin),{headers:{'Content-Type':'text/html; charset=utf-8','Content-Disposition':'attachment; filename="Huong-dan-su-dung-VFC.html"','Cache-Control':'private, no-store'}});}catch(e){return NextResponse.json(errorResult(e),{status:errorStatus(e)});}}
