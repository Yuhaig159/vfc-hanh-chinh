'use client';
import {useState} from 'react';
import {PeoplePicker} from './people-picker';
import type {Row} from '@/lib/types';
export function PeopleFilter({initialValue='',initial=[]}:{initialValue?:string;initial?:Row[]}){
 const [value,setValue]=useState(initialValue);
 return <div className="filter-field"><label>Người nhận</label><input type="hidden" name="person" value={value}/><PeoplePicker value={value} initial={initial} onChange={setValue} ariaLabel="Người nhận trong báo cáo"/>{value&&<button type="button" className="text-button" onClick={()=>setValue('')}>Tất cả người nhận</button>}</div>;
}
