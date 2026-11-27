import {createClient} from '@supabase/supabase-js';
import {fileURLToPath} from 'node:url';
export async function recoverMember({client,email,password}){
 if(!/^[^\s@]+@vfc\.com\.vn$/i.test(email)||password.length<12||password.length>128)throw Error('RECOVERY_INPUT_INVALID');
 // Match one provisioned, active app member. Never create a new account or change membership.
 const {data:users,error}=await client.auth.admin.listUsers({page:1,perPage:1000});if(error)throw Error('RECOVERY_UNAVAILABLE');
 const user=users.users.find(u=>u.email?.toLowerCase()===email.toLowerCase());if(!user)throw Error('RECOVERY_MEMBER_REQUIRED');
 const member=await client.from('app_members').select('user_id,is_active').eq('user_id',user.id).single();if(member.error||!member.data?.is_active)throw Error('RECOVERY_MEMBER_REQUIRED');
 const updated=await client.auth.admin.updateUserById(user.id,{password});if(updated.error)throw Error('RECOVERY_UNAVAILABLE');return {ok:true};
}
if(process.argv[1]===fileURLToPath(import.meta.url)){
 const password=process.env.VFC_RECOVERY_PASSWORD??'';delete process.env.VFC_RECOVERY_PASSWORD;
 const client=createClient(process.env.NEXT_PUBLIC_SUPABASE_URL,process.env.SUPABASE_SERVICE_ROLE_KEY,{auth:{persistSession:false,autoRefreshToken:false}});
 await recoverMember({client,email:process.argv[2]??'',password});console.log('Đã cập nhật mật khẩu cho tài khoản đã được xác minh. Không in mật khẩu hoặc khóa.');
}
