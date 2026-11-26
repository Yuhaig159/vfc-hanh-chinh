const states=new Set(['positive','zero','negative','low']);
export function inventoryReturn(params:Record<string,unknown>={},itemId?:string){
 const q=new URLSearchParams();
 if(params.view==='shirts')q.set('view','shirts');
 if(params.warehouse==='main'||params.warehouse==='secondary')q.set('warehouse',String(params.warehouse));
 if(typeof params.q==='string'&&params.q)q.set('q',params.q.slice(0,240));
 if(typeof params.group==='string'&&params.group)q.set('group',params.group.slice(0,240));
 if(typeof params.state==='string'&&states.has(params.state))q.set('state',params.state);
 return '/kho/ton-kho'+(q.size?'?'+q:'')+(itemId&&/^[a-f0-9-]{36}$/.test(itemId)?'#item-'+itemId:'');
}
export function safeInventoryReturn(value:unknown){
 if(typeof value!=='string'||value.length>2500)return '/kho/ton-kho';
 try{const url=new URL(value,'http://vfc.local');if(url.origin!=='http://vfc.local'||url.pathname!=='/kho/ton-kho')return '/kho/ton-kho';const id=url.hash.replace(/^#item-/,'');return inventoryReturn(Object.fromEntries(url.searchParams),id);}catch{return '/kho/ton-kho';}
}
