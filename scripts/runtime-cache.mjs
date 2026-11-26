export function createReadCache({ttl=15000,maxEntries=48,maxBytes=8*1024*1024,now=Date.now}={}){
 const entries=new Map(),pending=new Map();let bytes=0,generation=0,hits=0,misses=0;
 function remove(key){const e=entries.get(key);if(e){bytes-=e.bytes;entries.delete(key);}}
 return {
  async read(key,loader){const found=entries.get(key);if(found&&found.expires>now()){hits++;entries.delete(key);entries.set(key,found);return structuredClone(found.value);}remove(key);if(pending.has(key)){hits++;return structuredClone(await pending.get(key));}misses++;const started=generation;const task=Promise.resolve().then(loader);pending.set(key,task);try{const value=await task;const size=Buffer.byteLength(JSON.stringify(value)??'null');if(started===generation&&size<=maxBytes){while(entries.size>=maxEntries||bytes+size>maxBytes)remove(entries.keys().next().value);entries.set(key,{value:structuredClone(value),bytes:size,expires:now()+ttl});bytes+=size;}return value;}finally{if(pending.get(key)===task)pending.delete(key);}},
  invalidate(){generation++;entries.clear();pending.clear();bytes=0;},
  stats(){return {entries:entries.size,bytes,hits,misses,generation};}
 };
}
export function stableKey(value){if(Array.isArray(value))return '['+value.map(stableKey).join(',')+']';if(value&&typeof value==='object')return '{'+Object.keys(value).sort().map(k=>JSON.stringify(k)+':'+stableKey(value[k])).join(',')+'}';return JSON.stringify(value);}
export function createGate(){let tail=Promise.resolve();return {run(fn){const next=tail.then(fn,fn);tail=next.catch(()=>{});return next;}};}
