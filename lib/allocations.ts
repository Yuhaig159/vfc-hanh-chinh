export const sectors:Record<string,string>={NOD:'Ngành NOD',PCO:'Ngành PCO',KT:'Ngành Khử trùng',SUPPORT:'Khối hỗ trợ',OTHER:'Khác'};
export const workRoles:Record<string,string>={management:'Cán bộ quản lý',sales_marketing:'Sales và Marketing',office:'Nhân viên văn phòng',lab:'Nhân viên phòng lab',car_driver:'Lái xe con',logistics:'Giao nhận TT-LOG',technical_specialist:'Chuyên viên kỹ thuật ngành',technical_head:'Trưởng/phó bộ phận kỹ thuật ngành',station_lead:'Kỹ thuật hiện trường – trưởng trạm',team_lead:'Kỹ thuật hiện trường – trưởng nhóm',field_technician:'Cán bộ kỹ thuật hiện trường',field_worker:'Nhân viên kỹ thuật hiện trường / công nhân dịch vụ',production_worker:'Công nhân sản xuất',production_support:'Sản xuất – cơ điện / KCS',warehouse:'Thủ kho',building_technical:'Tổ kỹ thuật tòa nhà VFC',service_driver:'Lái xe Khử trùng / PCO',forklift_driver:'Lái xe nâng',security:'Bảo vệ',cleaning:'Tạp vụ',agrochemical_store:'Cung ứng thuốc BVTV'};
export const blueClasses:Record<string,string>={group1:'Nhóm 1: quản lý, Sales/MKT, văn phòng, lab, lái xe con, TT-LOG',pco_specialist:'Nhóm 2: chuyên viên / trưởng phó kỹ thuật PCO',kt_station:'Nhóm 2: kỹ thuật Khử trùng – trưởng trạm',kt_team:'Nhóm 2: kỹ thuật Khử trùng – trưởng nhóm',group3:'Nhóm 3: công nhân, cơ điện/KCS, thủ kho, kỹ thuật tòa nhà, lái xe KT/PCO, bảo vệ, tạp vụ'};
export const allocationKinds:Record<string,string>={periodic:'Cấp định kỳ',supplemental:'Cấp thêm',event:'Cấp cho sự kiện',as_needed:'Cấp theo nhu cầu'};
export const allocationStates:Record<string,string>={draft:'Đang chuẩn bị',ready:'Đang cấp',closed:'Đã đóng',cancelled:'Đã hủy',ready_line:'Có thể cấp',needs_profile:'Thiếu thông tin công việc',needs_history:'Chưa đủ lịch sử cấp',needs_review:'Cần xem lại cách tính',needs_size:'Thiếu cỡ',needs_recipe:'Chưa chọn mặt hàng xuất',not_applicable:'Không thuộc đối tượng',exhausted:'Đã nhận đủ trong kỳ',as_needed:'Nhập lượng thực tế',inactive:'Không làm việc tại ngày chốt'};
export const allocationCategories=[['blue_shirt','Áo xanh thương hiệu VFC','áo',true],['leather_shoes','Giày tây','đôi',true],['safety_shoes','Giày bảo hộ lao động','đôi',true],['ppe_set','Quần áo bảo hộ lao động','bộ',true],['pco_set','Đồng phục PCO: áo thun, quần tây','bộ',true],['raincoat','Áo mưa','áo',false],['pco_cap','Nón vải PCO','nón',false],['helmet','Nón bảo hiểm','cái',false],['backpack','Ba lô Sakos','cái',false],['gloves','Găng tay','theo mặt hàng',true],['mask','Khẩu trang','theo mặt hàng',false],['security_set','Đồng phục bảo vệ','bộ',true],['security_shoes','Giày bảo vệ','đôi',true],['cleaning_shirt','Áo thun tạp vụ','áo',true]] as const;

export function defaultBlueClass(sector:string,role:string){
 if(['management','sales_marketing','office','lab','car_driver','logistics'].includes(role))return 'group1';
 if(sector==='PCO'&&['technical_specialist','technical_head'].includes(role))return 'pco_specialist';
 if(sector==='KT'&&role==='station_lead')return 'kt_station';
 if(sector==='KT'&&role==='team_lead')return 'kt_team';
 if(['field_worker','production_worker','production_support','warehouse','building_technical','service_driver','forklift_driver','security','cleaning'].includes(role))return 'group3';
 return '';
}
export const canChooseAllocation=(status:string)=>['ready_line','as_needed','needs_size','needs_recipe'].includes(status);

export const allocationCategoryRank=(id:string)=>allocationCategories.findIndex(([candidate])=>candidate===id);
