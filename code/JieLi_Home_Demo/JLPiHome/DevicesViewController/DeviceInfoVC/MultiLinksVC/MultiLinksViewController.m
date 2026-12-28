//
//  MultiLinksViewController.m
//  NewJieliZhiNeng
//
//  Created by EzioChan on 2023/9/5.
//  Copyright © 2023 杰理科技. All rights reserved.
//

#import "MultiLinksViewController.h"
#import "MultiLinksTbCell.h"



@interface MultiLinksViewController ()<UITableViewDelegate,UITableViewDataSource>{
    UIView *statusView;
    UISwitch *switchView;
    UILabel *funcLab;
    UILabel *tipsLab;
    UILabel *connectLab;
    UITableView *subTable;
    NSMutableArray *itemList;
}

@end

@implementation MultiLinksViewController

- (void)viewDidLoad {
    itemList = [NSMutableArray new];
    [super viewDidLoad];
    self.naviView.titleLab.text = kJL_TXT("dual_device_connection");
}

-(void)viewWillAppear:(BOOL)animated{
    [super viewWillAppear:animated];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(handleListChange:) name:kJL_MULIT_NAME_LIST object:nil];
    [self logDualLinksInfo:@"页面显示" list:itemList];
}

-(void)viewWillDisappear:(BOOL)animated{
    [super viewWillDisappear:animated];
    [[NSNotificationCenter defaultCenter] removeObserver:self name:kJL_MULIT_NAME_LIST object:nil];
}

-(void)initUI{
    statusView = [UIView new];
    [self.view addSubview:statusView];
    statusView.backgroundColor = [UIColor whiteColor];

    funcLab = [UILabel new];
    funcLab.textColor = [UIColor colorFromRGBAArray:@[@(0.0),@(0.0),@(0.0),@(0.9)]];
    funcLab.text = kJL_TXT("dual_device_connection");
    funcLab.font = FontMedium(15);
    [statusView addSubview:funcLab];
    
    switchView = [UISwitch new];
    [statusView addSubview:switchView];
    switchView.tintColor = [UIColor whiteColor];
    switchView.onTintColor = [UIColor colorFromHexString:@"#7657EC"];
    switchView.on = [[JL_RunSDK sharedMe] mBleEntityM].mCmdManager.mTwsManager.dragWithMore;
    
    tipsLab = [UILabel new];
    [self.view addSubview:tipsLab];
    tipsLab.textColor = [UIColor colorFromRGBAArray:@[@(0),@(0),@(0),@(0.6)]];
    tipsLab.font = FontMedium(12);
    tipsLab.numberOfLines = 0;
    tipsLab.text = kJL_TXT("dual_device_connect_tips");
    
    connectLab = [UILabel new];
    [self.view addSubview:connectLab];
    connectLab.font = [UIFont fontWithName:@"PingFangSC-Medium" size: 14];
    connectLab.textColor = [UIColor colorFromRGBAArray:@[@(0.0),@(0.0),@(0.0),@(0.9)]];
    connectLab.text = kJL_TXT("dual_devices_connected_device");
    
    subTable = [UITableView new];
    subTable.rowHeight = 56;
    subTable.delegate = self;
    subTable.dataSource = self;
    [subTable registerClass:[MultiLinksTbCell class] forCellReuseIdentifier:@"MultiLinksTbCell"];
    subTable.tableFooterView = [UIView new];
    subTable.backgroundColor = [UIColor clearColor];
    [self.view addSubview:subTable];
    
    
    [statusView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.equalTo(self.view);
        make.top.equalTo(self.naviView.mas_bottom).offset(8);
        make.height.equalTo(@(56));
    }];
    
    [funcLab mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.equalTo(statusView.mas_left).offset(16);
        make.centerY.equalTo(statusView);
    }];
    
    [switchView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.right.equalTo(statusView.mas_right).offset(-16);
        make.width.equalTo(@(51));
        make.height.equalTo(@(31));
        make.centerY.equalTo(statusView);
    }];
    
    [tipsLab mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.equalTo(self.view).inset(16);
        make.top.equalTo(statusView.mas_bottom).offset(8);
    }];
    
    [connectLab mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.equalTo(self.view).inset(16);
        make.height.equalTo(@(20));
        make.top.equalTo(tipsLab.mas_bottom).offset(28);
    }];
    
    
    [subTable mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.equalTo(self.view);
        make.top.equalTo(connectLab.mas_bottom).offset(8);
        make.bottom.equalTo(self.view);
    }];
     
    [switchView addTarget:self action:@selector(changeSwitch:) forControlEvents:UIControlEventValueChanged];
}


-(void)changeSwitch:(UISwitch *)sw{
    JL_TwsManager *tws = [[JL_RunSDK sharedMe] mBleEntityM].mCmdManager.mTwsManager;
    NSData *addr = [[NSUserDefaults standardUserDefaults] valueForKey:PhoneEdrAddr];
    NSString *phoneName = [[NSUserDefaults standardUserDefaults] valueForKey:PhoneName];

    kJLLog(JLLOG_DEBUG, @"---> [一拖二] 用户切换开关: %@ -> %@, 当前设备开关: %@, 本机EDR: %@",
           sw.isOn ? @"OFF" : @"ON", sw.isOn ? @"ON" : @"OFF",
           tws.dragWithMore ? @"ON" : @"OFF",
           addr ? [addr beHexStr] : @"(nil)");

    if (sw.isOn == tws.dragWithMore || addr == nil || phoneName == nil){
        kJLLog(JLLOG_DEBUG, @"---> [一拖二] 开关无变化或本机地址/名称为空，忽略本次操作.");
        return;
    }
    
    if (sw.isOn){
        kJLLog(JLLOG_DEBUG, @"---> [一拖二] 【下发】开启一拖二 -> 设备: dragWithMore=ON, 告知设备本机地址: %@, 本机名称: %@",
               [addr beHexStr], phoneName);
        [tws setDragWithMore:sw.isOn phoneBleAddr:addr result:^(JL_CMDStatus status, uint8_t sn, NSData * _Nullable data) {
            kJLLog(JLLOG_DEBUG, @"---> [一拖二] 【回调】开启一拖二 status: %d, sn: %d, data: %@", status, sn, data);
            [self dragWithMoreStatus:status];
        }];
        return;
    }


    NSString *localStr = [NSString stringWithFormat:@"%@%@%@",kJL_TXT("dual_trun_off_tips"),phoneName,kJL_TXT("some_one_disconnected")];

    UIAlertController *alert = [UIAlertController alertControllerWithTitle:kJL_TXT("are_you_sure_trun_off_dual") message:localStr preferredStyle:UIAlertControllerStyleAlert];
    UIAlertAction *cancel = [UIAlertAction actionWithTitle:kJL_TXT("jl_cancel") style:UIAlertActionStyleCancel handler:^(UIAlertAction * _Nonnull action) {
        kJLLog(JLLOG_DEBUG, @"---> [一拖二] 用户取消关闭一拖二, 开关回滚为: %@", tws.dragWithMore ? @"ON" : @"OFF");
        [sw setOn:tws.dragWithMore];
    }];

    UIAlertAction *confirm = [UIAlertAction actionWithTitle:kJL_TXT("confirm") style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        kJLLog(JLLOG_DEBUG, @"---> [一拖二] 【下发】关闭一拖二 -> 设备: dragWithMore=OFF, 告知设备本机地址: %@, 本机名称: %@",
               [addr beHexStr], phoneName);
        [tws setDragWithMore:sw.isOn phoneBleAddr:addr result:^(JL_CMDStatus status, uint8_t sn, NSData * _Nullable data) {
            kJLLog(JLLOG_DEBUG, @"---> [一拖二] 【回调】关闭一拖二 status: %d, sn: %d, data: %@", status, sn, data);
            [self dragWithMoreStatus:status];
        }];
    }];

    [alert addAction:cancel];
    [alert addAction:confirm];
    [self presentViewController:alert animated:true completion:nil];
}


-(void)dragWithMoreStatus:(JL_CMDStatus)status{
    JL_TwsManager *tws = [[JL_RunSDK sharedMe] mBleEntityM].mCmdManager.mTwsManager;
    NSData *addr = [[NSUserDefaults standardUserDefaults] valueForKey:PhoneEdrAddr];
    kJLLog(JLLOG_DEBUG, @"---> [一拖二] 【结果】设置开关 status: %d, 设备当前开关: %@, 设备侧记录本机地址: %@",
           status, tws.dragWithMore ? @"ON" : @"OFF", addr ? [addr beHexStr] : @"(nil)");
    if(status == JL_CMDStatusSuccess){
        [self logDualLinksInfo:@"设置开关成功" list:itemList];
    }else{
        switchView.on = tws.dragWithMore;
        [DFUITools showText:kJL_TXT("setting_failed_need_devices_all_online") onView:self.view delay:2];
        [self logDualLinksInfo:@"设置开关失败" list:itemList];
    }
}


//MARK: - 一拖二连接信息打印（用于确认已连接设备中的主机）
/// 主机判定：isBind == 1 表示该手机已被耳机绑定，即一拖二场景下的主机；
/// 另一台未绑定的手机为从机。本机则通过 NSUserDefaults 中保存的 EDR 地址比对得出。
-(void)logDualLinksInfo:(NSString *)scene list:(NSArray<JLTWSAddrNameInfo *> *)list{
    JL_TwsManager *tws = [[JL_RunSDK sharedMe] mBleEntityM].mCmdManager.mTwsManager;
    NSData *localAddr = [[NSUserDefaults standardUserDefaults] valueForKey:PhoneEdrAddr];
    NSString *localName = [[NSUserDefaults standardUserDefaults] valueForKey:PhoneName];

    NSMutableString *log = [NSMutableString new];
    [log appendFormat:@"\n========== [一拖二] %@ ==========", scene];
    [log appendFormat:@"\n设备UUID: %@", [[JL_RunSDK sharedMe] mBleEntityM].mUUID];
    [log appendFormat:@"\n一拖二开关(dragWithMore): %@", tws.dragWithMore ? @"ON" : @"OFF"];
    [log appendFormat:@"\n本机记录 EDR: %@, Name: %@", localAddr ? [localAddr beHexStr] : @"(nil)", localName ?: @"(nil)"];
    [log appendFormat:@"\n设备上报已连接手机数量: %lu", (unsigned long)list.count];

    for (NSInteger i = 0; i < list.count; i++) {
        JLTWSAddrNameInfo *info = list[i];
        BOOL isLocal = (localAddr != nil && [info.phoneEdrAddr isEqualToData:localAddr]);
        [log appendFormat:@"\n  [%ld] Name: %@, EDR: %@, isBind: %d => %@, 本机: %@",
         (long)i,
         info.phoneName ?: @"(nil)",
         info.phoneEdrAddr ? [info.phoneEdrAddr beHexStr] : @"(nil)",
         info.isBind,
         info.isBind ? @"主机(已绑定)" : @"从机(未绑定)",
         isLocal ? @"是" : @"否"];
    }
    [log appendString:@"\n=========================================="];
    kJLLog(JLLOG_DEBUG, @"%@", log);
}


//MARK: - 下发绑定信息（告知设备手机地址/名称）
/// scene 用于区分调用分支：单台 / 保持主机 / 切换主机
-(void)sendBindDeviceInfo:(NSData *)addr name:(NSString *)name scene:(NSString *)scene{
    JL_TwsManager *tws = [[JL_RunSDK sharedMe] mBleEntityM].mCmdManager.mTwsManager;
    kJLLog(JLLOG_DEBUG, @"---> [一拖二] 【下发】绑定手机信息(%@) -> 设备: addr: %@, name: %@",
           scene, addr ? [addr beHexStr] : @"(nil)", name ?: @"(nil)");
    [tws cmdBindDeviceInfo:addr phone:name result:^(JL_CMDStatus status, NSArray<JLTWSAddrNameInfo *> * _Nullable phoneInfos) {
        kJLLog(JLLOG_DEBUG, @"---> [一拖二] 【回调】绑定手机信息(%@) status: %d, count: %lu",
               scene, status, (unsigned long)phoneInfos.count);
        [self logDualLinksInfo:[NSString stringWithFormat:@"绑定回调(%@)", scene] list:phoneInfos];
        [self->subTable reloadData];
    }];
}


-(void)initData{
    JL_TwsManager *tws = [[JL_RunSDK sharedMe] mBleEntityM].mCmdManager.mTwsManager;
    NSData *curAddr = [[NSUserDefaults standardUserDefaults] valueForKey:PhoneEdrAddr];
    NSString *curName = [[NSUserDefaults standardUserDefaults] valueForKey:PhoneName];

    kJLLog(JLLOG_DEBUG, @"---> [一拖二] 【下发】查询设备已连接手机列表 -> 设备UUID: %@, 支持一拖二: %@, 当前开关: %@, 本机记录 addr: %@, name: %@",
           [[JL_RunSDK sharedMe] mBleEntityM].mUUID,
           tws.supports.isSupportDragWithMore ? @"YES" : @"NO",
           tws.dragWithMore ? @"ON" : @"OFF",
           curAddr ? [curAddr beHexStr] : @"(nil)",
           curName ?: @"(nil)");
    [itemList removeAllObjects];
    [tws cmdGetDeviceInfoListResult:^(JL_CMDStatus status, NSArray<JLTWSAddrNameInfo *> * _Nullable phoneInfos) {
        kJLLog(JLLOG_DEBUG, @"---> [一拖二] 【回调】查询手机列表 status: %d, count: %lu", status, (unsigned long)phoneInfos.count);
        if (status == JL_CMDStatusSuccess){

            [self->itemList setArray:phoneInfos];
            for (JLTWSAddrNameInfo *info in phoneInfos){
                [info logProperties];
            }
            [self logDualLinksInfo:@"获取手机列表成功" list:phoneInfos];

            NSData *addr = [[NSUserDefaults standardUserDefaults] valueForKey:PhoneEdrAddr];

            if (phoneInfos.count == 1){
                JLTWSAddrNameInfo *info = phoneInfos.firstObject;
                [[NSUserDefaults standardUserDefaults] setValue:info.phoneEdrAddr forKey:PhoneEdrAddr];
                [[NSUserDefaults standardUserDefaults] setValue:info.phoneName forKey:PhoneName];
                [[NSUserDefaults standardUserDefaults] synchronize];
                kJLLog(JLLOG_DEBUG, @"---> [一拖二] 仅一台手机，直接绑定为: %@ (%@)", info.phoneName, [info.phoneEdrAddr beHexStr]);
                //绑定
                [self sendBindDeviceInfo:info.phoneEdrAddr name:info.phoneName scene:@"单台"];
            }
            if (phoneInfos.count == 2){
                for (JLTWSAddrNameInfo *info in phoneInfos) {
                    kJLLog(JLLOG_DEBUG, @"---> [一拖二] 遍历手机: %@ (%@) isBind: %d => %@",
                           info.phoneName, [info.phoneEdrAddr beHexStr], info.isBind,
                           info.isBind ? @"主机(已绑定)" : @"从机(未绑定)");
                    if (info.isBind){
                        kJLLog(JLLOG_DEBUG, @"---> [一拖二] 本机记录 addr: %@, 该主机 addr: %@, 是否一致: %@",
                               addr ? [addr beHexStr] : @"(nil)", [info.phoneEdrAddr beHexStr],
                               [info.phoneEdrAddr isEqualToData:addr] ? @"是" : @"否");
                        if ([info.phoneEdrAddr isEqualToData:addr]){
                            [[NSUserDefaults standardUserDefaults] setValue:info.phoneName forKey:PhoneName];
                            [[NSUserDefaults standardUserDefaults] synchronize];
                            kJLLog(JLLOG_DEBUG, @"---> [一拖二] 已绑定手机与本机地址一致，保持绑定: %@", info.phoneName);
                            //绑定
                            [self sendBindDeviceInfo:info.phoneEdrAddr name:info.phoneName scene:@"保持主机"];
                        }
                    }else{
                        kJLLog(JLLOG_DEBUG, @"---> [一拖二] 该从机 addr: %@, 本机记录 addr: %@, 是否一致: %@, 本机记录是否为空: %@",
                               [info.phoneEdrAddr beHexStr],
                               addr ? [addr beHexStr] : @"(nil)",
                               [info.phoneEdrAddr isEqualToData:addr] ? @"是" : @"否",
                               addr == nil ? @"是" : @"否");
                        if ([info.phoneEdrAddr isEqualToData:addr] || addr == nil){
                            [[NSUserDefaults standardUserDefaults] setValue:info.phoneEdrAddr forKey:PhoneEdrAddr];
                            [[NSUserDefaults standardUserDefaults] setValue:info.phoneName forKey:PhoneName];
                            [[NSUserDefaults standardUserDefaults] synchronize];
                            kJLLog(JLLOG_DEBUG, @"---> [一拖二] 未绑定手机作为本机绑定，成为主机: %@ (%@)", info.phoneName, [info.phoneEdrAddr beHexStr]);
                            //绑定
                            [self sendBindDeviceInfo:info.phoneEdrAddr name:info.phoneName scene:@"切换主机"];
                        }
                    }
                }
            }
            if (phoneInfos.count == 0){
                kJLLog(JLLOG_DEBUG, @"---> [一拖二] 设备上报手机列表为空，不执行绑定.");
            }
        }else{
            kJLLog(JLLOG_DEBUG, @"---> [一拖二] 查询手机列表失败 status: %d", status);
        }
        [self->subTable reloadData];
    }];


}



-(void)handleListChange:(NSNotification *)note{
    NSDictionary *dict = note.object;
    NSString *uuid = dict[kJL_MANAGER_KEY_UUID];
    JL_EntityM *entity = [[JL_RunSDK sharedMe] mBleEntityM];
    NSArray *array = dict[kJL_MANAGER_KEY_OBJECT];
    kJLLog(JLLOG_DEBUG, @"---> [一拖二] 收到设备推送列表通知, uuid: %@, 当前设备uuid: %@, count: %lu",
           uuid, entity.mUUID, (unsigned long)array.count);
    if ([entity.mUUID isEqualToString:uuid]){
        [itemList setArray:array];
        [self logDualLinksInfo:@"设备主动推送列表" list:array];
        [subTable reloadData];
    }else{
        kJLLog(JLLOG_DEBUG, @"---> [一拖二] 推送列表非当前设备，忽略.");
    }
}



- (nonnull UITableViewCell *)tableView:(nonnull UITableView *)tableView cellForRowAtIndexPath:(nonnull NSIndexPath *)indexPath {
    MultiLinksTbCell *cell = [tableView dequeueReusableCellWithIdentifier:@"MultiLinksTbCell" forIndexPath:indexPath];
    if (cell == nil){
        cell = [[MultiLinksTbCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"MultiLinksTbCell"];
    }
    JLTWSAddrNameInfo *item = itemList[indexPath.row];
    cell.mainLab.text = item.phoneName;

    NSData *addr = [[NSUserDefaults standardUserDefaults] valueForKey:PhoneEdrAddr];

    if([addr isEqualToData:item.phoneEdrAddr]){
        cell.isLocalLab.hidden = false;
        kJLLog(JLLOG_DEBUG, @"---> [一拖二] 列表[%ld] 显示本机标签: %@ (%@), isBind: %d",
               (long)indexPath.row, item.phoneName, [item.phoneEdrAddr beHexStr], item.isBind);
    }else{
        cell.isLocalLab.hidden = true;
        kJLLog(JLLOG_DEBUG, @"---> [一拖二] 列表[%ld] 非本机: %@ (%@), isBind: %d",
               (long)indexPath.row, item.phoneName, [item.phoneEdrAddr beHexStr], item.isBind);
    }
    
    if (indexPath.row == itemList.count-1){
        cell.separatorInset = UIEdgeInsetsMake(0, self.view.bounds.size.width, 0, 0);
    }else{
        cell.separatorInset = UIEdgeInsetsMake(0, 52, 0, 0);
    }
    
    return cell;
}

- (NSInteger)tableView:(nonnull UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return itemList.count;
}


@end
