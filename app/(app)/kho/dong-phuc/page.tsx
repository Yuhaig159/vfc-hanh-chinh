import {read} from '@/lib/server';
import {redirect} from 'next/navigation';
import {StockTabs} from '@/components/stock-tabs';
import {AnnualWorkspace} from '@/components/allocations/annual-workspace';
import type {Directory,Row} from '@/lib/types';
export default async function Allocations({searchParams}:{searchParams:Promise<Row>}){
 const params=await searchParams;
 if(params.person)redirect('/kho/dong-phuc/cap-le?'+new URLSearchParams(params));
 const [initial,config,directory,stock]=await Promise.all([read('allocation_cycle',{id:params.id}),read('allocation_config'),read<Directory>('directory',{scope:'stock'}),read<Row[]>('stock')]);
 const catalog:Directory={...directory,employees:[],departments:[],contacts:[],groups:[],conversions:[]};
 return <AnnualWorkspace initial={initial} config={config} directory={catalog} stock={stock.map(item=>({id:item.id,on_hand:item.on_hand}))}><StockTabs active="dong-phuc"/></AnnualWorkspace>;
}
