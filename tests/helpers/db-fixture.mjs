// Explicit acceptance for test fixture setup only. Runtime commands never auto-confirm.
export * from '../../scripts/db-core.mjs';
import {command as rawCommand,read} from '../../scripts/db-core.mjs';
export async function command(db,userId,op,payload,key){
 if((op==='directory.save'||op==='allocation.profile'||op==='import.commit'&&['departments','employees','contacts','items','units','groups','conversions'].includes(payload.kind))&&!payload.confirmation){const impact=await read(db,userId,'directory_impact',{operation:op,payload});payload={...payload,confirmation:'Tôi đồng ý',impact_token:impact.token};}
 return rawCommand(db,userId,op,payload,key);
}
