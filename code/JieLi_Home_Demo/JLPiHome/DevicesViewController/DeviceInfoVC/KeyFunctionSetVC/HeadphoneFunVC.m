//
//  HeadphoneFunVC.m
//  IntelligentBox
//
//  Created by kaka on 2019/7/24.
//  Copyright © 2019 Zhuhia Jieli Technology. All rights reserved.
//
//  Modify by ClaudeCode Agent DeepSeek-V4-Pro Model on 2026/11/23.
//

#import "HeadphoneFunVC.h"
#import "Headphonecell.h"
#import "JL_RunSDK.h"
#import "ANCModeView.h"
#import "DeviceInfoTools.h"



#define kJL_W           [UIScreen mainScreen].bounds.size.width
#define kJL_H           [UIScreen mainScreen].bounds.size.height
@interface HeadphoneFunVC ()<UITableViewDelegate,UITableViewDataSource,ANCModeViewDelegate>{
    int  clickIndex;
    JL_RunSDK   *bleSDK;
    NSString    *bleName;
    NSString    *bleUUID;
    ANCModeView *ancModeView;
    NSMutableArray *ancArr;
    UILabel *ancLabel2;
    UILabel *sph_label;
}

@property (weak, nonatomic) IBOutlet UIButton *titleName;
@property(nonatomic,strong) UITableView *listTable;
@property(nonatomic,strong) NSArray  *tmpArray;
@property(nonatomic,strong) NSArray  *valueArray;
@property(nonatomic,strong) NSArray  *workModeArray;
@property(nonatomic,strong) NSArray  *micModeArray;
@property(nonatomic,strong) NSArray  *lighModeArray;
@property (weak, nonatomic) IBOutlet NSLayoutConstraint *headHeight;


@property(nonatomic,strong) UIView *ancView;
@end

@implementation HeadphoneFunVC

- (void)viewDidLoad {
    [super viewDidLoad];
    
    bleSDK = [JL_RunSDK sharedMe];
    bleName = bleSDK.mBleEntityM.mItem;
    bleUUID = bleSDK.mBleEntityM.mUUID;
    
    [self initUI];
    [self addNote];
    
    [bleSDK.mBleEntityM.mCmdManager.mTwsManager addObserver:self forKeyPath:@"headSetInfoDict" options:NSKeyValueObservingOptionNew context:nil];
}



- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context
{
    if ([keyPath isEqualToString:@"headSetInfoDict"]){
        if ([change objectForKey:@"new"]) {
            JL_TwsManager *mgr = bleSDK.mBleEntityM.mCmdManager.mTwsManager;
            [mgr logProperties];
            kJLLog(JLLOG_DEBUG,@"_funType:%d,_directionType:%d",_funType,_directionType);
            _workMode = mgr.workMode;
            _micMode = mgr.micMode;
            if (mgr.headSetInfoDict[@"KEY_SETTING"]){
                
                [self setHeadsetDict:mgr.headSetInfoDict];
                [self initUI];
                [self updateKeySetting:mgr.headSetInfoDict];
            }
            
            if (mgr.headSetInfoDict[@"KEY_ANC_MODE"]){
                if (clickIndex == 255){
                    ancLabel2.hidden = NO;
                }else{
                    ancLabel2.hidden = YES;
                }
                ancArr = mgr.headSetInfoDict[@"KEY_ANC_MODE"];
                ancModeView.mAncArray = ancArr;
            }
            
            
        }
    }
}

-(void)updateKeySetting:(NSDictionary *)dict{
    NSArray *array = dict[@"KEY_SETTING"];
    BOOL matched = NO;
    for (NSDictionary *item in array) {
        int keyAction = [item[@"KEY_ACTION"] intValue];
        int keyLR = [item[@"KEY_LR"] intValue];
        int function = [item[@"KEY_FUNCTION"] intValue];
        if (_funType+1 == keyAction){
            if (_directionType+1 == keyLR){
                clickIndex = function;
                matched = YES;
                if (function != 255){
                    ancLabel2.hidden = true;
                }
                [_listTable reloadData];

                kJLLog(JLLOG_INFO, @"[KeyConfig][page] current funType=%d direction=%d action=%d lr=%d func=%d label=%@ jsonTitle=%@",
                       _funType, _directionType, keyAction, keyLR, function,
                       [DeviceInfoTools oneClickEarkeyFunc:function],
                       [DeviceInfoTools keyFunctionTitle:function inArray:_key_function]);
                break;
            }
        }
    }
    if (!matched) {
        kJLLog(JLLOG_WARN, @"[KeyConfig][page] no current key entry funType=%d direction=%d",
               _funType, _directionType);
    }
}


-(void)setHeadsetDict:(NSDictionary *)headsetDict{
    JL_EntityM *entity = [[JL_RunSDK sharedMe] mBleEntityM];
    NSDictionary *dict = entity.mCmdManager.mTwsManager.headSetInfoDict;
    self->ancArr = dict[@"KEY_ANC_MODE"];
    if(self->ancArr.count >= 2 && self->_oneClickkeyFunc == 255){
        self->ancLabel2.hidden = NO;
        
    }else{
        self->ancLabel2.hidden = YES;
    }
}

-(void)initUI{
    _headHeight.constant = kJL_HeightNavBar;
                
    JL_EntityM *entity = [[JL_RunSDK sharedMe] mBleEntityM];
    JLModel_Device *deviceModel = [entity.mCmdManager outputDeviceModel];
    
    if(deviceModel.ancType == JL_AncTypeYES){
        if(_ancView == nil){
            _ancView = [[UIView alloc] initWithFrame:CGRectMake(0, kJL_HeightNavBar+10, kJL_W, 55)];
            [self.view addSubview:_ancView];
            UILabel *ancLabel;
            if(ancLabel == nil){
                ancLabel = [[UILabel alloc] init];
                ancLabel.frame = CGRectMake(16,55/2-21/2,kJL_W-70,21);
                ancLabel.numberOfLines = 0;
                [_ancView addSubview:ancLabel];
                ancLabel.font =  [UIFont fontWithName:@"PingFang SC" size: 14];
                ancLabel.text =  kJL_TXT("noise_control");
                ancLabel.textColor = kDF_RGBA(36, 36, 36, 1.0);
            }
            
            UIButton *ancBtn = [[UIButton alloc] initWithFrame:CGRectMake(kJL_W-8-24.5,55/2-11/2,24.5,11)];
            [ancBtn setImage:[UIImage imageNamed:@"Theme.bundle/icon_app_settings_next"] forState:UIControlStateNormal];
            [_ancView addSubview:ancBtn];
            UITapGestureRecognizer *gestureRecognizer = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(enterANCModeUI)];
            [_ancView addGestureRecognizer:gestureRecognizer];
        }
        
        _ancView.backgroundColor = [UIColor whiteColor];
        _ancView.userInteractionEnabled=YES;
        
        if (ancLabel2 == nil){
            ancLabel2 = [[UILabel alloc] init];
            ancLabel2.hidden = YES;
            [_ancView addSubview:ancLabel2];
        }
        ancLabel2.frame = CGRectMake(kJL_W-16-24.5-35,55/2-18/2,60,18);
        ancLabel2.numberOfLines = 0;
        ancLabel2.font =  [UIFont fontWithName:@"PingFang SC" size: 14];
        ancLabel2.text =  kJL_TXT("enable");
        ancLabel2.textColor = kDF_RGBA(111, 206, 124, 1.0);
    }
    
    //短按耳机
    if (sph_label == nil){
        sph_label = [[UILabel alloc] init];
        [self.view addSubview:sph_label];
    }
    if(deviceModel.ancType == JL_AncTypeYES){
        sph_label.frame = CGRectMake(18,kJL_HeightNavBar+10+55,160,50);
    }else{
        sph_label.frame = CGRectMake(18,kJL_HeightNavBar+10,160,50);
    }
    sph_label.numberOfLines = 1;
    sph_label.textColor = [UIColor colorWithRed:152/255.0 green:152/255.0 blue:152/255.0 alpha:1.0];
    sph_label.font = [UIFont fontWithName:@"PingFangSC-Medium" size:13];
    if (_listTable == nil){
        _listTable = [[UITableView alloc] initWithFrame:CGRectMake(0, kJL_HeightNavBar+10+50.0,kJL_W,kJL_H-(kJL_HeightNavBar+10+50.0)-27)];
        [self.view addSubview:_listTable];
    }
    _listTable.delegate      = self;
    _listTable.dataSource    = self;
    _listTable.rowHeight = 55.0;
    _listTable.scrollEnabled = YES;
    _listTable.tableFooterView = [UIView new];
    _listTable.backgroundColor = [UIColor clearColor];
    _listTable.separatorColor = kDF_RGBA(238, 238, 238, 1.0);
    
    if(_funType == 0) { //0:短按耳机 1:轻点两下耳机
        sph_label.text = @"短按耳机";
        if ([[JL_RunSDK sharedMe] mBleEntityM].mProtocolType == PTLVersion) {
            sph_label.text = self.tapNameStr;
        }
    }
    if(_funType == 1) { //0:短按耳机 1:轻点两下耳机
        sph_label.text = @"轻点两下耳机";
        if ([[JL_RunSDK sharedMe] mBleEntityM].mProtocolType == PTLVersion) {
            sph_label.text = self.tapNameStr;
        }
    }
    if(_directionType == 0) { //0:左耳 1:右耳
        [_titleName setTitle:kJL_TXT("left") forState:UIControlStateNormal];
        if ([[JL_RunSDK sharedMe] mBleEntityM].mProtocolType == PTLVersion) {
            [_titleName setTitle:self.titleStr forState:UIControlStateNormal];
        }
    }
    if(_directionType == 1) { //0:左耳 1:右耳
        [_titleName setTitle:kJL_TXT("right") forState:UIControlStateNormal];
    }
    if(_directionType == 2){ //未配对
         [_titleName setTitle:kJL_TXT("unpaired") forState:UIControlStateNormal];
    }
    if(_directionType == 3){ //未连接
        [_titleName setTitle:kJL_TXT("device_status_unconnected") forState:UIControlStateNormal];
    }
    if(_directionType == 4){ //已连接
        [_titleName setTitle:kJL_TXT("device_status_connected") forState:UIControlStateNormal];
    }
    
   
    
    if(_funType ==0 || _funType == 1) //0:短按耳机 1:轻点两下耳机
    {
        NSMutableArray *keyFuncArray=[[NSMutableArray alloc] init];
        if([kJL_GET hasPrefix:@"zh"]){
            for (int i = 0; i < _key_function.count; i++) {
                NSString *key = _key_function[i][@"title"][@"zh"];
                [keyFuncArray addObject:key];
            }
        }else{
            for (int i = 0; i < _key_function.count; i++) {
                NSString *key = _key_function[i][@"title"][@"en"];
                [keyFuncArray addObject:key];
            }
        }
        _tmpArray = [keyFuncArray copy];
        NSMutableArray *keyValueArray=[[NSMutableArray alloc] init];
        for (int i = 0; i < _key_function.count; i++) {
               NSString *keyValue = _key_function[i][@"value"];
               [keyValueArray addObject:keyValue];
        }
        _valueArray = [keyValueArray copy];
        sph_label.hidden = NO;
        
        clickIndex = _oneClickkeyFunc;

        kJLLog(JLLOG_INFO, @"[KeyConfig][page] init funType=%d direction=%d options=%lu current=%d currentLabel=%@ jsonTitle=%@",
               _funType, _directionType, (unsigned long)_key_function.count, _oneClickkeyFunc,
               [DeviceInfoTools oneClickEarkeyFunc:_oneClickkeyFunc],
               [DeviceInfoTools keyFunctionTitle:_oneClickkeyFunc inArray:_key_function]);
        kJLLog(JLLOG_INFO, @"[KeyConfig][page] json keyFunction=%@",
               [DeviceInfoTools keyFunctionTableString:_key_function]);

        if(deviceModel.ancType == JL_AncTypeYES){
            _listTable.frame = CGRectMake(0, kJL_HeightNavBar+10+50.0+55.0,kJL_W,kJL_H-(kJL_HeightNavBar+10+55.0+50.0)-27);
        }else{
            _listTable.frame = CGRectMake(0, kJL_HeightNavBar+10+50.0,kJL_W,kJL_H-(kJL_HeightNavBar+10+50.0)-27);
        }
    }
    if(_funType == 2) //2:耳机模式
    {
        _listTable.frame = CGRectMake(0, kJL_HeightNavBar+10,kJL_W,kJL_H-(kJL_HeightNavBar+10)-27);
        NSMutableArray *keyFuncArray=[[NSMutableArray alloc] init];
        if([kJL_GET hasPrefix:@"zh"]){
            for (int i = 0; i < _work_mode.count; i++) {
                NSString *key = _work_mode[i][@"title"][@"zh"];
                [keyFuncArray addObject:key];
            }
        }else{
            for (int i = 0; i < _work_mode.count; i++) {
                NSString *key = _work_mode[i][@"title"][@"en"];
                [keyFuncArray addObject:key];
            }
        }
        _tmpArray = [keyFuncArray copy];
        NSMutableArray *keyWorkModeArray=[[NSMutableArray alloc] init];
        for (int i = 0; i < _work_mode.count; i++) {
            NSString *keyValue = _work_mode[i][@"value"];
            [keyWorkModeArray addObject:keyValue];
        }
        _workModeArray = [keyWorkModeArray copy];
        [_titleName setTitle:kJL_TXT("work_mode") forState:UIControlStateNormal];
        sph_label.hidden = YES;
   
        clickIndex = _workMode;
        _ancView.hidden = YES;
    }
    if(_funType == 3) //3:麦克风
    {
        _listTable.frame = CGRectMake(0, kJL_HeightNavBar+10,kJL_W,kJL_H-(kJL_HeightNavBar+10)-27);
        NSMutableArray *keyFuncArray=[[NSMutableArray alloc] init];
        if([kJL_GET hasPrefix:@"zh"]){
            for (int i = 0; i < _mic_channel.count; i++) {
                NSString *key = _mic_channel[i][@"title"][@"zh"];
                [keyFuncArray addObject:key];
            }
        }else{
            for (int i = 0; i < _mic_channel.count; i++) {
                NSString *key = _mic_channel[i][@"title"][@"en"];
                [keyFuncArray addObject:key];
            }
        }
        _tmpArray = [keyFuncArray copy];
        
        NSMutableArray *keyWorkModeArray=[[NSMutableArray alloc] init];
        for (int i = 0; i < _mic_channel.count; i++) {
            NSString *keyValue = _mic_channel[i][@"value"];
            [keyWorkModeArray addObject:keyValue];
        }
        _micModeArray = [keyWorkModeArray copy];
        
        [_titleName setTitle:kJL_TXT("mic_channel") forState:UIControlStateNormal];
        sph_label.hidden = YES;
    
        clickIndex = _micMode;
        _ancView.hidden = YES;
    }
    if(_funType == 4){
        _listTable.frame = CGRectMake(0, kJL_HeightNavBar+10,kJL_W,kJL_H-(kJL_HeightNavBar+10)-27);
        NSMutableArray *keyEffectArray=[[NSMutableArray alloc] init];
        if([kJL_GET hasPrefix:@"zh"]){
            for (int i = 0; i < _key_effect.count; i++) {
                NSString *key = _key_effect[i][@"title"][@"zh"];
                [keyEffectArray addObject:key];
            }
        }else{
            for (int i = 0; i < _key_effect.count; i++) {
                NSString *key = _key_effect[i][@"title"][@"en"];
                [keyEffectArray addObject:key];
            }
        }
        _tmpArray = [keyEffectArray copy];
        
        NSMutableArray *keyLightModeArray=[[NSMutableArray alloc] init];
        for (int i = 0; i < _key_effect.count; i++) {
            NSString *keyValue = _key_effect[i][@"value"];
            [keyLightModeArray addObject:keyValue];
        }
        _lighModeArray = [keyLightModeArray copy];
        sph_label.hidden = YES;

        if(_directionType ==2){
            clickIndex = _noPairLedEffect;
        }
        if(_directionType ==3){
            clickIndex = _noConnectLedEffect;
        }
        if(_directionType ==4){
            clickIndex = _connectedLedEffect;
        }
    }
    
    [_listTable reloadData];
    if (ancModeView == nil){
        ancModeView = [[ANCModeView alloc] initWithFrame:CGRectMake(0, 0, kJL_W, kJL_H)];
        [self.view addSubview:ancModeView];
        ancModeView.hidden = YES;
        ancModeView.delegate = self;
    }
}

- (IBAction)leftBtnAction:(UIButton *)sender {
    [self dismissViewControllerAnimated:YES completion:nil];
    [JL_Tools post:@"UPDATE_DEVICE" Object:nil];
}

-(NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section{
    return _tmpArray.count;
}


-(UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath{
    Headphonecell *cell = [tableView dequeueReusableCellWithIdentifier:[Headphonecell ID]];
    if (cell == nil) {
        cell = [[Headphonecell alloc] init];
    }

    cell.contentView.backgroundColor = [UIColor colorWithRed:255/255.0 green:255/255.0 blue:255/255.0 alpha:1.0];
    cell.cellLabel.text = _tmpArray[indexPath.row];

    [cell.cellLabel setTextColor:[UIColor colorWithRed:67/255.0 green:67/255.0 blue:67/255.0 alpha:1.0]];
    
    cell.cellImv.image = [UIImage imageNamed:@"Theme.bundle/icon_sel"];
    if(self->_funType == 0 || self->_funType == 1){ //按键设置
        if(clickIndex == [_valueArray[indexPath.row] intValue]){
            cell.cellImv.image = [UIImage imageNamed:@"Theme.bundle/icon_sel"];
        }else{
            cell.cellImv.image = [UIImage imageNamed:@"Theme.bundle/icon_nor"];
        }
    }
    if(self->_funType ==2){ //工作模式设置
        if(clickIndex == [_workModeArray[indexPath.row] intValue]){
            cell.cellImv.image = [UIImage imageNamed:@"Theme.bundle/icon_sel"];
        }else{
            cell.cellImv.image = [UIImage imageNamed:@"Theme.bundle/icon_nor"];
        }
    }
    if(self->_funType == 3) { //麦克风模式设置
        if(clickIndex == [_micModeArray[indexPath.row] intValue]){
            cell.cellImv.image = [UIImage imageNamed:@"Theme.bundle/icon_sel"];
        }else{
            cell.cellImv.image = [UIImage imageNamed:@"Theme.bundle/icon_nor"];
        }
    }
    if(self->_funType == 4) { //闪灯设置
        if(clickIndex == [_lighModeArray[indexPath.row] intValue]){
            cell.cellImv.image = [UIImage imageNamed:@"Theme.bundle/icon_sel"];
        }else{
            cell.cellImv.image = [UIImage imageNamed:@"Theme.bundle/icon_nor"];
        }
    }
    
    
    if(indexPath.row == [tableView numberOfRowsInSection:indexPath.section]-1){
        cell.separatorInset = UIEdgeInsetsMake(0, 0, 0, 1.5*cell.bounds.size.width);
    }
    return cell;
}

-(void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath{
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    
    self->ancLabel2.hidden = YES;
    
    [JL_Tools mainTask:^{
        self->clickIndex = (int)indexPath.row;

        //按键功能：直接下发该行 JSON 的 value，不再使用 row+2 推算
        if(self->_funType == 0 || self->_funType == 1){
            int functionValue = 0;
            if (indexPath.row < self->_valueArray.count) {
                functionValue = [self->_valueArray[indexPath.row] intValue];
            }
            self->clickIndex = functionValue;

            JL_HeadsetButtonSettingAction action = (self->_funType == 0)
                ? JL_HeadsetButtonSettingActionClick
                : JL_HeadsetButtonSettingActionDoubleClick;
            JL_HeadsetButtonSettingFunction function = (JL_HeadsetButtonSettingFunction)functionValue;

            kJLLog(JLLOG_INFO, @"[KeyConfig][send] funType=%d direction=%d row=%ld action=%d func=%d label=%@ jsonTitle=%@",
                   self->_funType, self->_directionType, (long)indexPath.row,
                   self->_funType + 1, functionValue,
                   [DeviceInfoTools oneClickEarkeyFunc:functionValue],
                   [DeviceInfoTools keyFunctionTitle:functionValue inArray:self->_key_function]);

            if (self->_directionType == 0) {
                [self->bleSDK.mBleEntityM.mCmdManager.mTwsManager cmdHeadsetKeySettingKey:JL_HeadsetButtonSettingKeyOnlyLeftEar
                                                                                  Action:action
                                                                                Function:function];
                // PTL 合并界面：设备实际有左右两套按键时同步设置右耳，避免只改左耳
                if ([[JL_RunSDK sharedMe] mBleEntityM].mProtocolType == PTLVersion
                    && [self hasKeySettingWithLR:2]) {
                    kJLLog(JLLOG_INFO, @"[KeyConfig][send] PTL sync right ear func=%d", functionValue);
                    [self->bleSDK.mBleEntityM.mCmdManager.mTwsManager cmdHeadsetKeySettingKey:JL_HeadsetButtonSettingKeyOnlyRightEar
                                                                                      Action:action
                                                                                    Function:function];
                }
            }else if (self->_directionType == 1) {
                [self->bleSDK.mBleEntityM.mCmdManager.mTwsManager cmdHeadsetKeySettingKey:JL_HeadsetButtonSettingKeyOnlyRightEar
                                                                                  Action:action
                                                                                Function:function];
            }
        }
        //耳机模式
        if(self->_funType == 2){
            self->clickIndex = self->clickIndex +1;
            [self->bleSDK.mBleEntityM.mCmdManager.mTwsManager cmdHeadsetWorkSettingMode:self->clickIndex];
                /*--- 游戏模式 ---*/
                if (self->clickIndex == 2) {
                    [DFAction delay:0.5 Task:^{
                        [self->bleSDK.mBleEntityM.mCmdManager.mChargingBinManager cmdGetLowDelay:^(uint16_t mtu, uint32_t delay) {
                            kJLLog(JLLOG_DEBUG,@"----> In GAME MODE...【MTU：%d】【DELAY：%d】",mtu,delay);
                            int delay_time = 50;
                            if (delay>0) delay_time = delay;


                            [self->bleSDK.mBleEntityM setGameMode:YES MTU:mtu Delay:delay_time];
                        }];
                    }];
                }else{
                    /*--- 普通模式 ---*/
                    [self->bleSDK.mBleEntityM setGameMode:NO MTU:0 Delay:0];
                }
        }
        
        //麦克风
        if(self->_funType == 3){
            JLModel_Device *model = [self->bleSDK.mBleEntityM.mCmdManager outputDeviceModel];
            if (model.gameType == JL_GameTypeYES && self.workMode == 2) {
                [DFUITools showText:kJL_TXT("failed_by_game_mode") onView:self.view delay:1.0];
                return;
            }
            self->clickIndex = self->clickIndex +1;
            [self->bleSDK.mBleEntityM.mCmdManager.mTwsManager cmdHeadsetMicSettingMode:self->clickIndex Result:nil];
        }
        
        //闪灯设置
        if(self->_funType == 4){

            if(self->_directionType == 2){
                [self->bleSDK.mBleEntityM.mCmdManager.mTwsManager cmdHeadsetLedSettingScene:0x01 Effect:self->clickIndex];
            }
            if(self->_directionType == 3){
                [self->bleSDK.mBleEntityM.mCmdManager.mTwsManager cmdHeadsetLedSettingScene:0x02 Effect:self->clickIndex];
            }
            if(self->_directionType == 4){
                [self->bleSDK.mBleEntityM.mCmdManager.mTwsManager cmdHeadsetLedSettingScene:0x03 Effect:self->clickIndex];
            }
        }
        
        [self->_listTable reloadData];
    }];
}

-(BOOL)hasKeySettingWithLR:(int)lr{
    NSArray *keyArray = self.headsetDict[@"KEY_SETTING"];
    if (![keyArray isKindOfClass:[NSArray class]]) return NO;
    for (NSDictionary *item in keyArray) {
        if (![item isKindOfClass:[NSDictionary class]]) continue;
        if ([item[@"KEY_LR"] intValue] == lr) return YES;
    }
    return NO;
}

-(void)viewWillAppear:(BOOL)animated{
    [self addNote];
}

-(void)viewWillDisappear:(BOOL)animated{
    [super viewWillDisappear:animated];
    [self removeNote];
    [bleSDK.mBleEntityM.mCmdManager.mTwsManager removeObserver:self forKeyPath:@"headSetInfoDict"];
}

#pragma mark 进入噪声模式选择界面
-(void)enterANCModeUI{
    self->ancLabel2.hidden = NO;
    
    clickIndex = -1;
    [_listTable reloadData];

    if(self->_funType == 0 && self->_directionType == 0){
        [self->bleSDK.mBleEntityM.mCmdManager.mTwsManager cmdHeadsetKeySettingKey:0x01 Action:0x01 Function:255];
    }
    if(self->_funType == 0 && self->_directionType == 1){
        [self->bleSDK.mBleEntityM.mCmdManager.mTwsManager cmdHeadsetKeySettingKey:0x02 Action:0x01 Function:255];
    }
    if(self->_funType == 1 && self->_directionType == 0){
        [self->bleSDK.mBleEntityM.mCmdManager.mTwsManager cmdHeadsetKeySettingKey:0x01 Action:0x02 Function:255];
    }
    if(self->_funType == 1 && self->_directionType == 1){
        [self->bleSDK.mBleEntityM.mCmdManager.mTwsManager cmdHeadsetKeySettingKey:0x02 Action:0x02 Function:255];
    }

    ancModeView.mAncArray = self->ancArr;
    ancModeView.hidden = NO;
}

-(void)removeNote{
    [JL_Tools remove:kUI_JL_DEVICE_CHANGE Own:self];
    [JL_Tools remove:@"kUI_JL_PRODUCT_CONFIG_UPDATE" Own:self];
}

-(void)addNote{
    [JL_Tools add:kUI_JL_DEVICE_CHANGE Action:@selector(noteDeviceChange:) Own:self];
    [JL_Tools add:@"kUI_JL_PRODUCT_CONFIG_UPDATE" Action:@selector(noteProductConfigUpdate:) Own:self];
}

-(void)noteProductConfigUpdate:(NSNotification *)note{
    if (_funType != 0 && _funType != 1) return;

    NSDictionary *deviceDic = nil;
    if ([note.object isKindOfClass:[NSDictionary class]]) {
        NSString *uuid = note.object[@"uuid"];
        if (uuid.length > 0 && bleUUID.length > 0 && ![uuid isEqualToString:bleUUID]) return;
        deviceDic = note.object[@"device"];
    }
    NSArray *keyFunctions = deviceDic[@"key_settings"][@"key_function"];
    if (![keyFunctions isKindOfClass:[NSArray class]] || keyFunctions.count == 0) return;

    kJLLog(JLLOG_INFO, @"[KeyConfig][page] config updated funType=%d direction=%d keyFunction=%@",
           _funType, _directionType,
           [DeviceInfoTools keyFunctionTableString:keyFunctions]);

    self.key_function = keyFunctions;
    [JL_Tools mainTask:^{
        [self initUI];
        [self updateKeySetting:self->bleSDK.mBleEntityM.mCmdManager.mTwsManager.headSetInfoDict];
    }];
}

-(void)noteDeviceChange:(NSNotification *) note{
    JLDeviceChangeType tp = [note.object intValue];
    if (tp == JLDeviceChangeTypeInUseOffline) {
        if(_funType == 4){
            [self.presentingViewController.presentingViewController.presentingViewController dismissViewControllerAnimated:YES completion:nil];
        }else{
            [self.presentingViewController.presentingViewController dismissViewControllerAnimated:YES completion:nil];
        }
    }
}

-(void)onANCSure:(NSArray *) array{
    JL_EntityM *entity = [[JL_RunSDK sharedMe] mBleEntityM];

    
    [entity.mCmdManager.mTwsManager cmdHeadsetAncArray:array];
    
    [JL_Tools delay:0.2 Task:^{
        [entity.mCmdManager.mTwsManager cmdHeadsetGetAdvFlag:1<<10
                                                      Result:^(NSDictionary * _Nullable dict) {
            self->ancArr = dict[@"KEY_ANC_MODE"];
           
        }];
    }];
}

-(void)dealloc{
    [JL_Tools remove:nil Own:self];
   
}

@end
