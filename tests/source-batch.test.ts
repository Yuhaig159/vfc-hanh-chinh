import {describe,it,expect} from 'vitest';
import {sourceBatchHash} from '../scripts/stage-warehouse-sources.mjs';
describe('Source batch identity',()=>{
 it('does not create a new identity merely because preparation time changed',()=>{const data={cutoff:'2026-10-31',sources:[{sha256:'abc'}],rows:[{qty:2}],prepared_at:'first'};expect(sourceBatchHash(data)).toBe(sourceBatchHash({...data,prepared_at:'second'}));});
 it('changes identity when actual evidence changes',()=>{expect(sourceBatchHash({rows:[{qty:2}]})).not.toBe(sourceBatchHash({rows:[{qty:3}]}));});
});
