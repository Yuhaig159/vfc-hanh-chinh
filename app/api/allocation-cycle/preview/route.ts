import {NextRequest,NextResponse} from 'next/server';
import {requireOrigin} from '@/lib/files';
import {requireMember,read} from '@/lib/server';
import {readJson,errorStatus} from '@/lib/http';
import {errorResult} from '@/lib/errors';
export async function POST(req:NextRequest){try{requireOrigin(req);await requireMember();return NextResponse.json(await read('allocation_cycle_preview',await readJson(req)),{headers:{'Cache-Control':'no-store'}});}catch(e){return NextResponse.json(errorResult(e),{status:errorStatus(e)});}}
