/** ISO dates remain the database contract; people enter and read Vietnamese dates. */
export function isISODate(value:string):boolean{
 if(!/^\d{4}-\d{2}-\d{2}$/.test(value)||value.startsWith('0000'))return false;
 const date=new Date(value+'T12:00:00Z');
 return !Number.isNaN(date.getTime())&&date.toISOString().slice(0,10)===value;
}
export function parseDateInput(value:string):string{
 const s=value.trim();if(isISODate(s))return s;
 const parts=s.match(/^(\d{2})\/(\d{2})\/(\d{4})$/);
 if(!parts)return '';
 const iso=`${parts[3]}-${parts[2]}-${parts[1]}`;return isISODate(iso)?iso:'';
}
export function displayDateInput(value:string):string{
 const iso=parseDateInput(value);return iso?iso.split('-').reverse().join('/'):value;
}
export function parseTimeInput(value:string):string{
 const s=value.trim();return /^(?:[01]\d|2[0-3]):[0-5]\d$/.test(s)?s:'';
}
export function displayTimeInput(value:string):string{
 // PostgreSQL time values may include seconds. Input precision is minutes.
 return /^\d{2}:\d{2}(?::\d{2}(?:\.\d+)?)?$/.test(value)?value.slice(0,5):value;
}
