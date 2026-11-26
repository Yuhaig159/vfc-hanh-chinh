import {readFile} from 'node:fs/promises';
import {resolve} from 'node:path';
import {restoreBackup} from './backup-package.mjs';
const args=process.argv.slice(2),get=name=>args[args.indexOf(name)+1];
if(!args.includes('--file')||!args.includes('--key-file')||!args.includes('--target'))throw new Error('Use --file <backup> --key-file <recovery-key> --target <new empty directory>. Never restore over the active database.');
const key=Buffer.from((await readFile(resolve(get('--key-file')),'utf8')).trim(),'base64');const result=await restoreBackup({file:resolve(get('--file')),key,targetRoot:resolve(get('--target'))});console.log(JSON.stringify(result));
