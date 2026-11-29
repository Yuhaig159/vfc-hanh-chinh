import {AppError} from './errors';
export function errorStatus(error:unknown){const code=error instanceof AppError?error.code:'INTERNAL';return code==='AUTH_REQUIRED'?401:code==='NOT_MEMBER'?403:code==='NOT_FOUND'?404:code==='RATE_LIMITED'?429:['STALE_VERSION','IDEMPOTENCY_CONFLICT','INSUFFICIENT_STOCK','FILE_IN_PROGRESS'].includes(code)?409:['STORAGE_QUOTA_REACHED','DATABASE_QUOTA_REACHED'].includes(code)?507:['INTERNAL','DATABASE_UNAVAILABLE','FILE_SAVE_FAILED'].includes(code)?503:400;}

export async function readJson(req:Request){try{const value=await req.json();if(value===null||typeof value!=='object'||Array.isArray(value))throw new AppError('VALIDATION');return value;}catch{throw new AppError('VALIDATION');}}
export async function readForm(req:Request){try{return await req.formData();}catch{throw new AppError('VALIDATION');}}
