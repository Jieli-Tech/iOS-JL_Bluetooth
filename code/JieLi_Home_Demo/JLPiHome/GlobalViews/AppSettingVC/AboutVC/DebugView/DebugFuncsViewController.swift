//
//  DebugFuncsViewController.swift
//  NewJieliZhiNeng
//
//  Copyright © 2026 www.zh-jieli.com. All rights reserved.
//
//  Modify by ClaudeCode Agent DeepSeek-V4-Pro Model on 2026/11/20.
//

import UIKit

class DebugFuncsViewController: DebugBasicViewController {

    override func viewDidLoad() {
        super.viewDidLoad()
        itemArray = ["share log", "customer command", "request EQ", "彩屏舱", "refresh product config"]
        navigationView.title = "Debug Helper"
        KvoManager.shared.startListen()
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        switch indexPath.row {
        case 0:
            let vc = JLShareLogViewController()
            navigationController?.pushViewController(vc, animated: true)
        case 1:
            let vc = CustomerCmdViewController()
            navigationController?.pushViewController(vc, animated: true)
        case 2:
            let eq = JL_RunSDK.sharedMe().mBleEntityM?.mCmdManager.mSystemEQ
                eq?.cmdGet({ status, model in })
            if let mBleEntityM = JL_RunSDK.sharedMe().mBleEntityM {
                let adv = JLDevicesAdv.advertData(toModel: mBleEntityM.mAdvData)
                adv?.logProperties()
            }
        case 3:
            let vc = ColorfulBoxVC()
            navigationController?.pushViewController(vc, animated: true)
        case 4:
            refreshProductConfig()
        default:
            break
        }
    }

    /// 手动刷新产品配置。SDK 内部仍会按 TTL/hash/退避策略决定是否真正联网。
    private func refreshProductConfig() {
        guard let entity = JL_RunSDK.sharedMe().mBleEntityM else { return }

        var uid = entity.mUID.trimmingCharacters(in: .whitespacesAndNewlines)
        var pid = entity.mPID.trimmingCharacters(in: .whitespacesAndNewlines)
        if uid.isEmpty || pid.isEmpty {
            // 设备未上报 UID/PID 时用样例值验证配置拉取链路
            uid = "004d"
            pid = "00e2"
        }

        let vidDec = String(UInt32(uid, radix: 16) ?? 0)
        let pidDec = String(UInt32(pid, radix: 16) ?? 0)

        entity.mCmdManager.cmdRequestDeviceImageVid(vidDec, pid: pidDec, itemArray: ["PRODUCT_MESSAGE"]) { [weak self] dict in
            let ok = dict?["PRODUCT_MESSAGE"] != nil
            let alert = UIAlertController(title: "Product Config",
                                          message: "vid=\(vidDec) pid=\(pidDec)\n\(ok ? "OK" : "nil")",
                                          preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            self?.present(alert, animated: true)
        }
    }
}
