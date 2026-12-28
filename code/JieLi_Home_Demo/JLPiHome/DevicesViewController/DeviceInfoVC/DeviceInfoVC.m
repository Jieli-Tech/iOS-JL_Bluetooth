//
//  DeviceInfoVC.m
//  NewJieliZhiNeng
//
//  Created by EzioChan on 2020/5/14.
//  Copyright © 2020 杰理科技. All rights reserved.
//
//  Modify by ClaudeCode Agent DeepSeek-V4-Pro Model on 2026/11/23.
//

#import "DeviceInfoVC.h"
#import "NormalSettingView.h"
#import "HeadSetControlView.h"
#import "JLUI_Effect.h"
#import "JL_RunSDK.h"
#import "DeviceInfoTools.h"
#import "HeadphoneFunVC.h"
#import "SqliteManager.h"
#import "NoNetView.h"
#import "ElasticHandler.h"
#import "JLUI_Cache.h"
#import "AppStatusManager.h"
#import "NetworkPlayer.h"
#import "FlashDeviceVC.h"
#import "DenoiseVC.h"
#import "JLCacheBox.h"
#import "HeadSetControlView2.h"
#import "DhaFittingVC.h"
#import "HeadSetANC.h"
#import "MultiLinksViewController.h"
#import "杰理之家-Swift.h"
#import "SqliteManager.h"


@interface DeviceInfoVC ()<HeadSetControlDelegate,NormalSettingDelegate,HeadsetDenoisePtl>{
    
    HeadSetControlView *headSetView;
    NaviView *naviView;
    HeadSetANC *headSetAncView;
    NormalSettingView *settingView;
    NormalSettingView *dhaFittingView;
    NormalSettingView *auracastReceiverView;
    NormalSettingView *auracastLancerView;
    NormalSettingView *multiLinksView;
    NormalSettingView *colorScreenBoxView;
    SwitchSettingView *weatherPushView;
    NormalSettingView *updateView;
    UIButton *deleteBtn;
    UIScrollView *scrollView;
    
    NSMutableArray *sortTouchArray;
    NSMutableArray *doubleTouchArray;
    NSMutableArray *upgradeArray;
    NSDictionary *deviceDic;
    NormalSettingObject *nameObject; //蓝牙设备名字
    NoNetView *noNetView;
    
    JL_RunSDK   *bleSDK;
    NSString    *bleName;
    NSString    *bleUUID;
    JL_DeviceType  bleType;
    BOOL        isLoadImage;
    int         protrocolVersion;
    BOOL        isKeySetting;
    BOOL        isFactoryResetting;
    
}
@property(nonatomic,strong)NSMutableArray<NormalSettingObject *> *settingArray;

@end

@implementation DeviceInfoVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.settingArray = [NSMutableArray new];
    sortTouchArray = [NSMutableArray new];
    doubleTouchArray = [NSMutableArray new];
    upgradeArray = [NSMutableArray new];
    naviView = [[NaviView alloc] init];
    [self addNote];

}

-(void)viewWillAppear:(BOOL)animated{
    [super viewWillAppear:animated];
    [self requestData];
}

-(void)requestData{
    bleSDK = [JL_RunSDK sharedMe];
    
    bleName = bleSDK.mBleEntityM.mItem;
    bleType = bleSDK.mBleEntityM.mType;
    bleUUID = bleSDK.mBleEntityM.mUUID;
    protrocolVersion = bleSDK.mBleEntityM.mProtocolType;
    
    [self initWithData];
    [self requestDeviceImage];
    
    //    if (self.headsetDict == nil) {
    kJLLog(JLLOG_DEBUG,@"---> 获取耳机信息... Info VC");
    
    __weak typeof(self) wSelf = self;
    [bleSDK.mBleEntityM.mCmdManager.mTwsManager cmdHeadsetGetAdvFlag:0x3F
                                                              Result:^(NSDictionary * _Nullable dict) {
        kJLLog(JLLOG_DEBUG,@"headsetDict:%@",dict);
        if (dict[@"KEY_SETTING"]){
            self.headsetDict = dict;
            [wSelf initWithData];
            [wSelf requestDeviceImage];
        }
    }];
    
    [bleSDK.mBleEntityM.mCmdManager.mTwsManager addObserver:self forKeyPath:@"headSetInfoDict" options:NSKeyValueObservingOptionNew context:nil];
    [bleSDK.mBleEntityM.mCmdManager.mTwsManager addObserver:self forKeyPath:@"dragWithMore" options:NSKeyValueObservingOptionNew context:nil];

    /*--- 查询设备扩展配置（0xD9 自动识别），回复后刷新设置列表，
          确保连接初期配置未就绪时"恢复出厂设置"入口也能及时显示 ---*/
    [[JLDeviceConfig share] deviceConfigGet:bleSDK.mBleEntityM.mCmdManager
                                     result:^(JL_CMDStatus status, uint8_t sn, JLDeviceConfigBasic * _Nullable config) {
        if (status == JL_CMDStatusSuccess && wSelf) {
            [wSelf initWithData];
        }
    }];

}


- (void)viewWillDisappear:(BOOL)animated{
    [super viewWillDisappear:animated];
    
    @try {
        [bleSDK.mBleEntityM.mCmdManager.mTwsManager removeObserver:self forKeyPath:@"headSetInfoDict"];
        [bleSDK.mBleEntityM.mCmdManager.mTwsManager removeObserver:self forKeyPath:@"dragWithMore"];
    } @catch (NSException *exception) {
        
    } @finally {
        
    }
    
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context
{
    if ([keyPath isEqualToString:@"headSetInfoDict"]){
        if ([change objectForKey:@"new"]) {
            self.headsetDict = bleSDK.mBleEntityM.mCmdManager.mTwsManager.headSetInfoDict;
            [self initWithData];
            [self requestDeviceImage];
            nameObject.detailStr = bleSDK.mBleEntityM.mCmdManager.mTwsManager.edrName;
        }
    }
    if([keyPath isEqualToString:@"dragWithMore"]){
        [self initWithUI];
    }
}

-(void)requestDeviceImage{
    // 本地配置只作为首屏兜底。服务器配置是否真正联网由 SDK 的 TTL/hash 策略控制，
    // 这里必须每次触发请求，否则 deviceDic 已有本地值时永远不会去拉服务器配置。
    NSString *uid = bleSDK.mBleEntityM.mUID;
    NSString *pid = bleSDK.mBleEntityM.mPID;

    // 未上报 UID/PID 的设备无法查询产品配置，直接用本地兜底，避免无效请求
    if (uid.length == 0 || pid.length == 0 ||
        [uid isEqualToString:@"0000"] || [pid isEqualToString:@"0000"]) {
        if (self->deviceDic == nil) [self localDeviceJson];
        return;
    }

    NSNumber *vidNumber = [NSNumber numberWithLong:strtoul(uid.UTF8String, 0, 16)];
    NSString *vidStr = [vidNumber stringValue];

    NSNumber *pidNumber = [NSNumber numberWithLong:strtoul(pid.UTF8String, 0, 16)];
    NSString *pidStr = [pidNumber stringValue];

    NSArray *itemArr = @[@"PRODUCT_MESSAGE"];
    isLoadImage = YES;
    __weak typeof(self) wSelf = self;

    kJLLog(JLLOG_INFO, @"[KeyConfig][server] request vid=%@ pid=%@ scenes=%@",
           vidStr, pidStr, itemArr);

    [bleSDK.mBleEntityM.mCmdManager cmdRequestDeviceImageVid:vidStr Pid:pidStr
                                                   ItemArray:itemArr Result:^(NSMutableDictionary * _Nullable dict) {
        __strong typeof(wSelf) sSelf = wSelf;
        if (sSelf == nil) return;

        NSDictionary *myDic = nil;
        if (dict) {
            NSData *data = dict[@"PRODUCT_MESSAGE"][@"IMG"];
            NSDictionary *totalDict = [DFTools jsonWithData:data];
            myDic = totalDict[@"device"];
            kJLLog(JLLOG_DEBUG,@"服务器 ----->%@",myDic);
        }

        if ([sSelf isValidProductConfig:myDic]) {
            NSDictionary *merged = [sSelf mergeProductConfig:myDic];
            BOOL changed = (sSelf->deviceDic == nil || ![sSelf->deviceDic isEqualToDictionary:merged]);

            NSDictionary *keySettings = merged[@"key_settings"];
            NSArray *oldFunctionTable = sSelf->deviceDic[@"key_settings"][@"key_function"];
            NSArray *newFunctionTable = keySettings[@"key_function"];
            kJLLog(JLLOG_INFO, @"[KeyConfig][server] vid=%@ pid=%@ changed=%d hasOTA=%@ hasTWS=%@ keyNum=%@ keyAction=%@ keyFunction=%@",
                   vidStr, pidStr, changed,
                   merged[@"has_ota"], merged[@"has_tws"],
                   [DeviceInfoTools keyFunctionTableString:keySettings[@"key_num"]],
                   [DeviceInfoTools keyFunctionTableString:keySettings[@"key_action"]],
                   [DeviceInfoTools keyFunctionTableString:newFunctionTable]);
            kJLLog(JLLOG_INFO, @"[KeyConfig][server] keyFunction diff=%@",
                   [DeviceInfoTools keyFunctionTableDiff:oldFunctionTable server:newFunctionTable]);

            sSelf->deviceDic = merged;
            [[JLCacheBox cacheUuid:sSelf->bleSDK.mBleUUID] setLedDic:merged];

            if (changed) {
                [sSelf setTitleArray:merged];
                [sSelf initWithData];
                [JL_Tools post:@"kUI_JL_PRODUCT_CONFIG_UPDATE"
                        Object:@{@"uuid": sSelf->bleSDK.mBleUUID ?: @"", @"device": merged}];
            }
        }else{
            kJLLog(JLLOG_WARN, @"[KeyConfig][server] vid=%@ pid=%@ invalid or empty config, fallback local",
                   vidStr, pidStr);
            if (sSelf->deviceDic == nil) {
                // 服务器无配置/格式异常时，保持本地兜底配置
                [sSelf localDeviceJson];
            }
        }
        sSelf->isLoadImage = NO;
    }];
}

-(BOOL)isValidProductConfig:(NSDictionary *)dic{
    if (![dic isKindOfClass:[NSDictionary class]]) return NO;
    if (![dic[@"type"] isKindOfClass:[NSString class]]) return NO;

    // 至少包含一类已知配置，避免异常 JSON 覆盖本地兜底
    BOOL hasKnown = (dic[@"key_settings"] != nil
                     || dic[@"led_settings"] != nil
                     || dic[@"work_mode"] != nil
                     || dic[@"mic_channel"] != nil);
    if (!hasKnown) return NO;

    // 有按键配置时，功能表必须有效
    if (dic[@"key_settings"] != nil) {
        NSDictionary *keySettings = dic[@"key_settings"];
        if (![keySettings isKindOfClass:[NSDictionary class]]) return NO;
        NSArray *keyFunctions = keySettings[@"key_function"];
        if (![keyFunctions isKindOfClass:[NSArray class]] || keyFunctions.count == 0) return NO;
    }
    return YES;
}

-(NSDictionary *)mergeProductConfig:(NSDictionary *)serverDic{
    // 服务器配置优先；缺失字段沿用本地/上一次成功配置，避免整包替换导致 UI 缺字段。
    NSMutableDictionary *merged = [NSMutableDictionary dictionaryWithDictionary:self->deviceDic ?: @{}];
    if (serverDic.count > 0) [merged addEntriesFromDictionary:serverDic];
    return merged;
}


-(void)setHeadsetDict:(NSDictionary *)headsetDict{
    _headsetDict = headsetDict;
}


-(void)localDeviceJson{
    
    NSString *path;
    JLModel_Device *devModel = [[[JL_RunSDK sharedMe] mBleEntityM].mCmdManager outputDeviceModel];
    switch (devModel.sdkType) {
        case JL_SDKTypeAI:
        case JL_SDKTypeDongle:
        case JL_SDKTypeCommon:
            [self normalDeviceJson];
            break;
        case JL_SDKTypeST:
            [self normalDeviceJson];
            break;
        case JL_SDKType693xTWS:{
            path = [JL_Tools find:@"ac693x_headset_json.txt"];
            if ([[JL_RunSDK sharedMe] mBleEntityM].mProtocolType == PTLVersion) {
                path = [JL_Tools find:@"ac693x_headset_neck_json.txt"];
            }
        }break;
        case JL_SDKType695xSDK:{
            path = [JL_Tools find:@"ac695x_soundbox_json.txt"];
        }break;
        case JL_SDKType697xTWS:
            path = [JL_Tools find:@"ac697x_headset_json.txt"];
            break;
        case JL_SDKType696xSB:
            path = [JL_Tools find:@"ac696x_soundbox_json.txt"];
            break;
        case JL_SDKType696xTWS:
            path = [JL_Tools find:@"ac696x_soundbox_tws_json.txt"];
            break;
        case JL_SDKType695xSC:
            path = [JL_Tools find:@"ac695x_soundbox_json.txt"];
            break;
        case JL_SDKType695xWATCH:
            [self normalDeviceJson];
            break;
        case JL_SDKType701xWATCH:
            [self normalDeviceJson];
            break;
        case JL_SDKTypeManifestEarphone:
            path = [JL_Tools find:@"manifest_headset_json.txt"];
            break;
        case JL_SDKTypeManifestSoundbox:
            path = [JL_Tools find:@"manifest_soundbox_json.txt"];
            break;
        case JL_SDKTypeChargingCase:
            path = [JL_Tools find:@"ac697x_headset_json.txt"];
            break;
        case JL_SDKType707nWATCH:
            path = [JL_Tools find:@"ac696x_soundbox_tws_json.txt"];
            break;
        case JL_SDKTypeUnknown:
            [self normalDeviceJson];
            break;
    }
    
    NSData *localData = [NSData dataWithContentsOfFile:path];
    if (localData.length == 0) {
        kJLLog(JLLOG_DEBUG,@"加载本地json描述失败，请查看是否存在对应json！！！！");
        return;
    }
    NSDictionary *totalDict_1 = [DFTools jsonWithData:localData];
    deviceDic = totalDict_1[@"device"];
    NSDictionary *keySettings = deviceDic[@"key_settings"];
    kJLLog(JLLOG_INFO, @"[KeyConfig][local] file=%@ hasOTA=%@ keyNum=%@ keyAction=%@ keyFunction=%@",
           path.lastPathComponent,
           deviceDic[@"has_ota"],
           [DeviceInfoTools keyFunctionTableString:keySettings[@"key_num"]],
           [DeviceInfoTools keyFunctionTableString:keySettings[@"key_action"]],
           [DeviceInfoTools keyFunctionTableString:keySettings[@"key_function"]]);

    [[JLCacheBox cacheUuid:bleSDK.mBleUUID] setLedDic:deviceDic];
    [self setTitleArray:deviceDic];
}

-(void)normalDeviceJson{
    NSString *path;
    if (bleType == JL_DeviceTypeSoundBox) {
        path = [JL_Tools find:@"ac696x_soundbox_json.txt"];
        
    }else if (bleType == JL_DeviceTypeTWS) {
        path = [JL_Tools find:@"ac693x_headset_json.txt"];
    }else if (bleType == JL_DeviceTypeSoundCard) {
        path = [JL_Tools find:@"ac695x_soundbox_json.txt"];
        
    }else{
        path = [JL_Tools find:@"ac696x_soundbox_json.txt"];
    }
    NSData *localData = [NSData dataWithContentsOfFile:path];
    NSDictionary *totalDict_1 = [DFTools jsonWithData:localData];
    deviceDic = totalDict_1[@"device"];
    NSDictionary *keySettings = deviceDic[@"key_settings"];
    kJLLog(JLLOG_INFO, @"[KeyConfig][local-normal] file=%@ hasOTA=%@ keyFunction=%@",
           path.lastPathComponent,
           deviceDic[@"has_ota"],
           [DeviceInfoTools keyFunctionTableString:keySettings[@"key_function"]]);
    [[JLCacheBox cacheUuid:bleSDK.mBleUUID] setLedDic:deviceDic];
    [self setTitleArray:deviceDic];
}


-(void)setTitleArray:(NSDictionary *)dict{
    if(dict[@"key_settings"]!=nil){
        isKeySetting = YES;
    }else{
        isKeySetting = NO;
    }
    kJLLog(JLLOG_INFO, @"[KeyConfig][UI] apply config isKeySetting=%d keyFunction=%@",
           isKeySetting,
           [DeviceInfoTools keyFunctionTableString:dict[@"key_settings"][@"key_function"]]);
    [headSetView setFuncDict:dict];

}


-(NSDictionary *)keySettingItemFromArray:(NSArray *)keyArray lr:(int)lr action:(int)action{
    if (![keyArray isKindOfClass:[NSArray class]]) return nil;
    for (NSDictionary *item in keyArray) {
        if (![item isKindOfClass:[NSDictionary class]]) continue;
        if ([item[@"KEY_LR"] intValue] == lr && [item[@"KEY_ACTION"] intValue] == action) {
            return item;
        }
    }
    return nil;
}

-(void)initWithData{

    [self.settingArray removeAllObjects];

    // 本地配置只作为兜底：已有服务器/缓存配置时不要重新加载本地表，否则会被覆盖回旧文案
    if (self->deviceDic == nil) {
        [self localDeviceJson];
    }

    JL_SDKType sdkType = [[[JL_RunSDK sharedMe] mBleEntityM].mCmdManager getDeviceModel].sdkType;


    if (self.headsetDict[@"KEY_SETTING"]) {
        // 设备耳机的状态：按 KEY_LR + KEY_ACTION 查找，不能依赖固件返回顺序
        [sortTouchArray removeAllObjects];
        [doubleTouchArray removeAllObjects];

        NSArray *keyArray = self.headsetDict[@"KEY_SETTING"];
        NSArray *jsonFunctionTable = self->deviceDic[@"key_settings"][@"key_function"];
        kJLLog(JLLOG_INFO, @"[KeyConfig][device] uid=%@ pid=%@ entries=%@",
               bleSDK.mBleEntityM.mUID, bleSDK.mBleEntityM.mPID,
               [DeviceInfoTools keySettingEntriesString:keyArray]);
        kJLLog(JLLOG_INFO, @"[KeyConfig][match] json keyFunction=%@",
               [DeviceInfoTools keyFunctionTableString:jsonFunctionTable]);

        NSArray *defs = @[
            @{@"lr":@(1), @"action":@(1), @"funcType":@(0), @"dir":@(0)},
            @{@"lr":@(2), @"action":@(1), @"funcType":@(0), @"dir":@(1)},
            @{@"lr":@(1), @"action":@(2), @"funcType":@(1), @"dir":@(0)},
            @{@"lr":@(2), @"action":@(2), @"funcType":@(1), @"dir":@(1)}
        ];

        for (NSDictionary *def in defs) {
            int lr = [def[@"lr"] intValue];
            int action = [def[@"action"] intValue];
            NSDictionary *item = [self keySettingItemFromArray:keyArray lr:lr action:action];
            if (item == nil) {
                kJLLog(JLLOG_WARN, @"[KeyConfig][match] missing device entry lr=%d action=%d", lr, action);
                continue;
            }

            int function = [item[@"KEY_FUNCTION"] intValue];
            DeviceInfoUsage *usage = [[DeviceInfoUsage alloc] init];
            usage.type = [DeviceInfoTools oneClickEarkeyFunc:function];
            usage.title = (lr == 1) ? kJL_TXT("left") : kJL_TXT("right");
            usage.value = function;
            usage.funcType = [def[@"funcType"] intValue];
            usage.directionType = [def[@"dir"] intValue];

            kJLLog(JLLOG_INFO, @"[KeyConfig][match] lr=%d action=%d func=%d label=%@ jsonTitle=%@",
                   lr, action, function,
                   [DeviceInfoTools oneClickEarkeyFunc:function],
                   [DeviceInfoTools keyFunctionTitle:function inArray:jsonFunctionTable]);

            if (action == 1) {
                [sortTouchArray addObject:usage];
            }else{
                [doubleTouchArray addObject:usage];
            }
        }
        kJLLog(JLLOG_INFO, @"[KeyConfig][device] mapped single=%lu double=%lu",
               (unsigned long)sortTouchArray.count, (unsigned long)doubleTouchArray.count);
    }

    if (bleType == JL_DeviceTypeTWS
        || sdkType == JL_SDKType697xTWS
        || sdkType == JL_SDKTypeManifestEarphone) {
        nameObject = [[NormalSettingObject alloc] init];
        nameObject.img = [UIImage imageNamed:@"Theme.bundle/mes_icon_name"];
        nameObject.funcStr = kJL_TXT("named");
        nameObject.funType = -1;
        if (bleSDK.mBleEntityM.mType == JL_DeviceTypeTWS) {
            nameObject.detailStr = bleSDK.mBleEntityM.mCmdManager.mTwsManager.edrName;
        }else{
            nameObject.detailStr = bleSDK.mBleEntityM.mItem;
        }
        [self.settingArray addObject:nameObject];
    }

    if (_headsetDict[@"WORK_MODE"]) {
        NormalSettingObject *workModel = [[NormalSettingObject alloc] init];
        workModel.img = [UIImage imageNamed:@"Theme.bundle/mes_icon_mode"];
        workModel.funcStr = kJL_TXT("work_mode");
        workModel.funType = 2;
        
        //        kJLLog(JLLOG_DEBUG,@"WORK_MODE:%@",_headsetDict[@"WORK_MODE"]);
        
        if ([_headsetDict[@"WORK_MODE"] intValue] == 1) {
            workModel.detailStr = kJL_TXT("normal_model");
        }else if ([_headsetDict[@"WORK_MODE"] intValue] == 2) {
            workModel.detailStr = kJL_TXT("game_model");
        }
        if (deviceDic) {
            workModel.detailStr = [DeviceInfoTools mic_channel:[_headsetDict[@"WORK_MODE"] intValue] withKey:@"work_mode" basicDict:deviceDic];
        }
        [self.settingArray addObject:workModel];
    }
    
    if (_headsetDict[@"MIC_MODE"]) {
        NormalSettingObject *mic = [[NormalSettingObject alloc] init];
        mic.img = [UIImage imageNamed:@"Theme.bundle/mes_icon_mic"];
        mic.funcStr = kJL_TXT("mic_channel");
        mic.funType = 3;
        kJLLog(JLLOG_DEBUG,@"MIC_MODE:%@",_headsetDict[@"MIC_MODE"]);
        if ([_headsetDict[@"MIC_MODE"] intValue] == 1) {
            mic.detailStr = kJL_TXT("auto_exchange");
            if (deviceDic) {
                mic.detailStr = [DeviceInfoTools mic_channel:1 withKey:@"mic_channel" basicDict:deviceDic];
            }
        }else if ([_headsetDict[@"MIC_MODE"] intValue] == 2){
            if (bleType == JL_DeviceTypeSoundBox) {
                mic.detailStr = kJL_TXT("alway_main_box");
                if (deviceDic) {
                    mic.detailStr = [DeviceInfoTools mic_channel:2 withKey:@"mic_channel" basicDict:deviceDic];
                }
            }
            if (bleType == JL_DeviceTypeTWS) {
                mic.detailStr = kJL_TXT("always_on_left");
                kJLLog(JLLOG_DEBUG,@"mic.detailStr:%@",mic.detailStr);
            }
            if (deviceDic) {
                mic.detailStr = [DeviceInfoTools mic_channel:2 withKey:@"mic_channel" basicDict:deviceDic];
            }
        }else if ([_headsetDict[@"MIC_MODE"] intValue] == 3){
            if (bleType == JL_DeviceTypeSoundBox) {
                mic.detailStr = kJL_TXT("alway_second_box");
            }
            if (bleType == JL_DeviceTypeTWS) {
                mic.detailStr = kJL_TXT("always_on_right");
            }
            
            if (deviceDic) {
                mic.detailStr = [DeviceInfoTools mic_channel:3 withKey:@"mic_channel" basicDict:deviceDic];
            }
        }
        [self.settingArray addObject:mic];
    }
    if (_headsetDict[@"LED_SETTING"]) {
        NormalSettingObject *flash = [[NormalSettingObject alloc] init];
        flash.img = [UIImage imageNamed:@"Theme.bundle/mes_icon_light"];
        flash.funcStr = kJL_TXT("led_settings");
        flash.funType = 10;
        [self.settingArray addObject:flash];
    }

    if (bleSDK.twsConfigMode.isSupportFactoryReset) {
        NormalSettingObject *reset = [[NormalSettingObject alloc] init];
        reset.img = [UIImage imageNamed:@"ic_factory_reset_40"];
        reset.funcStr = kJL_TXT("factory_reset");
        reset.funType = 11;
        [self.settingArray addObject:reset];
    }

    [upgradeArray removeAllObjects];
    /*--- 固件更新入口：默认支持；仅当产品 JSON 显式声明 has_ota=0 时才隐藏 ---*/
    BOOL supportOTA = YES;
    if (deviceDic[@"has_ota"] != nil) {
        supportOTA = ([deviceDic[@"has_ota"] intValue] != 0);
    }
    if (supportOTA || [DebugSettingVC isOTALocalTest]) {
        NormalSettingObject *obj = [NormalSettingObject new];
        obj.img = [UIImage imageNamed:@"Theme.bundle/icon_upgrade"];
        obj.funcStr = kJL_TXT("firmware_update");
        [upgradeArray addObject:obj];
    }
    
    naviView.title = bleName;
    [self initWithUI];
}

-(void)initWithUI{
    JL_SDKType deviceType = [[[JL_RunSDK sharedMe] mBleEntityM].mCmdManager getDeviceModel].sdkType;
    if(noNetView == nil){
        noNetView = [[NoNetView alloc] initByFrame:CGRectMake(0,kJL_HeightNavBar, [UIScreen mainScreen].bounds.size.width, 40)];
        [self.view addSubview:noNetView];
    }
    if(noNetView){
        noNetView.hidden = YES;
    }
    [naviView.leftBtn addTarget:self action:@selector(backBtnAction) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:naviView];
    
    [naviView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.left.right.top.equalTo(self.view);
        make.height.equalTo(@kJL_HeightNavBar);
    }];
    
    CGFloat width = [UIScreen mainScreen].bounds.size.width-24.0;
    CGFloat height = [UIScreen mainScreen].bounds.size.height;
    if (scrollView == nil) {
        scrollView = [[UIScrollView alloc] initWithFrame:CGRectMake(12, kJL_HeightNavBar+10, width, height-kJL_HeightNavBar-10)];
        [self.view addSubview:scrollView];
    }
    scrollView.backgroundColor = kDF_RGBA(248, 250, 252, 1.0);
    
    /*--- 网络监测 ---*/
    AFNetworkReachabilityManager *net = [AFNetworkReachabilityManager sharedManager];
    [self actionNetStatus:net.networkReachabilityStatus];
    
    [net setReachabilityStatusChangeBlock:^(AFNetworkReachabilityStatus status) {
        [self actionNetStatus:status];
    }];
    
    CGFloat eHeight = 0;
    CGFloat interval = 0;
    CGFloat rowHight = 55.0;
    CGFloat addHight = 15;
    
    JL_EntityM *entity = [[JL_RunSDK sharedMe] mBleEntityM];
    JLModel_Device *deviceModel = [entity.mCmdManager outputDeviceModel];
 
    //MARK: - ANC降噪UI
    if(deviceModel.ancType == JL_AncTypeYES){
        if (headSetAncView) {
            headSetAncView.frame = CGRectMake(0, interval, width, 141);
        }else{
            headSetAncView = [[HeadSetANC alloc] initWithFrame:CGRectMake(0, 0, width, 141)];
            headSetAncView.delegate = self;
            [scrollView addSubview:headSetAncView];
        }
        [headSetAncView createData];
        interval+=addHight+141;
    }
    //MARK: - DHA助听器UI
    if (bleType == JL_DeviceTypeTWS && deviceModel.isSupportDhaFitting) {
        if(dhaFittingView){
            dhaFittingView.frame = CGRectMake(0, interval, width, 60);
            interval+=(60+addHight);
        }else{
            [JL_Tools post:kUI_JL_BLE_SCAN_CLOSE Object:nil];
            dhaFittingView = [[NormalSettingView alloc] initWithFrame:CGRectMake(0, interval, width, rowHight)];
            dhaFittingView.delegate = self;
            dhaFittingView.tag = 2;
            NSMutableArray *dhaFittingArray = [NSMutableArray new];
            NormalSettingObject *obj = [NormalSettingObject new];
            obj.img = [UIImage imageNamed:@"Theme.bundle/icon_earphone_60"];
            obj.funcStr = kJL_TXT("hearing_aid_fitting");
            [dhaFittingArray addObject:obj];
            
            [JLUI_Effect addShadowOnView:dhaFittingView];
            [dhaFittingView config:dhaFittingArray];
            dhaFittingView.layer.masksToBounds = YES;
            [scrollView addSubview:dhaFittingView];
            interval+=(rowHight+addHight);
        }
    }
    //MARK: - AuracastUI
    if ([[AppStatusManager shareInstance] isSupportAuracast]) {
        [[DeviceInfoViewModel shareInstance] onStart];
        if ([AppStatusManager shareInstance].isAuracastReceiver) {
            if(auracastReceiverView){
                auracastReceiverView.frame = CGRectMake(0, eHeight + interval, width, 60);
                interval+=(60+addHight);
            }else{
                auracastReceiverView = [[NormalSettingView alloc] initWithFrame:CGRectMake(0, eHeight + interval, width, rowHight)];
                auracastReceiverView.delegate = self;
                auracastReceiverView.tag = 5;
                NSMutableArray *array = [NSMutableArray new];
                NormalSettingObject *obj = [NormalSettingObject new];
                obj.img = [UIImage imageNamed:@"function_icon_auracast"];
                obj.funcStr = kJL_TXT("Listen Auracast Broadcast");
                [array addObject:obj];
                
                [JLUI_Effect addShadowOnView:auracastReceiverView];
                [auracastReceiverView config:array];
                auracastReceiverView.layer.masksToBounds = YES;
                [scrollView addSubview:auracastReceiverView];
                interval+=(rowHight+addHight);
            }
        }
        
        if ([[AppStatusManager shareInstance] isAuracastLancer]) {
            if(auracastLancerView){
                auracastLancerView.frame = CGRectMake(0, eHeight + interval, width, 60);
                interval+=(60+addHight);
            }else{
                auracastLancerView = [[NormalSettingView alloc] initWithFrame:CGRectMake(0, eHeight + interval, width, rowHight)];
                auracastLancerView.delegate = self;
                auracastLancerView.tag = 6;
                NSMutableArray *array = [NSMutableArray new];
                NormalSettingObject *obj = [NormalSettingObject new];
                obj.img = [UIImage imageNamed:@"function_icon_auracast_settle"];
                obj.funcStr = kJL_TXT("Configure Auracast broadcast");
                [array addObject:obj];
                
                [JLUI_Effect addShadowOnView:auracastLancerView];
                [auracastLancerView config:array];
                auracastLancerView.layer.masksToBounds = YES;
                [scrollView addSubview:auracastLancerView];
                interval+=(rowHight+addHight);
            }
        }
    }
    //MARK: - 双设备连接UI
    if (bleSDK.mBleEntityM.mCmdManager.mTwsManager.supports.isSupportDragWithMore){
        
        NSMutableArray *multiArray = [NSMutableArray new];
        NormalSettingObject *obj = [NormalSettingObject new];
        obj.img = [UIImage imageNamed:@"function_icon_connection_cell"];
        obj.funcStr = kJL_TXT("dual_device_connection");
        obj.detailStr = bleSDK.mBleEntityM.mCmdManager.mTwsManager.dragWithMore ? kJL_TXT("on"):kJL_TXT("off");
        [multiArray addObject:obj];
        
        if (multiLinksView){
            multiLinksView.frame = CGRectMake(0, interval, width, 60);
            [multiLinksView config:multiArray];
            interval+=(60+addHight);
        }else{
            multiLinksView = [[NormalSettingView alloc] initWithFrame:CGRectMake(0, interval, width, rowHight)];
            multiLinksView.delegate = self;
            multiLinksView.tag = 3;

            [JLUI_Effect addShadowOnView:dhaFittingView];
            [multiLinksView config:multiArray];
            multiLinksView.layer.masksToBounds = YES;
            [scrollView addSubview:multiLinksView];
            interval+=(rowHight+addHight);
        }
    }
    
    //MARK: - 按钮设置UI
    if (self.headsetDict[@"KEY_SETTING"] && isKeySetting == YES) {
        
        if (protrocolVersion == PTLVersion) {
            NSInteger rows = MIN((NSInteger)2, (NSInteger)(sortTouchArray.count + doubleTouchArray.count));
            eHeight = 45 + rowHight*rows;
        }else{
            eHeight = 45*2 + rowHight*sortTouchArray.count + rowHight*doubleTouchArray.count;
        }
        if (headSetView) {
            headSetView.frame = CGRectMake(0, interval, width, eHeight);
        }else{
            if (protrocolVersion == PTLVersion) {
                
                headSetView = [[HeadSetControlView2 alloc] initWithFrame:CGRectMake(0, interval, width, eHeight)];
            }else{
                
                headSetView = [[HeadSetControlView alloc] initWithFrame:CGRectMake(0, interval, width, eHeight)];
            }
            headSetView.delegate = self;
            [JLUI_Effect addShadowOnView:headSetView];
            headSetView.layer.masksToBounds = YES;
            
            if (bleType == JL_DeviceTypeTWS
                || deviceType == JL_SDKTypeManifestEarphone
                || deviceType == JL_SDKType697xTWS) {
                [scrollView addSubview:headSetView];
            }
            
            if (bleType == JL_DeviceTypeChargingBin
                && [[JL_RunSDK sharedMe] isBr35ChargeBin]) {
                [scrollView addSubview:headSetView];
            }
        }
        // 兜底：无论 headSetView 是新建还是复用，都使用当前最终配置刷新文案
        [headSetView setFuncDict:self->deviceDic];
        [headSetView initWithDataWithSort:sortTouchArray withDouble:doubleTouchArray];
        
        interval+=addHight;
    }
    //MARK: - 设置内容UI
    if (self.settingArray.count > 0) {
        CGFloat sHeight = 0;
        sHeight = rowHight*self.settingArray.count;
        if (settingView) {
            
            if (bleType == JL_DeviceTypeSoundBox || bleType == JL_DeviceTypeSoundCard || bleType == JL_DeviceTypeChargingBin) {
                settingView.frame = CGRectMake(0, 0, width, sHeight);
            }
            if (bleType == JL_DeviceTypeTWS
                || deviceType == JL_SDKType697xTWS
                || deviceType == JL_SDKTypeManifestEarphone) {
                settingView.frame = CGRectMake(0, eHeight+interval, width, sHeight);
            }
        }else{
            if (bleType == JL_DeviceTypeSoundBox || bleType == JL_DeviceTypeSoundCard || bleType == JL_DeviceTypeChargingBin) {
                settingView = [[NormalSettingView alloc] initWithFrame:CGRectMake(0, 0, width, sHeight)];
            }
            if (bleType == JL_DeviceTypeTWS
                || deviceType == JL_SDKType697xTWS
                || deviceType == JL_SDKTypeManifestEarphone) {
                settingView = [[NormalSettingView alloc] initWithFrame:CGRectMake(0, eHeight+interval, width, sHeight)];
            }
            if (settingView) {
                [JLUI_Effect addShadowOnView:settingView];
                settingView.delegate = self;
                settingView.tag = 0;
                settingView.layer.masksToBounds = YES;
                [scrollView addSubview:settingView];
            }
        }
        if (settingView) {
            [settingView config:self.settingArray];
            interval+=addHight;
            eHeight+=sHeight;
        }
    }
    //MARK: - 智能保护盒设置
    if(deviceType == JL_SDKTypeChargingCase){
        [PublicSettingViewModel shared].isColorScreenBox = YES;
        [[PublicSettingViewModel shared] setup];
        
        NSMutableArray *colorArray = [NSMutableArray new];
        NormalSettingObject *obj = [NormalSettingObject new];
        obj.img = [UIImage imageNamed:@"Theme.bundle/function_icon_bay"];
        obj.funcStr = kJL_TXT("Charging Case Setting");
        [colorArray addObject:obj];
        if (colorScreenBoxView){
            colorScreenBoxView.frame = CGRectMake(0, eHeight+interval, width, rowHight);
            [colorScreenBoxView config:colorArray];
            interval+=(rowHight+addHight);
        }else{
            colorScreenBoxView = [[NormalSettingView alloc] initWithFrame:CGRectMake(0, eHeight+interval, width, rowHight)];
            colorScreenBoxView.delegate = self;
            colorScreenBoxView.tag = 4;
            [JLUI_Effect addShadowOnView:colorScreenBoxView];
            [colorScreenBoxView config:colorArray];
            colorScreenBoxView.layer.masksToBounds = YES;
            [scrollView addSubview:colorScreenBoxView];
            interval+=(rowHight+addHight);
        }
    }
    
    //MARK: -天气推送内容
    if (deviceType == JL_SDKTypeChargingCase) {
        if (weatherPushView) {
            weatherPushView.frame = CGRectMake(0, eHeight+interval, width, rowHight);
        }else{
            weatherPushView = [[SwitchSettingView alloc] init];
            [weatherPushView config:kJL_TXT("Weather push") :@"function_icon_bay" :[SettingDefault getWeatherPush]];
            weatherPushView.frame = CGRectMake(0, eHeight+interval, width, rowHight);
            [JLUI_Effect addShadowOnView:weatherPushView];
            weatherPushView.layer.masksToBounds = YES;
            [scrollView addSubview:weatherPushView];
            weatherPushView.switchBlock = ^(BOOL value) {
                [SettingDefault setWeatherPush:value];
            };
        }
        interval+=addHight;
        eHeight+=rowHight;
    }
    
    //MARK: - 更新固件
    if (upgradeArray.count>0) {
        if (updateView) {
            updateView.frame = CGRectMake(0, eHeight+interval, width, rowHight);
        }else{
            updateView = [[NormalSettingView alloc] initWithFrame:CGRectMake(0, eHeight+interval, width, rowHight)];
            updateView.delegate = self;
            updateView.tag = 1;
            [JLUI_Effect addShadowOnView:updateView];
            updateView.layer.masksToBounds = YES;
            [updateView config:upgradeArray];
            [scrollView addSubview:updateView];
        }
        interval+=addHight;
        eHeight+=rowHight;
    }
    

    //MARK: - 断连按钮UI
    if (deleteBtn) {
        if (bleType == JL_DeviceTypeSoundBox || bleType == JL_DeviceTypeSoundCard) {
            deleteBtn.frame = CGRectMake(0,[UIScreen mainScreen].bounds.size.height-185, width, rowHight);
        }
        if (bleType == JL_DeviceTypeTWS || bleType == JL_DeviceTypeChargingBin) {
            deleteBtn.frame = CGRectMake(0, eHeight+interval, width, rowHight);
        }
    }else{
        
        if (bleType == JL_DeviceTypeSoundBox || bleType == JL_DeviceTypeSoundCard) {
            deleteBtn = [[UIButton alloc] initWithFrame:CGRectMake(0,[UIScreen mainScreen].bounds.size.height-185, width, rowHight)];
        }
        if (bleType == JL_DeviceTypeTWS || bleType == JL_DeviceTypeChargingBin) {
            deleteBtn = [[UIButton alloc] initWithFrame:CGRectMake(0, eHeight+interval, width, rowHight)];
        }
        deleteBtn.titleLabel.font = FontMedium(18.0);
        [deleteBtn setTitleColor:[UIColor colorWithRed:225.0/255.0 green:88.0/255.0 blue:88.0/255.0 alpha:1.0] forState:UIControlStateNormal];
        [deleteBtn setTitleColor:[UIColor lightGrayColor] forState:UIControlStateHighlighted];
        deleteBtn.layer.shadowColor = [UIColor colorWithRed:205/255.0 green:230/255.0 blue:251/255.0 alpha:0.2].CGColor;
        deleteBtn.layer.shadowOffset = CGSizeMake(0,1);
        deleteBtn.layer.shadowOpacity = 1;
        deleteBtn.layer.shadowRadius = 8;
        deleteBtn.layer.borderWidth = 0.5;
        deleteBtn.layer.borderColor = [UIColor colorWithRed:237/255.0 green:125/255.0 blue:125/255.0 alpha:1.0].CGColor;
        deleteBtn.layer.cornerRadius = 4;
        [deleteBtn setTitle:kJL_TXT("disconnect_device") forState:UIControlStateNormal];
        [deleteBtn setBackgroundColor:[UIColor whiteColor]];
        [deleteBtn addTarget:self action:@selector(deleteBtnAction) forControlEvents:UIControlEventTouchUpInside];
        [scrollView addSubview:deleteBtn];
    }
    
    interval+=addHight;
    eHeight+=rowHight;
    
    if((bleType == JL_DeviceTypeTWS || bleType == JL_DeviceTypeChargingBin) && deviceModel.ancType == JL_AncTypeYES){
        scrollView.contentSize = CGSizeMake(width, 120+eHeight+interval);
    }else{
        scrollView.contentSize = CGSizeMake(width, eHeight+interval);
    }
    scrollView.showsVerticalScrollIndicator = NO;
    
    scrollView.layer.cornerRadius = 13;
    scrollView.layer.shadowRadius = 5;
    scrollView.layer.shadowOpacity= 1;
    scrollView.layer.shadowOffset = CGSizeMake(0, 2);
    scrollView.layer.shadowColor  = kDF_RGBA(205, 230, 251, 0.2).CGColor;
}

-(void)deleteBtnAction{
    
    JL_EntityM *entity = bleSDK.mBleEntityM;
    kJLLog(JLLOG_DEBUG,@"---> 用户主动断开设备：%@",entity.mItem);
    [entity logProperties];
    [[ElasticHandler sharedInstance] addToBackList:entity];
    [bleSDK.mBleMultiple disconnectEntity:entity Result:^(JL_EntityM_Status status) {
        if (status == JL_EntityM_StatusDisconnectOk) {
            [self.navigationController popViewControllerAnimated:true];
        }
    }];
}



- (void)backBtnAction{
    [self.navigationController popViewControllerAnimated:true];
}



#pragma mark - 网络监测
-(void)actionNetStatus:(AFNetworkReachabilityStatus)status{
    CGFloat width = [UIScreen mainScreen].bounds.size.width-24.0;
    CGFloat height = [UIScreen mainScreen].bounds.size.height;
    
    if (status == AFNetworkReachabilityStatusNotReachable) {
        //kJLLog(JLLOG_DEBUG,@"---> AFNetworkReachabilityStatusNotReachable");
        if(noNetView){
            noNetView.hidden = NO;
        }
        if([UIScreen mainScreen].bounds.size.width == 320.0){
            scrollView.frame = CGRectMake(12, noNetView.frame.origin.y
                                          +noNetView.frame.size.height+5, width, height-kJL_HeightNavBar-10);
        }else{
            scrollView.frame = CGRectMake(12, kJL_HeightNavBar+noNetView.frame.size.height+5, width, height-kJL_HeightNavBar-40);
        }
    }
    if (status == AFNetworkReachabilityStatusUnknown) {
        //kJLLog(JLLOG_DEBUG,@"---> AFNetworkReachabilityStatusUnknown");
        if(noNetView){
            noNetView.hidden = NO;
        }
        if([UIScreen mainScreen].bounds.size.width == 320.0){
            scrollView.frame = CGRectMake(12, noNetView.frame.origin.y
                                          +noNetView.frame.size.height+5, width, height-kJL_HeightNavBar-10);
        }else{
            scrollView.frame = CGRectMake(12, kJL_HeightNavBar+noNetView.frame.size.height+5, width, height-kJL_HeightNavBar-40);
        }
    }
    if (status == AFNetworkReachabilityStatusReachableViaWWAN) {
        //kJLLog(JLLOG_DEBUG,@"---> AFNetworkReachabilityStatusReachableViaWWAN");
        if(noNetView){
            noNetView.hidden = YES;
        }
        if([UIScreen mainScreen].bounds.size.width == 320.0){
            scrollView.frame =CGRectMake(12, 74+10, width, height-kJL_HeightNavBar-10);
        }else{
            scrollView.frame =CGRectMake(12, kJL_HeightNavBar+10, width, height-kJL_HeightNavBar-10);
        }
    }
    if (status == AFNetworkReachabilityStatusReachableViaWiFi) {
        //kJLLog(JLLOG_DEBUG,@"---> AFNetworkReachabilityStatusReachableViaWiFi");
        if(noNetView){
            noNetView.hidden = YES;
        }
        if([UIScreen mainScreen].bounds.size.width == 320.0){
            scrollView.frame =CGRectMake(12, 74+10, width, height-kJL_HeightNavBar-10);
        }else{
            scrollView.frame =CGRectMake(12, kJL_HeightNavBar+10, width, height-kJL_HeightNavBar-10);
        }
    }
}


-(void)noteSetHeadsetErr:(NSNotification*)note{
    NSDictionary *dict = note.object;
    NSString *uuid = dict[kJL_MANAGER_KEY_UUID];
    JLUuidType type = [JL_RunSDK getStatusUUID:uuid];
    
    if (type == JLUuidTypeInUse) {
        //0x00：成功
        //0x01：游戏模式导致设置失效
        //0x02：蓝牙名字长度超出限制
        //0x03：非蓝牙模式设置闪灯失败
        NSString *txt = kJL_TXT("settings_failed");
        int num = [dict[kJL_MANAGER_KEY_OBJECT] intValue];
        if (num == 0x00) txt = kJL_TXT("setting_success");
        if (num == 0x01) txt = kJL_TXT("setting_failed_in_game");
        if (num == 0x02) txt = kJL_TXT("setting_failed_long_name");
        if (num == 0x03) txt = kJL_TXT("setting_failed_not_in_ble");
        UIWindow *win = [DFUITools getWindow];
        if(num!=0x00) [DFUITools showText:txt onView:win delay:1.0];
    }
}

-(void)dealloc{
    //kJLLog(JLLOG_DEBUG,@"dealloc removeNote");
    [self removeNote];
}


-(void)removeNote{
    [JL_Tools remove:kJL_MANAGER_HEADSET_SET_ERR Own:self];
    [JL_Tools remove:kUI_JL_DEVICE_CHANGE Own:self];
}

-(void)addNote{
    [JL_Tools add:kJL_MANAGER_HEADSET_SET_ERR Action:@selector(noteSetHeadsetErr:) Own:self];
    [JL_Tools add:kUI_JL_DEVICE_CHANGE Action:@selector(noteDeviceChange:) Own:self];
    [JL_Tools add:kJL_BLE_M_OFF Action:@selector(noteDeviceClose:) Own:self];
    
}


-(void)noteDeviceChange:(NSNotification*)note{
    JLDeviceChangeType tp = [note.object intValue];
    if (tp == JLDeviceChangeTypeInUseOffline){
        
        /*--- 正在OTA不退出界面 ---*/
        NSString *otaUuid = [[JLUI_Cache sharedInstance] otaUUID];
        if (otaUuid.length > 0) return;
        
        [self.navigationController popViewControllerAnimated:true];
    }
}

-(void)noteDeviceClose:(NSNotification *)note{
    [self.navigationController popViewControllerAnimated:true];
}




#pragma mark <- HeadSet Delegate ->

-(void)headSetControlDidTouch:(DeviceInfoUsage *)usage{
    NSDictionary *keysettings = deviceDic[@"key_settings"];
    NSArray *keyFunctionTable = keysettings[@"key_function"];
    kJLLog(JLLOG_INFO, @"[KeyConfig][tap] funType=%d directionType=%d deviceFunc=%d deviceLabel=%@ jsonTitle=%@ keyFunctionCount=%lu",
           usage.funcType, usage.directionType, usage.value,
           [DeviceInfoTools oneClickEarkeyFunc:usage.value],
           [DeviceInfoTools keyFunctionTitle:usage.value inArray:keyFunctionTable],
           (unsigned long)keyFunctionTable.count);

    HeadphoneFunVC *vc = [[HeadphoneFunVC alloc] init];
    vc.funType = usage.funcType;
    vc.headsetDict = _headsetDict;
    vc.directionType = usage.directionType;
    vc.key_function = keysettings[@"key_function"];
    vc.oneClickkeyFunc = usage.value;
    vc.titleStr = usage.titleStr;
    vc.tapNameStr = usage.tapNameStr;
    vc.modalPresentationStyle = 0;
    [self presentViewController:vc animated:YES completion:nil];
}

#pragma mark <- SettingView Deleagate ->
#pragma mark <- upgradeView delegate ->
-(void)noremalSetting:(NormalSettingView *)view Selected:(NormalSettingObject *)object{
    if ([view isEqual:settingView]) {
        JLModel_Device *deviceModel = [JL_RunSDK sharedMe].mBleEntityM.mCmdManager.outputDeviceModel;
        if(object.funType == -1){
            if (deviceModel.sdkType == JL_SDKType693xTWS ||
                deviceModel.sdkType == JL_SDKType695xSDK ||
                deviceModel.sdkType == JL_SDKType696xTWS ||
                deviceModel.sdkType == JL_SDKType697xTWS ||
                deviceModel.sdkType == JL_SDKType696xSB ||
                deviceModel.sdkType == JL_SDKTypeManifestEarphone ||
                deviceModel.sdkType == JL_SDKTypeManifestSoundbox){
                RenameAlertView *alert = [[RenameAlertView alloc] initWithFrame:CGRectMake(0, 0, [UIScreen mainScreen].bounds.size.width, [UIScreen mainScreen].bounds.size.height)];
                alert.type = 0;
                alert.nameTxfd.text = bleName;
                __weak typeof(self) weakSelf = self;
                alert.confirmCallback = ^(RenameAlertView *view, NSString *text) {
                    [view removeFromSuperview];
                    [weakSelf didSelectBtnAction:nil WithText:text];
                };
                [self.view addSubview:alert];
            }
        }
        if (deviceDic == nil) {
            [self localDeviceJson];
            kJLLog(JLLOG_DEBUG,@"-----> noremalSetting localDeviceJson");
        }
        if (isLoadImage == YES) {
            kJLLog(JLLOG_DEBUG,@"-----> Loading Device Message...");
        }
        if (object.funType == 3) {
            HeadphoneFunVC *vc = [[HeadphoneFunVC alloc] init];
            vc.funType = object.funType;;
            vc.micMode = [self.headsetDict[@"MIC_MODE"] intValue];
            vc.mic_channel = deviceDic[@"mic_channel"];
            vc.workMode = [self.headsetDict[@"WORK_MODE"] intValue];
            vc.modalPresentationStyle = 0;
            [self presentViewController:vc animated:YES completion:nil];
        }
        if (object.funType == 2) {
            
            HeadphoneFunVC *vc = [[HeadphoneFunVC alloc] init];
            vc.funType = 2;
            vc.workMode = [_headsetDict[@"WORK_MODE"] intValue];
            vc.work_mode = deviceDic[@"work_mode"];
            vc.modalPresentationStyle = 0;
            [self presentViewController:vc animated:YES completion:nil];
        }
        
        if (object.funType == 10) {
            //FlashSettingVC *vc = [[FlashSettingVC alloc] init];
            //vc.modalPresentationStyle = 0;
            //[self presentViewController:vc animated:YES completion:nil];

            FlashDeviceVC *vc = [[FlashDeviceVC alloc] init];
            vc.modalPresentationStyle = 0;
            vc.jsonDict = [NSDictionary dictionaryWithDictionary:deviceDic];
            vc.infoDict = [NSDictionary dictionaryWithDictionary:self.headsetDict];
            [self presentViewController:vc animated:YES completion:nil];
        }

        if (object.funType == 11) {
            [self showFactoryResetConfirm];
        }
    }
    if ([view isEqual:updateView]) {
        
        
        UpgradeVC *vc = [[UpgradeVC alloc] init];
        vc.otaEntity  = bleSDK.mBleEntityM;
        vc.rootNumber = 2;
        vc.modalPresentationStyle = 0;
        [self presentViewController:vc animated:YES completion:nil];
    }
    
    if([view isEqual:dhaFittingView]){
#if(DHAUITest == 0)
        [JLDhaFitting auxiGetInfo:^(DhaFittingInfo * _Nonnull info, NSArray<NSNumber *> * _Nonnull gains) {
            if (info) {
                if (info.ch_num != 0) {
                    DhaFittingVC *vc = [[DhaFittingVC alloc] init];
                    [self.navigationController pushViewController:vc animated:true];
                }else{
                    Dialog()
                    //位置
                        .wToastPositionSet(DialogToastBottom)
                        .wTypeSet(DialogTypeToast)
                        .wMessageSet(kJL_TXT("msg_read_file_err_reading"))
                    //调整宽度
                        .wMainOffsetXSet(30)
                        .wStart();
                }
            }else{
                Dialog()
                //位置
                    .wToastPositionSet(DialogToastBottom)
                    .wTypeSet(DialogTypeToast)
                    .wMessageSet(kJL_TXT("msg_read_file_err_reading"))
                //调整宽度
                    .wMainOffsetXSet(30)
                    .wStart();
            }
        } Manager:[[JL_RunSDK sharedMe] mBleEntityM].mCmdManager];
#elif (DHAUITest == 1)
        DhaFittingVC *vc = [[DhaFittingVC alloc] init];
        [self.navigationController pushViewController:vc animated:true];
#endif
        
    }
    
    if([view isEqual:multiLinksView]){
        MultiLinksViewController *vc = [[MultiLinksViewController alloc] init];
        [self.navigationController pushViewController:vc animated:true];
    }
    
    if([view isEqual:colorScreenBoxView]){
        __weak typeof(self) weakSelf = self;
        ColorScreenSetVC *vc = [[ColorScreenSetVC alloc] init];
        
        BOOL needLoading = ![PublicSettingViewModel shared].isReady;
        if (needLoading) {
            [DFUITools showHUDWithLabel:@"" onView:self.view];
        }
        
        [vc initDataAction:^(BOOL status) {
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (needLoading) {
                [DFUITools removeHUD];
            }
            if (status) {
                [strongSelf.navigationController pushViewController:vc animated:true];
            } else {
                NSString *text = kJL_TXT("Load Failed");
                [DFUITools showText:text onView:strongSelf.view delay:1.5];
            }
        }];
    }
    
    if ([view isEqual:auracastReceiverView]) {
        AuracastViewController *vc = [[AuracastViewController alloc] init];
        [self.navigationController pushViewController:vc animated:true];
    }
    if ([view isEqual:auracastLancerView]) {
        LancerViewController *vc = [[LancerViewController alloc] init];
        [self.navigationController pushViewController:vc animated:true];
    }

}

#pragma mark ---> 恢复出厂设置
/// 二次确认弹窗：告知设备将恢复出厂设置并自动重启
-(void)showFactoryResetConfirm{
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:kJL_TXT("factory_reset")
                                                                   message:kJL_TXT("factory_reset_confirm")
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:kJL_TXT("jl_cancel")
                                              style:UIAlertActionStyleCancel
                                            handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:kJL_TXT("confirm")
                                              style:UIAlertActionStyleDestructive
                                            handler:^(UIAlertAction * _Nonnull action) {
        [self requestFactoryReset];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

/// 下发恢复出厂设置命令；设备执行成功后将自动重启断连，由既有断连/重连流程接管
-(void)requestFactoryReset{
    if (isFactoryResetting) { return; }
    isFactoryResetting = YES;
    NSString *deviceUUID = bleSDK.mBleEntityM.mUUID;
    __weak typeof(self) wSelf = self;
    [bleSDK.mBleEntityM.mCmdManager cmdDeviceFactoryResetResult:^(JL_CMDStatus status, uint8_t sn, NSData * _Nullable data) {
        __strong typeof(wSelf) sSelf = wSelf;
        if (!sSelf) { return; }
        sSelf->isFactoryResetting = NO;
        /*--- 命令状态成功后需再校验回复结果字节：0x00 成功 / 0x01 失败 ---*/
        BOOL failed = (status != JL_CMDStatusSuccess);
        if (!failed && data.length > 0) {
            failed = (((const uint8_t *)data.bytes)[0] != 0x00);
        }
        if (!failed) {
            /*--- 恢复出厂成功：删除本地该设备的连接历史记录（与设备列表删除路径一致，
                  deleteItemByIdInt 会按 uuid 连带清理设备模型缓存） ---*/
            [sSelf deleteLocalHistoryForUUID:deviceUUID];
            NSString *msg = kJL_TXT("factory_reset_success");
            [DFUITools showText:msg onView:sSelf.view delay:2.0];
        }else{
            NSString *msg = kJL_TXT("factory_reset_failed");
            [DFUITools showText:msg onView:sSelf.view delay:2.0];
        }
    }];
}

/// 删除本地连接历史记录：t_devices 历史行（含定位、最后连接时间、地址等）及设备模型缓存
-(void)deleteLocalHistoryForUUID:(NSString *)uuid{
    if (uuid.length == 0) { return; }
    DeviceObjc *objc = [[SqliteManager sharedInstance] checkoutByUuid:uuid];
    if (objc) {
        [[SqliteManager sharedInstance] deleteItemByIdInt:objc.idInt];
        kJLLog(JLLOG_DEBUG,@"---> 恢复出厂后删除设备连接历史：%@",objc.name);
    }
}

#pragma mark <- renameDelegate ->
-(void)didSelectBtnAction:(UIButton *)btn WithText:(NSString *)text{
    /*--- 弹窗已在 confirmCallback 中移除，这里不再持有旧 ivar ---*/
    nameObject.detailStr = text;
    
    NSData *data =[text dataUsingEncoding:NSUTF8StringEncoding];
    [bleSDK.mBleEntityM.mCmdManager.mTwsManager cmdHeadsetEdrName:data];
    
    ModifyNameAlertView *alert = [[ModifyNameAlertView alloc] initWithFrame:CGRectMake(0, 0, [UIScreen mainScreen].bounds.size.width, [UIScreen mainScreen].bounds.size.height)];
    alert.funType = 0;
    __weak typeof(self) weakSelf = self;
    alert.confirmCallback = ^(ModifyNameAlertView *view) {
        [view removeFromSuperview];
        [weakSelf didSelectBtnAction:nil];
    };
    [self.view addSubview:alert];
}

-(void)didSelectLeftAction:(UIButton *)btn WithText:(NSString *)text{
    
}

-(void)didSelectRightAction:(UIButton *)btn WithText:(NSString *)text{
    
}

#pragma mark <- MofifyNameAlertDelegate ->
-(void)didSelectBtnAction:(UIButton *)btn{
    /*--- 弹窗已在 confirmCallback 中移除 ---*/
    [[DFAudioPlayer sharedMe] didPause];
    [[NetworkPlayer sharedMe] didStop];
    
    /*--- 更新数据库 ---*/
    DeviceObjc *objc = [[DeviceObjc alloc] init];
    objc.name = nameObject.detailStr;
    objc.type = (int)bleSDK.mBleEntityM.mType;
    objc.uuid = bleSDK.mBleUUID;
    objc.mProtocolType = bleSDK.mBleEntityM.mProtocolType;
    [[SqliteManager sharedInstance] updateDeviceByObjc:objc];
    
    /*--- 暂停广播包回连操作 ---*/
    [JL_Tools post:kUI_JL_BLE_SCAN_CLOSE Object:nil];
    
    /*--- 跟新SDK本地设备列表 ---*/
    [bleSDK.mBleMultiple updateHistoryRename:objc.name withUuid:objc.uuid];
    [[JLUI_Cache sharedInstance] setRenameUUID:objc.uuid];
    /*--- 记录目标名称：设备重启回连后，历史缓存里可能仍是旧名，
          需要在回连成功时用这里的目标名称做一次兜底刷新 ---*/
    [[JLUI_Cache sharedInstance] setRenameName:objc.name];
    
    kJLLog(JLLOG_DEBUG,@"重启设备（改名）");
    [bleSDK.mBleEntityM.mCmdManager.mOTAManager cmdRebootForceDevice];
}

//MARK: - 通透降噪更多

-(void)headSetDenoiseMore:(JLModel_ANC *)deviceModelAnc{
    if(deviceModelAnc.mAncMode == JL_AncMode_Normal){
        [DFUITools showText:kJL_TXT("normal_model_cannot_entry") onView:self.view delay:1.0];
        return;
    }
    DenoiseVC *vc = [[DenoiseVC alloc] init];
    vc.modalPresentationStyle = UIModalPresentationFullScreen;
    vc.model_ANC = deviceModelAnc;
    kJLLog(JLLOG_DEBUG,@"DenoiseVC:left:%d,right:%d",deviceModelAnc.mAncCurrent_L,deviceModelAnc.mAncCurrent_R);
    [self presentViewController:vc animated:YES completion:nil];
}


@end
