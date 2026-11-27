import {afterAll,beforeEach,expect,it,vi} from 'vitest';
const mocks=vi.hoisted(()=>({claims:vi.fn(),rpc:vi.fn()}));
vi.mock('server-only',()=>({}));
vi.mock('next/headers',()=>({cookies:async()=>({getAll:()=>[],set:()=>{}})}));
vi.mock('@supabase/ssr',()=>({createServerClient:()=>({auth:{getClaims:mocks.claims},rpc:mocks.rpc})}));
vi.stubEnv('APP_ENV','production');vi.stubEnv('DATA_PROVIDER','supabase');
vi.stubEnv('NEXT_PUBLIC_SUPABASE_URL','https://qa-project.supabase.co');
vi.stubEnv('NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY','qa_publishable');
const {read}=await import('../lib/server');
beforeEach(()=>{vi.clearAllMocks();});
afterAll(()=>vi.unstubAllEnvs());
it('reports a missing session before calling the business RPC',async()=>{
 mocks.claims.mockResolvedValue({data:null,error:null});
 await expect(read('app_status')).rejects.toMatchObject({code:'AUTH_REQUIRED'});expect(mocks.rpc).not.toHaveBeenCalled();
});
it('reports expired or invalid claims as an authentication error',async()=>{
 mocks.claims.mockResolvedValue({data:null,error:{message:'expired JWT'}});
 await expect(read('stock')).rejects.toMatchObject({code:'AUTH_REQUIRED'});expect(mocks.rpc).not.toHaveBeenCalled();
});
it('allows a verified identity to read through the member-checked RPC',async()=>{
 mocks.claims.mockResolvedValue({data:{claims:{sub:'10000000-0000-4000-8000-000000000001',email:'qa@example.test'}},error:null});
 mocks.rpc.mockResolvedValue({data:{revision:5,today:'2026-11-27'},error:null});
 expect(await read('app_status')).toEqual({revision:5,today:'2026-11-27'});
 expect(mocks.rpc).toHaveBeenCalledWith('rpc_read',{kind:'app_status',p:{}});
});
it('still rejects a signed-in identity whose membership was revoked',async()=>{
 mocks.claims.mockResolvedValue({data:{claims:{sub:'10000000-0000-4000-8000-000000000001'}},error:null});
 mocks.rpc.mockResolvedValue({data:null,error:{code:'P0001',message:'NOT_MEMBER'}});
 await expect(read('stock')).rejects.toMatchObject({code:'NOT_MEMBER'});
});
