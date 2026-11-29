'use client';
import {useLayoutEffect,useRef} from 'react';
import type {ReactNode,RefObject} from 'react';

// Keep the list in the dialog's DOM for focus/inert handling. A native popover
// lifts it above scroll containers without moving it outside the modal.
export function PickerMenu({id,anchor,onClose,children,role='listbox',label}:{role?:'listbox'|'dialog';label?:string;id:string;anchor:RefObject<HTMLDivElement|null>;onClose:()=>void;children:ReactNode}){
 const menu=useRef<HTMLDivElement>(null),close=useRef(onClose),reposition=useRef<()=>void>(()=>{});
 useLayoutEffect(()=>{close.current=onClose;},[onClose]);
 useLayoutEffect(()=>{
  const list=menu.current,field=anchor.current;if(!list||!field)return;
  const dialog=field.closest('dialog'),canPopover=typeof list.showPopover==='function';let frame=0;
  function place(){
   if(!list||!field)return;
   const input=field.getBoundingClientRect(),box=(dialog??field.closest('[data-workspace-scroll]'))?.getBoundingClientRect(),gap=5,pad=8;
   const bounds={left:Math.max(pad,(box?.left??0)+pad),right:Math.min(innerWidth-pad,(box?.right??innerWidth)-pad),top:Math.max(pad,(box?.top??0)+pad),bottom:Math.min(innerHeight-pad,(box?.bottom??innerHeight)-pad)};
   if(input.width===0||input.bottom<bounds.top||input.top>bounds.bottom||input.right<bounds.left||input.left>bounds.right){close.current();return;}
   // Hide if scrolling takes the field out of its table, while letting the list
   // itself escape that table's overflow clipping.
   const table=field.closest('.table-wrap');if(table){const clip=table.getBoundingClientRect();if(input.right<=clip.left||input.left>=clip.right||input.bottom<=clip.top||input.top>=clip.bottom){close.current();return;}}
   const width=Math.max(1,Math.min(input.width,bounds.right-bounds.left));
   list.style.width=width+'px';
   const below=Math.max(0,bounds.bottom-input.bottom-gap),above=Math.max(0,input.top-bounds.top-gap),desired=Math.min(300,list.scrollHeight);
   const up=below<desired&&above>below,room=up?above:below;
   list.style.maxHeight=Math.min(300,room)+'px';
   const height=list.getBoundingClientRect().height;
   list.style.left=Math.max(bounds.left,Math.min(input.left,bounds.right-width))+'px';
   list.style.top=(up?input.top-gap-height:input.bottom+gap)+'px';
  }
  function schedule(){if(!frame)frame=requestAnimationFrame(()=>{frame=0;place();});}
  function parentClosed(){close.current();}
  reposition.current=place;
  if(canPopover)list.showPopover();
  place();
  window.addEventListener('resize',schedule);window.addEventListener('scroll',schedule,true);dialog?.addEventListener('close',parentClosed);
  const observer=new ResizeObserver(schedule);observer.observe(field);if(dialog)observer.observe(dialog);
  return()=>{reposition.current=()=>{};cancelAnimationFrame(frame);observer.disconnect();window.removeEventListener('resize',schedule);window.removeEventListener('scroll',schedule,true);dialog?.removeEventListener('close',parentClosed);if(canPopover&&list.matches(':popover-open'))list.hidePopover();};
 },[anchor]);
 useLayoutEffect(()=>{
  const list=menu.current;if(!list)return;
  // Search and keyboard navigation can change both the height and active item.
  reposition.current();
  const active=list.querySelector<HTMLElement>('button.active');
  if(active){const item=active.getBoundingClientRect(),box=list.getBoundingClientRect();if(item.bottom>box.bottom)list.scrollTop+=item.bottom-box.bottom;if(item.top<box.top)list.scrollTop-=box.top-item.top;}
 },[children]);
 return <div ref={menu} id={id} className="picker-options picker-menu" role={role} aria-label={label} popover="manual" style={{position:'fixed',margin:0,inset:'auto',right:'auto',bottom:'auto'}}>{children}</div>;
}
