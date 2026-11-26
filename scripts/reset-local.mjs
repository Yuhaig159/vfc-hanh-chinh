import {spawnSync} from 'node:child_process';
if(process.env.APP_ENV!=='local'||process.env.DATA_PROVIDER!=='supabase'||process.env.CONFIRM_RESET_LOCAL!=='YES')throw new Error('Set APP_ENV=local, DATA_PROVIDER=supabase and CONFIRM_RESET_LOCAL=YES only for a disposable local database');
if(process.env.NEXT_PUBLIC_SUPABASE_URL&&!['localhost','127.0.0.1'].includes(new URL(process.env.NEXT_PUBLIC_SUPABASE_URL).hostname))throw new Error('Refusing nonlocal database reset');
const result=spawnSync(process.platform==='win32'?'pnpm.cmd':'pnpm',['exec','supabase','db','reset','--local'],{stdio:'inherit',shell:process.platform==='win32'});process.exitCode=result.status??1;
