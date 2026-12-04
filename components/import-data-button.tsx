'use client';
import {useState,useEffect,useRef} from 'react';
import {useRouter} from 'next/navigation';
import {Upload} from 'lucide-react';
import {Modal} from './ui';
import {ImportWizard} from './import-wizard';
import {importSpecs} from '@/lib/import-spec';
export function ImportDataButton({kind,kinds=[kind],label='Nhập Excel',className='button secondary'}:{kind:string;kinds?:string[];label?:string;className?:string}){
 const [open,setOpen]=useState(false),router=useRouter(),changed=useRef(false);
 useEffect(()=>{if(!open)return;const dirty=()=>{changed.current=true;};window.addEventListener('vfc-data-change',dirty);return()=>window.removeEventListener('vfc-data-change',dirty);},[open]);
 if(!importSpecs[kind])return null;
 return <><button type="button" className={className} onClick={()=>{changed.current=false;setOpen(true);}}><Upload size={16}/>{label}</button><Modal wide open={open} onClose={()=>{setOpen(false);if(changed.current){router.refresh();window.dispatchEvent(new Event('vfc-module-settings-saved'));}}} title={label} className="module-settings-window"><ImportWizard initialKind={kind} allowedKinds={kinds}/></Modal></>;
}
