//
//  UpgradeVC.swift
//  NewJieliZhiNeng
//
//  Created by EzioChan on 2020/5/19.
//  Copyright © 2020 杰理科技. All rights reserved.
//

import UIKit

class UpgradeVC: UIViewController {

    @objc var needUpgrade = false
    @objc weak var otaEntity: JL_EntityM?
    @objc var rootNumber: Int = 0

    private let headerView = UIView()
    private let titleLab = UILabel()
    private let backBtn = UIButton(type: .custom)
    private let upgradeTable = UITableView(frame: .zero, style: .plain)

    private var itemArray: [String] = []
    private var upgradeView: UpgradeTipsView?
    private var transportView: TransportView?
    private var finishView: FinishTipsView?
    private var tipsView: UTipsView?

    private var newVersion: String?
    private var shouldUp = false
    private var downloadUrl: String?
    private var savePath = ""
    private let fmgr = FileManager.default
    private var httpMgr: DFHttp?
    private var isDownload = false
    private var pRate: Float = 0
    private var isChecking = false
    private var isUpdateing = false

    private var bleSDK: JL_RunSDK!
    private var otaBleAddr: String?

    private var otaTimer: Timer?
    private var otaTimeout = 0

    override func viewDidLoad() {
        super.viewDidLoad()
        addNote()
        initData()
        initUI()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        JL_Tools.post(kUI_JL_BLE_SCAN_CLOSE, object: nil)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        JL_Tools.post(kUI_JL_BLE_SCAN_OPEN, object: nil)
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        JLUI_Cache.sharedInstance().otaUUID = nil

        transportView?.update(0.0, text: nil)
        transportView?.removeFromSuperview()
        transportView = nil

        tipsView?.removeFromSuperview()
        tipsView = nil

        finishView?.removeFromSuperview()
        finishView = nil

        removeNote()
    }

    // MARK: - Notification

    private func addNote() {
        JL_Tools.add(UIApplication.didEnterBackgroundNotification.rawValue,
                     action: #selector(noteEnterBackground),
                     own: self)
        JL_Tools.add(kUI_JL_DEVICE_CHANGE, action: #selector(noteDeviceChange(_:)), own: self)
        JL_Tools.add(kUI_JL_DEVICE_SHOW_OTA, action: #selector(notiEntityOta(_:)), own: self)
    }

    private func removeNote() {
        JL_Tools.remove(UIApplication.didEnterBackgroundNotification.rawValue, own: self)
        JL_Tools.remove(kUI_JL_DEVICE_CHANGE, own: self)
        JL_Tools.remove(kUI_JL_DEVICE_SHOW_OTA, own: self)
    }

    // MARK: - Init

    private func initData() {
        bleSDK = JL_RunSDK.sharedMe()
        JLUI_Cache.sharedInstance().otaUUID = otaEntity?.mUUID

        itemArray = [R.Language.lan("firmware_current_version"), R.Language.lan("firmware_update")]
        let document = NSSearchPathForDirectoriesInDomains(.documentDirectory, .userDomainMask, true).first ?? ""
        savePath = (document as NSString).appendingPathComponent("update.ufw")

        shouldUp = false
        isDownload = false
        pRate = 0.0
        isChecking = false
    }

    private func initUI() {
        view.backgroundColor = UIColor.eHex("#F7FBFD")

        let safeTop = UIApplication.shared.windows.first?.safeAreaInsets.top ?? 20

        headerView.backgroundColor = .white
        view.addSubview(headerView)
        headerView.snp.makeConstraints { make in
            make.top.left.right.equalToSuperview()
            make.height.equalTo(44 + safeTop)
        }

        backBtn.setImage(R.Image.img("Theme.bundle/icon_return"), for: .normal)
        backBtn.addTarget(self, action: #selector(backBtnAction), for: .touchUpInside)
        headerView.addSubview(backBtn)
        backBtn.snp.makeConstraints { make in
            make.left.bottom.equalToSuperview()
            make.width.equalTo(44)
            make.height.equalTo(41)
        }

        titleLab.text = R.Language.lan("firmware_update")
        titleLab.textColor = UIColor.eHex("#151515")
        titleLab.font = .boldSystemFont(ofSize: 17)
        titleLab.textAlignment = .center
        headerView.addSubview(titleLab)
        titleLab.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.bottom.equalToSuperview().inset(5)
            make.width.equalTo(181)
            make.height.equalTo(33)
        }

        upgradeTable.rowHeight = 55.0
        upgradeTable.backgroundColor = .clear
        upgradeTable.separatorColor = UIColor.eHex("#EEEEEE")
        upgradeTable.delegate = self
        upgradeTable.dataSource = self
        upgradeTable.register(UpgradeCell.self, forCellReuseIdentifier: "UpgradeCell")
        upgradeTable.tableFooterView = UIView()
        upgradeTable.allowsSelection = true
        upgradeTable.isScrollEnabled = false
        view.addSubview(upgradeTable)
        upgradeTable.snp.makeConstraints { make in
            make.top.equalTo(headerView.snp.bottom).offset(10)
            make.left.right.bottom.equalToSuperview()
        }

        upgradeView = UpgradeTipsView()

        transportView = TransportView()
        transportView?.alpha = 0.0

        finishView = FinishTipsView()
        finishView?.alpha = 0.0

        tipsView = UTipsView()
        tipsView?.delegate = self
        tipsView?.alpha = 0.0

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            guard let self = self else { return }
            if let view = self.transportView { self.view.addSubview(view) }
            if let view = self.finishView { self.view.addSubview(view) }
            if let view = self.tipsView { self.view.addSubview(view) }
        }

        finishView?.okBlock { [weak self] in
            guard let self = self else { return }
            self.shouldUp = false
            self.upgradeTable.reloadData()

            if !DebugSettingVC.isOTALocalTest() {
                try? self.fmgr.removeItem(atPath: self.savePath)
            }
            self.dismissByRootNumber()
        }
    }

    @objc private func backBtnAction() {
        httpMgr?.cancelTask()
        dismiss(animated: true)

        if !DebugSettingVC.isOTALocalTest() {
            try? fmgr.removeItem(atPath: savePath)
        }
    }

    private func dismissByRootNumber() {
        if rootNumber == 1 {
            dismiss(animated: true)
        }
        if rootNumber == 2 {
            presentingViewController?.presentingViewController?.dismiss(animated: true)
        }
    }

    // MARK: - Check version

    private func checkVersion() {
        guard let otaEntity = otaEntity else { return }

        if !DebugSettingVC.isOTALocalTest() {
            let model = otaEntity.mCmdManager.outputDeviceModel()
            if model.md5Type == .YES {
                /*---- OTA升级使用MD5校验 ----*/
                otaEntity.mCmdManager.cmdGetMD5_Result { [weak self] status, _, data in
                    guard let self = self else { return }
                    if status == .success {
                        let strMD5 = data.flatMap { String(data: $0, encoding: .utf8) } ?? ""
                        JLLogManager.logLevel(.DEBUG, content: "MD5 ----> \(strMD5)")
                        JLOTAFile().cmdGetKey(model.authKey, code: model.proCode, hash: strMD5) { result, version, url, explain in
                            self.updateWithOTAResult(result, version: version, url: url, explain: explain)
                        }
                    } else {
                        DFUITools.showText_1(R.Language.lan("md5_verify_error"), on: self.view, delay: 1.0)
                        self.isChecking = false
                        self.upgradeTable.reloadData()
                    }
                }
            } else {
                /*--- 传统OTA升级 ---*/
                let key = otaAuthKey(otaEntity, model: model)
                JLOTAFile().cmdGetKey(key.authKey, code: key.proCode) { [weak self] result, version, url, explain in
                    self?.updateWithOTAResult(result, version: version, url: url, explain: explain)
                }
            }
        } else {
            // 本地测试：直接使用 Document/update.ufw
            shouldUp = true
            let document = NSSearchPathForDirectoriesInDomains(.documentDirectory, .userDomainMask, true).first ?? ""
            savePath = (document as NSString).appendingPathComponent("update.ufw")

            upgradeView?.initWithNews("Max", tips: R.Language.lan("Unlimited upgrades are available, but you must first name the upgrade file update.ufw, pass it through the sandbox, and save it to the Document/ directory."))
            if let upgradeView = upgradeView { view.addSubview(upgradeView) }
        }
    }

    private func otaAuthKey(_ entity: JL_EntityM, model: JLModel_Device) -> (authKey: String, proCode: String) {
        if model.authKey.isEmpty || model.proCode.isEmpty {
            if !entity.mUUID.isEmpty {
                let m1: DeviceModel? = SqliteManager.sharedInstance().checkoutDeviceModel(by: entity.mUUID)
                return (m1?.authKey ?? "", m1?.proCode ?? "")
            }
            return ("", "")
        }
        return (model.authKey, model.proCode)
    }

    private func updateWithOTAResult(_ result: JL_OTAUrlResult,
                                     version: String?,
                                     url: String?,
                                     explain: String?) {
        if result == .downloadFail {
            DFUITools.showText_1(R.Language.lan("network_exception"), on: view, delay: 1.0)
            isChecking = false
            pRate = 0
            try? fmgr.removeItem(atPath: savePath)
            upgradeTable.reloadData()
            return
        }

        if result == .fail {
            DFUITools.showText_1(R.Language.lan("network_err_tips"), on: view, delay: 1.0)
            isChecking = false
            upgradeTable.reloadData()
            return
        }

        newVersion = version
        JLLogManager.logLevel(.DEBUG, content: "---> 服务器 Version:\(version ?? "")")

        let currentFireCode = otaEntity?.mCmdManager.outputDeviceModel().versionFirmware ?? ""
        JLLogManager.logLevel(.DEBUG, content: "---> 固件 Version:\(currentFireCode)")

        /**版本校对*/
        if DeviceInfoTools.shouldUpdate(version ?? "", local: currentFireCode) {
            if !DebugSettingVC.isOTALocalTest() {
                try? fmgr.removeItem(atPath: savePath)
            }
            //有新版本
            shouldUp = true
            downloadUrl = url
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                self.upgradeView?.initWithNews(version ?? "", tips: explain ?? "")
                if let upgradeView = self.upgradeView { self.view.addSubview(upgradeView) }
            }
        } else {
            shouldUp = false
            DFUITools.showText_1(R.Language.lan("no_new_version"), on: view, delay: 1.0)
        }
        isChecking = false
        upgradeTable.reloadData()
    }

    // MARK: - HTTP download

    private func startDownload() {
        isDownload = true
        if !DebugSettingVC.isOTALocalTest() {
            let dict: [AnyHashable: Any] = ["URL": downloadUrl ?? "", "PATH": savePath]
            try? fmgr.removeItem(atPath: savePath)
            upgradeTable.reloadData()
            httpMgr = nil
            let mgr = DFHttp()
            mgr.delegate = self
            mgr.down(dict)
            httpMgr = mgr
        } else {
            pRate = 1.0
            isDownload = false
            upgradeTable.reloadData()
            //已经存在，就开始固件升级
            upgradeAction()
            pRate = 0
        }
    }

    // MARK: - Upgrade

    /// 开始升级
    private func upgradeAction() {
        guard let otaEntity = otaEntity else { return }
        otaEntity.setGameMode(false, mtu: 0, delay: 0)

        guard let data = try? Data(contentsOf: URL(fileURLWithPath: savePath)), !data.isEmpty else {
            failedWithAction(R.Language.lan("ota_upgrade_data_nil"))
            return
        }
        transportView?.update(0.0, text: R.Language.lan("upgrade_progress_update"))
        transportView?.alpha = 1.0
        tipsView?.alpha = 0.0
        tipsView?.index = -1
        otaTimeCheck() // 增加超时检测

        isUpdateing = true
        JLLogManager.logLevel(.DEBUG, content: "----> OTA Upgrade Action..")

        otaEntity.mCmdManager.mOTAManager.cmdOTAData(data) { [weak self] result, progress in
            guard let self = self else { return }
            switch result {
            case .success:
                self.transportView?.update(1.0, text: nil)
                self.transportView?.alpha = 0.0
                JLUI_Cache.sharedInstance().otaUUID = nil
                self.upgradeFinish()

            case .fail:
                self.failedWithAction(R.Language.lan("upgrade_failed"))
            case .dataIsNull:
                self.failedWithAction(R.Language.lan("ota_upgrade_data_nil"))
            case .commandFail:
                self.failedWithAction(R.Language.lan("ota_upgrade_cmd_failed"))
            case .seekFail:
                self.failedWithAction(R.Language.lan("ota_upgrade_offset_failed"))
            case .infoFail:
                self.failedWithAction(R.Language.lan("ota_upgrade_info_failed"))
            case .lowPower:
                self.failedWithAction(R.Language.lan("ota_upgrade_battery_failed"))
            case .enterFail:
                self.failedWithAction(R.Language.lan("ota_upgrade_cannot_failed"))
            case .unknown:
                self.failedWithAction(R.Language.lan("ota_upgrade_unknow_failed"))
            case .failSameVersion:
                self.failedWithAction(R.Language.lan("is_same_version"))
            case .failTWSDisconnect:
                self.failedWithAction(R.Language.lan("tws_isnot_connected"))
            case .failNotInBin:
                self.failedWithAction(R.Language.lan("tws_isnot_online"))

            case .preparing:
                self.transportView?.update(progress, text: "检验文件")
                self.otaTimeCheck()
            case .upgrading:
                self.transportView?.update(progress, text: R.Language.lan("upgrade_progress_update"))
                self.otaTimeCheck()
            case .prepared:
                self.otaTimeCheck()

            case .reconnect:
                self.otaTimeCheck()
                JLLogManager.logLevel(.DEBUG, content: "---> OTA正在回连设备... \(self.otaEntity?.mItem ?? "")")
                guard let entity = self.otaEntity else { return }
                self.bleSDK.connectEntity(entity) { [weak self] status in
                    if status != .paired {
                        self?.failedWithAction(R.Language.lan("ota_timeout"))
                    }
                }

            case .reconnectWithMacAddr:
                self.otaTimeCheck()
                let model = self.otaEntity?.mCmdManager.outputDeviceModel()
                JLLogManager.logLevel(.DEBUG, content: "---> OTA正在回连设备2... \(model?.bleAddr ?? "")")
                self.otaBleAddr = model?.bleAddr
                self.bleSDK.mBleMultiple.connectEntity(forMac: model?.bleAddr ?? "") { [weak self] status in
                    if status != .paired {
                        self?.failedWithAction(R.Language.lan("ota_timeout"))
                    }
                }

            case .reboot:
                self.otaEntity?.mCmdManager.mOTAManager.cmdRebootForceDevice()

            default:
                break
            }
        }
    }

    private func upgradeFinish() {
        if !DebugSettingVC.isOTALocalTest() {
            try? fmgr.removeItem(atPath: savePath)
        }
        isUpdateing = false
        transportView?.alpha = 0.0
        tipsView?.alpha = 0.0
        finishView?.alpha = 1.0

        otaTimeClose() // 关闭超时检测
    }

    private func failedWithAction(_ txt: String) {
        if !DebugSettingVC.isOTALocalTest() {
            try? fmgr.removeItem(atPath: savePath)
        }
        transportView?.update(0.0, text: nil)
        transportView?.alpha = 0.0

        tipsView?.tipsLab.text = txt
        tipsView?.alpha = 1.0

        finishView?.alpha = 0.0

        otaTimeClose() // 关闭超时检测
    }

    // MARK: - OTA timeout

    private func otaTimeCheck() {
        otaTimeout = 0
        if otaTimer == nil {
            otaTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
                self?.otaTimeAdd()
            }
        }
    }

    private func otaTimeClose() {
        otaTimer?.invalidate()
        otaTimer = nil
        otaTimeout = 0
    }

    private func otaTimeAdd() {
        otaTimeout += 1
        if otaTimeout == 17 {
            otaTimeClose()
            failedWithAction(R.Language.lan("ota_timeout"))
            JLLogManager.logLevel(.DEBUG, content: "OTA ---> 超时了！！！")

            if !DebugSettingVC.isOTALocalTest() {
                try? fmgr.removeItem(atPath: savePath)
            }
        }
    }

    // MARK: - Notification handlers

    @objc private func notiEntityOta(_ note: Notification) {
        otaEntity = note.object as? JL_EntityM
    }

    @objc private func noteDeviceChange(_ note: Notification) {
        let raw = note.object as? UInt8 ?? 0
        guard let type = JLDeviceChangeType(rawValue: raw) else { return }

        if type == .somethingConnected {
            if let otaUuid = JLUI_Cache.sharedInstance().otaUUID, !otaUuid.isEmpty {
                let uuidType = JL_RunSDK.getStatusUUID(otaUuid)
                if uuidType == .needOTA {
                    //重连后继续升级
                    JLLogManager.logLevel(.DEBUG, content: "---> OTA成功回连设备:\(otaEntity?.mItem ?? "")")
                    upgradeAction()
                    return
                }

                if otaBleAddr != nil {
                    //重连后继续升级
                    JLLogManager.logLevel(.DEBUG, content: "---> OTA成功回连设备2:\(otaEntity?.mItem ?? "")")
                    upgradeAction()
                    otaBleAddr = nil
                    return
                }
            }
        }
        if type == .connectedOffline {
            if let otaUuid = JLUI_Cache.sharedInstance().otaUUID, !otaUuid.isEmpty {
                let uuidType = JL_RunSDK.getStatusUUID(otaUuid)
                if uuidType == .disconnected && isUpdateing == false {
                    dismissByRootNumber()
                }
            }
        }
        if type == .inUseOffline {
            if isUpdateing == false {
                dismissByRootNumber()
            }
        }
        if type == .bleOFF {
            failedWithAction(R.Language.lan("请勿关闭蓝牙，升级失败！"))
            otaTimeClose()
        }
    }

    /// 退到后台
    @objc private func noteEnterBackground(_ note: Notification) {
        guard isUpdateing else { return }

        //命令退出OTA
        otaEntity?.mCmdManager.mOTAManager.cmdOTACancelResult(nil)

        JL_Tools.delay(1.0, task: { [weak self] in
            guard let self = self, let otaEntity = self.otaEntity else { return }
            JLUI_Cache.sharedInstance().otaUUID = nil

            JLLogManager.logLevel(.DEBUG, content: "---> OTA 用户异常操作，断开BLE.")
            self.bleSDK.mBleMultiple.disconnectEntity(otaEntity) { status in
                if status == .disconnectOk {
                    JL_Tools.mainTask {
                        DFUITools.showText(R.Language.lan("device_is_disconected"), on: self.view, delay: 1.0)
                    }
                }
            }
        })
        failedWithAction(R.Language.lan("user_op_error_failed"))
        otaTimeClose()
    }

    // MARK: - Music pause

    private func pauseLineinAndMusic() {
        guard let model = otaEntity?.mCmdManager.outputDeviceModel() else { return }
        if model.currentFunc == .MUSIC {
            // JL_FCmdMusicPP = 0x01, JL_MusicStatusPause = 0x00
            otaEntity?.mCmdManager.cmdFunction(.MUSIC, command: 0x01, extend: 0x00, result: nil)
        }
        if model.currentFunc == .LINEIN {
            // JL_LineInStatusPause = 0x00
            otaEntity?.mCmdManager.cmdFunction(.LINEIN, command: 0x03, extend: 0x00, result: nil)
        }
    }
}

// MARK: - UITableViewDelegate / UITableViewDataSource

extension UpgradeVC: UITableViewDelegate, UITableViewDataSource {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return itemArray.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "UpgradeCell", for: indexPath) as! UpgradeCell
        cell.nameLab.text = itemArray[indexPath.row]
        cell.index = indexPath.row
        cell.delegate = self

        if indexPath.row == 1 {
            cell.progress.setProgress(pRate, animated: false)
            cell.presentLab.text = String(format: "%.0f%%", pRate * 100)

            if isDownload {
                cell.progress.isHidden = false
                cell.presentLab.isHidden = false
                cell.downloadBtn.isHidden = true
            } else {
                cell.progress.isHidden = true
                cell.presentLab.isHidden = true
                cell.downloadBtn.isHidden = false
            }
            if shouldUp {
                if !isDownload {
                    cell.downloadBtn.isHidden = false
                }
                cell.downloadBtn.setTitle(R.Language.lan("upgrade_tips"), for: .normal)
                cell.lastVersionLab.isHidden = true
                cell.checkBtn.isHidden = true
            }
            if fmgr.fileExists(atPath: savePath) {
                cell.lastVersionLab.isHidden = true
                cell.downloadBtn.setTitle(R.Language.lan("upgrade_tips"), for: .normal)
            } else {
                if shouldUp == false {
                    cell.lastVersionLab.isHidden = true
                    cell.progress.isHidden = true
                    cell.downloadBtn.isHidden = true
                    cell.presentLab.isHidden = true
                    cell.checkBtn.isHidden = false
                }
            }

            if isChecking {
                cell.checkingView.startAnimating()
                cell.checkingView.isHidden = false
            } else {
                cell.checkingView.isHidden = true
                cell.checkingView.stopAnimating()
            }

        } else if indexPath.row == 0 {
            cell.checkingView.isHidden = true
            cell.progress.isHidden = true
            cell.downloadBtn.isHidden = true
            cell.presentLab.isHidden = true
            cell.lastVersionLab.isHidden = false
            cell.checkBtn.isHidden = true

            let versionFirmware = otaEntity?.mCmdManager.outputDeviceModel().versionFirmware ?? ""
            if versionFirmware.isEmpty {
                cell.lastVersionLab.text = ""
            } else {
                cell.lastVersionLab.text = "v\(versionFirmware)"
            }
        }
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
    }
}

// MARK: - UpgradeCellDelegate

extension UpgradeVC: UpgradeCellDelegate {

    func upgradeCellDidTouch(_ index: Int) {
        /*--- 关闭网络电台 ---*/
        (NetworkPlayer.sharedMe() as? NetworkPlayer)?.didStop()
        DFAudioPlayer.didAllPause()
        pauseLineinAndMusic()

        if index == 1 {
            if fmgr.fileExists(atPath: savePath) {
                //已经存在，就开始固件升级
                upgradeAction()
            } else {
                //还没下载，那就去下载
                startDownload()
            }
        }
    }

    func checkUpdateCellDidTouch() {
        isChecking = true
        checkVersion()
        upgradeTable.reloadData()
    }
}

// MARK: - DFHttpDelegate

extension UpgradeVC: DFHttpDelegate {

    func http(_ http: DFHttp!, didFail error: Error!) {
        isDownload = false
        if !DebugSettingVC.isOTALocalTest() {
            try? fmgr.removeItem(atPath: savePath)
        }
        upgradeTable.reloadData()
        DFUITools.showText(R.Language.lan("network_exception"), on: view, delay: 2.0)
        pRate = 0
    }

    func http(_ http: DFHttp!, progress rate: Float) {
        pRate = rate
        upgradeTable.reloadData()
    }

    func http(_ http: DFHttp!, didSuccess path: String!) {
        isDownload = false
        upgradeTable.reloadData()
        //已经存在，就开始固件升级
        upgradeAction()
        pRate = 0
    }
}

// MARK: - UTipsViewDelegate

extension UpgradeVC: UTipsViewDelegate {

    func utipsOkWithIndex(_ index: Int) {
        tipsView?.alpha = 0.0

        isUpdateing = false
        upgradeTable.reloadData()

        if index == -1 {
            dismissByRootNumber()
        }
    }
}
