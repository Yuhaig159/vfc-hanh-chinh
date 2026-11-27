'use client';
import {createContext,useContext,useId,useLayoutEffect,useRef,useState} from 'react';
import type {ReactNode} from 'react';
import {createPortal} from 'react-dom';

export const DialogActionsContext=createContext<{target:HTMLElement|null}|undefined>(undefined);

/** Keep actions outside the scrolling area while retaining native form submission. */
export function ActionBar({children,className='',label='Thao tác'}:{children:ReactNode;className?:string;label?:string}){
 const dialog=useContext(DialogActionsContext),[workspace,setWorkspace]=useState<HTMLElement|null>(null);
 const marker=useRef<HTMLSpanElement>(null),bar=useRef<HTMLDivElement>(null),formId=useId();
 useLayoutEffect(()=>{if(!dialog)setWorkspace(document.getElementById('workspace-actions'));},[dialog]);
 useLayoutEffect(()=>{
  const form=marker.current?.closest('form');if(!form||!bar.current)return;
  if(!form.id)form.id='vfc-form-'+formId;
  // A portal changes DOM ancestry, so explicitly preserve each submit control's owner.
  for(const control of bar.current.querySelectorAll<HTMLElement>('button,input,select,textarea')){
   if(!control.hasAttribute('form'))control.setAttribute('form',form.id);
  }
 });
 const target=dialog?dialog.target:workspace;
 const content=<div ref={bar} className={'action-bar '+className} role="group" aria-label={label}>{children}</div>;
 return <><span ref={marker} hidden data-action-anchor/>{target?createPortal(content,target):content}</>;
}
