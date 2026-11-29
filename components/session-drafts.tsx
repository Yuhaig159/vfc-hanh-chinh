'use client';
import {createContext,useContext,useRef,useState} from 'react';
import type {ReactNode,SetStateAction} from 'react';

// Lives only in the authenticated shell. Leaving it (including logout) drops all drafts.
// No business data is written to browser storage.
const DraftsContext=createContext<Map<string,unknown>|null>(null);
export function SessionDrafts({children}:{children:ReactNode}){
 const drafts=useRef(new Map<string,unknown>());
 return <DraftsContext.Provider value={drafts.current}>{children}</DraftsContext.Provider>;
}
export function useSessionDraft<T>(key:string,initial:()=>T,isDirty:(value:T)=>boolean){
 const cache=useContext(DraftsContext),first=useRef<{value:T;restored:boolean}|null>(null);
 if(!first.current)first.current={value:cache?.has(key)?cache.get(key) as T:initial(),restored:cache?.has(key)??false};
 const [value,render]=useState(first.current.value),current=useRef(value);
 function update(next:SetStateAction<T>){
  const result=typeof next==='function'?(next as (value:T)=>T)(current.current):next;
  current.current=result;
  if(isDirty(result))cache?.set(key,result);else cache?.delete(key);
  render(result);
 }
 return {value,update,discard:()=>cache?.delete(key),restored:first.current.restored};
}
