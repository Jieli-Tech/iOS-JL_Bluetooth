//
//  AppAboutVC.swift
//  NewJieliZhiNeng
//
//  Created by EzioChan on 2026/3/30.
//  Copyright © 2026 杰理科技. All rights reserved.
//
//  Modify by ClaudeCode Agent DeepSeek-V4-Pro Model on 2026/12/28.
//

import UIKit
import SnapKit

@objcMembers
class AppAboutVC: BaseViewController, UITableViewDelegate, UITableViewDataSource {

    private var topImv: UIImageView!
    private var backBtn: UIButton!
    private var titleName: UILabel!
    private var subTitleView: UIView!

    private var currentVerUIView: UIView!
    private var aboutTableView: UITableView!
    private var tableHeightConstraint: Constraint?
    private var itemArray: [String] = []

    // 快速连续点击 10 下开启调试入口
    private var rapidTapCount = 0
    private var lastTapDate: Date?
    private let rapidTapMaxInterval: TimeInterval = 0.8
    private let rapidTapRequiredCount = 10
    private let debugEntryTitle = "调试设置"

    override func viewDidLoad() {
        super.viewDidLoad()
        addNote()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // 从调试设置页关闭入口后返回，及时刷新列表
        refreshItems()
    }

    override func initUI() {
        super.initUI()

        self.navigationView.titleLab.text = R.Language.lan("about")
        self.view.backgroundColor = UIColor(red: 248/255.0, green: 250/255.0, blue: 252/255.0, alpha: 1.0)

        // 顶部图标
        topImv = UIImageView()
        topImv.image = UIImage(named: "Theme.bundle/logo_1")
        topImv.contentMode = .scaleAspectFill
        self.view.addSubview(topImv)

        topImv.snp.makeConstraints { make in
            make.top.equalTo(self.view).offset(180)
            make.centerX.equalTo(self.view)
            make.width.height.equalTo(118)
        }

        // 快速连续点击 10 下开启调试入口（不拦截页面的正常点击）
        let tap = UITapGestureRecognizer(target: self, action: #selector(rapidTapAction(_:)))
        tap.cancelsTouchesInView = false
        self.view.addGestureRecognizer(tap)

        aboutTableView = UITableView()
        aboutTableView.delegate = self
        aboutTableView.dataSource = self
        aboutTableView.isScrollEnabled = false
        aboutTableView.tag = 0
        aboutTableView.rowHeight = 55
        aboutTableView.separatorColor = UIColor(red: 238/255.0, green: 238/255.0, blue: 238/255.0, alpha: 1.0)
        self.view.addSubview(aboutTableView)

        aboutTableView.snp.makeConstraints { make in
            make.top.equalTo(topImv.snp.bottom).offset(80)
            make.left.right.equalTo(self.view)
            tableHeightConstraint = make.height.equalTo(55 * 3).constraint
        }

        refreshItems()
    }

    /// 刷新关于页选项；开启调试入口后在“隐私政策”下方追加“调试设置”
    private func refreshItems() {
        var tmpArray = [R.Language.lan("firmware_current_version"), R.Language.lan("user_agreement"), R.Language.lan("privacy_policy_name")]
        if DebugSettingVC.isDebugEntryEnabled() {
            tmpArray.append(debugEntryTitle)
        }
        // 内容未变化时不 reloadData，避免进出页面反复重建 cell
        guard tmpArray != itemArray else { return }
        itemArray = tmpArray
        tableHeightConstraint?.update(offset: 55 * itemArray.count)
        aboutTableView?.reloadData()
    }

    // MARK: - rapid tap
    @objc func rapidTapAction(_ gesture: UITapGestureRecognizer) {
        let now = Date()
        if let last = lastTapDate, now.timeIntervalSince(last) > rapidTapMaxInterval {
            rapidTapCount = 0
        }
        lastTapDate = now
        rapidTapCount += 1
        guard rapidTapCount >= rapidTapRequiredCount else { return }
        rapidTapCount = 0
        lastTapDate = nil
        DebugSettingVC.setDebugEntryEnabled(true)
        refreshItems()
        view.makeToast("调试入口已开启", position: .center)
    }
    
    // MARK: - tableview delegate
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return itemArray.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let IDCell = "lcell"
        let cell = tableView.dequeueReusableCell(withIdentifier: IDCell)
            ?? UITableViewCell(style: .default, reuseIdentifier: IDCell)

        cell.contentView.backgroundColor = UIColor.white

        cell.textLabel?.text = itemArray[indexPath.row]
        cell.textLabel?.font = UIFont(name: "PingFang SC", size: 14)
        cell.textLabel?.textColor = UIColor(red: 36/255.0, green: 36/255.0, blue: 36/255.0, alpha: 1.0)

        if #available(iOS 12.0, *) {
            if self.traitCollection.userInterfaceStyle == .dark {
                cell.textLabel?.alpha = 0.7
            } else {
                cell.textLabel?.alpha = 1.0
            }
        } else {
            cell.textLabel?.alpha = 1.0
        }

        // cell 复用时不重复添加子 view，版本号与箭头常驻后按行显隐
        let versionLabel = versionLabel(in: cell)
        let arrowBtn = nextArrowView(in: cell)
        let isVersionRow = indexPath.row == 0
        versionLabel.isHidden = !isVersionRow
        arrowBtn.isHidden = isVersionRow

        if isVersionRow {
            if let infoDic = Bundle.main.infoDictionary, let appVersion = infoDic["CFBundleShortVersionString"] as? String {
                let attributes: [NSAttributedString.Key: Any] = [
                    .font: UIFont(name: "PingFang SC", size: 14) ?? UIFont.systemFont(ofSize: 14),
                    .foregroundColor: UIColor(red: 152/255.0, green: 152/255.0, blue: 152/255.0, alpha: 1.0)
                ]
                versionLabel.attributedText = NSAttributedString(string: appVersion, attributes: attributes)
            }
        }
        return cell
    }

    private func versionLabel(in cell: UITableViewCell) -> UILabel {
        if let label = cell.contentView.viewWithTag(1000) as? UILabel {
            return label
        }
        let label = UILabel()
        label.tag = 1000
        label.numberOfLines = 0
        cell.contentView.addSubview(label)
        label.snp.makeConstraints { make in
            make.right.equalTo(cell.contentView).offset(-14.5)
            make.centerY.equalTo(cell.contentView)
        }
        return label
    }

    private func nextArrowView(in cell: UITableViewCell) -> UIButton {
        if let btn = cell.contentView.viewWithTag(1001) as? UIButton {
            return btn
        }
        let btn = UIButton()
        btn.tag = 1001
        btn.isUserInteractionEnabled = false
        btn.setImage(UIImage(named: "Theme.bundle/icon_app_settings_next"), for: .normal)
        cell.contentView.addSubview(btn)
        btn.snp.makeConstraints { make in
            make.right.equalTo(cell.contentView).offset(-14.5)
            make.centerY.equalTo(cell.contentView)
            make.width.equalTo(24.5)
            make.height.equalTo(11)
        }
        return btn
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if indexPath.row == 1 {
            let vc = UserProfileVC()
            self.navigationController?.pushViewController(vc, animated: true)
        }
        if indexPath.row == 2 {
            let vc = PrivacyPolicyVC()
            self.navigationController?.pushViewController(vc, animated: true)
        }
        if indexPath.row == 3 && itemArray[indexPath.row] == debugEntryTitle {
            let vc = DebugSettingVC()
            self.navigationController?.pushViewController(vc, animated: true)
        }
    }
    
    @objc func noteDeviceChange(_ note: Notification) {
        if let typeValue = note.object as? Int, typeValue == 1 { // JLDeviceChangeTypeInUseOffline = 1
            self.navigationController?.popToRootViewController(animated: true)
        }
    }
    
    func addNote() {
        JL_Tools.add(kUI_JL_DEVICE_CHANGE, action: #selector(noteDeviceChange(_:)), own: self)
    }
    
    deinit {
        JL_Tools.remove(nil, own: self)
    }
}
