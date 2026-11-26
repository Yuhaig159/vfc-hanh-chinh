import {spawn} from 'node:child_process';
import {resolve} from 'node:path';
import {root} from './db-core.mjs';
const children=[];
const webPort=Number(process.env.VFC_WEB_PORT??3000),runtimePort=Number(process.env.VFC_RUNTIME_PORT??54329);
if(!Number.isInteger(webPort)||!Number.isInteger(runtimePort)||webPort<1024||webPort>65535||runtimePort<1024||runtimePort>65535)throw new Error('Invalid local ports');
const production=process.argv.includes('--production');
async function healthy(url){try{return(await fetch(url,{signal:AbortSignal.timeout(1000)})).ok;}catch{return false;}}
if(await healthy('http://127.0.0.1:'+webPort+'/api/health')){console.log('Ứng dụng đã chạy tại http://localhost:'+webPort);process.exit(0);}
if(process.env.DATA_PROVIDER!=='supabase'&&!await healthy('http://127.0.0.1:'+runtimePort+'/health')){
 const database=spawn(process.execPath,[resolve(root,'scripts/local-db.mjs')],{cwd:root,stdio:'inherit',windowsHide:true,env:{...process.env,APP_ENV:'local'}});children.push(database);
 let ready=false;
 for(let attempt=0;attempt<120;attempt++){if(await healthy('http://127.0.0.1:'+runtimePort+'/health')){ready=true;break;}await new Promise(r=>setTimeout(r,500));}
 if(!ready){database.kill();throw new Error('Local database did not start');}
}
const web=spawn(process.execPath,[resolve(root,'node_modules/next/dist/bin/next'),production?'start':'dev','--hostname','127.0.0.1','--port',String(webPort)],{cwd:root,stdio:'inherit',windowsHide:true,env:{...process.env,APP_ENV:process.env.APP_ENV||'local',...(production?{NEXT_DIST_DIR:process.env.NEXT_DIST_DIR??'.next-build'}:{})}});children.push(web);
for(const child of children)child.on('exit',code=>{if(code){for(const c of children)if(c!==child)c.kill();process.exitCode=code;}});
function stop(){for(const child of children)child.kill();}process.on('SIGINT',stop);process.on('SIGTERM',stop);
