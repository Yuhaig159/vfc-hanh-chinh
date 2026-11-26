import {read} from './server';
import {AppError} from './errors';
import type {Row} from './types';

// Full roster is only requested for an explicit import or export, never for page navigation.
export async function allPeople():Promise<Row[]>{
 const first=await read('people',{inactive:'1',limit:100,page:1});
 if(Number(first.total)>20000)throw new AppError('EXPORT_TOO_LARGE');
 const rows:Row[]=[...first.rows];
 for(let page=2;rows.length<Number(first.total);page++){
  const next=await read('people',{inactive:'1',limit:100,page});
  if(!next.rows.length)throw new AppError('STALE_VERSION');
  rows.push(...next.rows);
 }
 if(new Set(rows.map(r=>r.id)).size!==Number(first.total))throw new AppError('STALE_VERSION');
 return rows;
}
