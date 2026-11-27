import {readFile,writeFile} from 'node:fs/promises';
import {createRequire} from 'node:module';

// Reuse the supplied VFC mark, without redrawing or changing its proportions.
// The separate slogan is omitted because it is unreadable at browser-tab sizes.
const require=createRequire(import.meta.url);
const sharp=createRequire(require.resolve('next/package.json'))('sharp');
const source=await readFile(new URL('../public/brand/logo-vfc.png',import.meta.url));
const {data,info}=await sharp(source).ensureAlpha().raw().toBuffer({resolveWithObject:true});
let left=info.width,right=0,top=-1,bottom=-1;
for(let y=0;y<info.height;y++){
 let occupied=false;
 for(let x=0;x<info.width;x++)if(data[(y*info.width+x)*4+3]>16){
  occupied=true;left=Math.min(left,x);right=Math.max(right,x);
 }
 if(occupied){if(top<0)top=y;bottom=y;}
 else if(top>=0)break;
}
if(top<0||right<=left)throw Error('The supplied logo has no visible mark.');
const crop={left:Math.max(0,left-2),top:Math.max(0,top-2),width:Math.min(info.width- Math.max(0,left-2),right-left+5),height:Math.min(info.height-Math.max(0,top-2),bottom-top+5)};
async function icon(size){
 const mark=await sharp(source).extract(crop).resize({width:size-2,height:size-2,fit:'inside'}).png().toBuffer();
 return sharp({create:{width:size,height:size,channels:4,background:'#ffffff'}}).composite([{input:mark,gravity:'centre'}]).png().toBuffer();
}
const sizes=[16,32,48,64,128,256],images=await Promise.all(sizes.map(icon));
const header=Buffer.alloc(6+16*sizes.length);header.writeUInt16LE(1,2);header.writeUInt16LE(sizes.length,4);
let offset=header.length;
for(let i=0;i<sizes.length;i++){
 const entry=6+i*16;header[entry]=header[entry+1]=sizes[i]===256?0:sizes[i];
 header.writeUInt16LE(1,entry+4);header.writeUInt16LE(32,entry+6);
 header.writeUInt32LE(images[i].length,entry+8);header.writeUInt32LE(offset,entry+12);offset+=images[i].length;
}
await writeFile(new URL('../app/favicon.ico',import.meta.url),Buffer.concat([header,...images]));
await writeFile(new URL('../app/icon.png',import.meta.url),await icon(192));
console.log('Prepared VFC browser icons: ICO 16–256 px and PNG 192 px.');
