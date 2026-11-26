import {createCipheriv,createDecipheriv,createHash,randomBytes} from 'node:crypto';
import {gzip,gunzip} from 'node:zlib';
import {promisify} from 'node:util';
const zip=promisify(gzip),unzip=promisify(gunzip);const magic=Buffer.from('VFCBKP01');
export async function sealBackup(value,key){if(key.length!==32)throw new Error('Invalid recovery key');const iv=randomBytes(12),cipher=createCipheriv('aes-256-gcm',key,iv);const bytes=await zip(Buffer.from(JSON.stringify(value)),{level:6});const encrypted=Buffer.concat([cipher.update(bytes),cipher.final()]);return Buffer.concat([magic,iv,cipher.getAuthTag(),encrypted]);}
export async function openBackup(bytes,key){if(key.length!==32||bytes.length<36||!bytes.subarray(0,8).equals(magic))throw new Error('Invalid backup or recovery key');const cipher=createDecipheriv('aes-256-gcm',key,bytes.subarray(8,20));cipher.setAuthTag(bytes.subarray(20,36));const payload=Buffer.concat([cipher.update(bytes.subarray(36)),cipher.final()]);return JSON.parse((await unzip(payload,{maxOutputLength:384*1024*1024})).toString('utf8'));}
export const checksum=bytes=>createHash('sha256').update(bytes).digest('hex');
