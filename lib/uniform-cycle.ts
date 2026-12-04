export const uniformComponents:[string,string,string,string,boolean][]=[
 ['blue_shirt','item','Áo xanh','blue_shirt',true],['leather_shoes','item','Giày tây','leather_shoes',true],['safety_shoes','item','Giày BHLĐ','safety_shoes',true],
 ['ppe_set','shirt','Áo BHLĐ','ppe_shirt',true],['ppe_set','pants','Quần BHLĐ','ppe_pants',true],
 ['pco_set','shirt','Áo PCO','pco_shirt',true],['pco_set','pants','Quần PCO','pco_pants',true],
 ['raincoat','item','Áo mưa','',false],['pco_cap','item','Nón vải PCO','',false],['helmet','item','Nón bảo hiểm','',false],['backpack','item','Ba lô','',false],
 ['gloves','item','Găng tay','gloves',true],['mask','item','Khẩu trang','',false],
 ['security_set','shirt','Áo bảo vệ','security_shirt',true],['security_set','pants','Quần bảo vệ','security_pants',true],
 ['security_shoes','item','Giày bảo vệ','security_shoes',true],['cleaning_shirt','item','Áo tạp vụ','cleaning_shirt',true],
];
export const cycleStages=[['roster','Danh sách và định mức'],['orders','Đặt hàng'],['receipts','Nhập hàng'],['issue','Cấp phát'],['followup','Theo dõi']] as const;
