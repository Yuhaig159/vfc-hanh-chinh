import {createClient} from '@supabase/supabase-js';
import {randomBytes} from 'node:crypto';
const url=process.env.NEXT_PUBLIC_SUPABASE_URL;
if(!url||!['localhost','127.0.0.1'].includes(new URL(url).hostname)||process.env.APP_ENV!=='local')throw new Error('This script only provisions local Supabase test members');
const key=process.env.SUPABASE_SERVICE_ROLE_KEY;if(!key)throw new Error('Supply the local service role key only to this operational script');
const client=createClient(url,key,{auth:{persistSession:false,autoRefreshToken:false}});
for(const [email,display_name] of [['huy@vfc.local','Gia Huy'],['vanthu@vfc.local','Văn thư']]){
 const password=process.env.LOCAL_DEMO_PASSWORD;if(!password||password.length<12)throw new Error('Set LOCAL_DEMO_PASSWORD to a local test password of at least 12 characters');
 const {data,error}=await client.auth.admin.createUser({email,password,email_confirm:true});if(error)throw new Error(error.message);
 const {error:membershipError}=await client.from('app_members').insert({user_id:data.user.id,display_name});if(membershipError)throw new Error(membershipError.message);
 console.log('Created local member:',email);
}
