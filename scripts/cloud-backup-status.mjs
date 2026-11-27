import {createClient} from '@supabase/supabase-js';
const client=createClient(process.env.NEXT_PUBLIC_SUPABASE_URL,process.env.SUPABASE_SERVICE_ROLE_KEY,{auth:{persistSession:false,autoRefreshToken:false}});
const {error}=await client.rpc('ops_backup_status',{p:{state:process.env.BACKUP_JOB_STATE==='success'?'success':'failed',run_url:'https://github.com/Yuhaig159/vfc-hanh-chinh/actions/runs/'+process.env.GITHUB_RUN_ID}});if(error)throw Error('BACKUP_STATUS_UNAVAILABLE');
console.log('Backup job status recorded.');
