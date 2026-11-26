import {describe,it,expect} from 'vitest';
import {isISODate,parseDateInput,displayDateInput,parseTimeInput,displayTimeInput} from '../lib/date-time';
import {date,dateTime} from '../lib/format';
describe('Vietnamese date input and import',()=>{
 it('parses day before month and preserves the exact business date',()=>{expect(parseDateInput('03/04/2026')).toBe('2026-04-03');expect(displayDateInput('2026-04-03')).toBe('03/04/2026');});
 it('supports legacy ISO input without ambiguity',()=>{expect(parseDateInput('2026-11-26')).toBe('2026-11-26');expect(displayDateInput('2026-11-26')).toBe('26/11/2026');});
 it.each(['31/04/2026','29/02/2026','00/11/2026','26/00/2026','26/13/2026','2026-02-30','11/26/2026','26/11/26','26/11/0000'])('rejects impossible or ambiguous date %s',value=>{expect(parseDateInput(value)).toBe('');});
 it('accepts leap day only in a leap year',()=>{expect(parseDateInput('29/02/2024')).toBe('2024-02-29');expect(isISODate('2024-02-29')).toBe(true);expect(isISODate('2026-02-29')).toBe(false);});
 it('displays padded day/month and full year',()=>{expect(date('2026-01-02')).toBe('02/01/2026');expect(date('2026-12-31')).toBe('31/12/2026');});
});
describe('24-hour time',()=>{
 it.each(['00:00','09:05','12:00','13:30','23:59'])('accepts %s',value=>{expect(parseTimeInput(value)).toBe(value);});
 it.each(['24:00','25:01','23:60','-1:00','9:05','09:5','09:05 AM'])('rejects %s',value=>{expect(parseTimeInput(value)).toBe('');});
 it('adapts PostgreSQL time values to minute precision',()=>{expect(displayTimeInput('09:05:00')).toBe('09:05');expect(displayTimeInput('23:59:59')).toBe('23:59');});
 it('formats midnight in Vietnam as 00:00 with four-digit year',()=>{const result=dateTime('2026-11-25T17:00:00Z');expect(result).toContain('26/11/2026');expect(result).toContain('00:00');expect(result).not.toMatch(/AM|PM|24:00/);});
});
