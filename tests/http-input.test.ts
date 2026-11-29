import {it,expect} from 'vitest';
import {readJson,errorStatus} from '../lib/http';
it('maps well-formed non-object JSON to a client error',async()=>{
 for(const value of [null,[],0,false,'text']){
  const req=new Request('http://localhost/api/import',{method:'POST',body:JSON.stringify(value)});
  try{await readJson(req);throw Error('Unexpected acceptance');}catch(e){expect(errorStatus(e)).toBe(400);}
 }
});
it('accepts object JSON and rejects malformed JSON',async()=>{
 expect(await readJson(new Request('http://localhost/api/import',{method:'POST',body:'{"action":"refresh"}'}))).toEqual({action:'refresh'});
 await expect(readJson(new Request('http://localhost/api/import',{method:'POST',body:'{'}))).rejects.toMatchObject({code:'VALIDATION'});
});
