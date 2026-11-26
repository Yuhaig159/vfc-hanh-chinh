import Link from 'next/link';
import {ArrowLeft} from 'lucide-react';
export function BackLink({href,label}:{href:string;label:string}){return <Link className="button secondary back-link" href={href}><ArrowLeft size={17} aria-hidden="true"/>{label}</Link>;}
