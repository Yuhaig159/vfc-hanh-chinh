import {describe,it,expect} from 'vitest';
import {inventoryReturn,safeInventoryReturn} from '../lib/navigation';
describe('Inventory return navigation',()=>{
 it('preserves filters, size view and selected item',()=>{const path=inventoryReturn({view:'shirts',warehouse:'main',q:'áo nữ',state:'negative'},'10000000-0000-4000-8000-000000000001');expect(safeInventoryReturn(path)).toBe(path);});
 it.each(['https://evil.example/kho/ton-kho','//evil.example/kho/ton-kho','javascript:alert(1)','/api/files/secret','/kho/ton-kho/../secret'])('rejects untrusted return path %s',path=>{expect(safeInventoryReturn(path)).toBe('/kho/ton-kho');});
});
