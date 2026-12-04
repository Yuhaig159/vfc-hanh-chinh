export type SettingsModule='water'|'allocation'|'stock';
export const importHomes:Record<string,string>={employees:'/danh-muc/nhan-su',departments:'/danh-muc/phong-ban',contacts:'/danh-muc/nguoi-nhan',items:'/danh-muc/mat-hang',opening:'/kho/ton-kho',shipments:'/thu-gui',allocation_history:'/kho/dong-phuc'};
export function importHome(kind:string){const selected=Object.hasOwn(importHomes,kind)?kind:'employees';return importHomes[selected]+'?setup=import&importKind='+selected;}
