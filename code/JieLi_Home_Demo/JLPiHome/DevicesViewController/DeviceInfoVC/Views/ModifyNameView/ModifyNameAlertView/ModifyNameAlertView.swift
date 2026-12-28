//
//  ModifyNameAlertView.swift
//  JL_PiHome
//
//  改名后「是否立即生效」确认弹窗（Swift 版）
//
//  替换原先 Objective-C 的 MofifyNameAlert：
//  旧实现 426 行，中英文分支各写一遍布局与文案，且英文/日文场景把文案硬编码在代码里；
//  这里改为统一的本地化取值 + SnapKit 自适应布局，遮罩与 RenameAlertView 保持一致（0.6 黑色）。
//

import UIKit
import SnapKit

/// 弹窗业务类型
enum ModifyNameAlertType: Int {
    /// 修改设备名称：提示需重启生效，并提供「立即生效」/「下次开机生效」
    case deviceName = 0
    /// ADV 设置同步后需要主机操作的行为
    case advSync = 1
    /// 忽略设备
    case ignoreDevice = 2
}

@objcMembers
class ModifyNameAlertView: UIView {

    // MARK: - 对外属性

    /// 业务类型：0 改名、1 ADV 设置同步、2 忽略设备
    var funType: Int = 0 {
        didSet { updateAlertInfo() }
    }

    /// 点击「立即生效 / 确定 / 忽略」的回调
    var confirmCallback: ((_ window: ModifyNameAlertView) -> Void)?

    /// 点击「下次开机生效 / 取消」的回调（不设置时仅关闭弹窗）
    var cancelCallback: ((_ window: ModifyNameAlertView) -> Void)?

    // MARK: - 子控件

    private let dimView = UIView()
    private let centerView = UIView()
    private let titleLab = UILabel()
    private let tipFirstLab = UILabel()
    private let tipSecondLab = UILabel()
    private let tipThirdLab = UILabel()
    private let separatorH = UIView()
    private let separatorV = UIView()
    private let cancelBtn = UIButton(type: .custom)
    private let confirmBtn = UIButton(type: .custom)
    private let tipStack = UIStackView()

    // MARK: - 初始化

    override init(frame: CGRect) {
        super.init(frame: frame)
        initUI()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        initUI()
    }

    // MARK: - UI

    private func initUI() {
        backgroundColor = .clear

        /*--- 遮罩：与 RenameAlertView 一致，0.6 黑色 ---*/
        dimView.backgroundColor = UIColor(red: 0, green: 0, blue: 0, alpha: 0.6)
        dimView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(cancelTapped)))
        addSubview(dimView)

        centerView.backgroundColor = dynamicColor(
            light: .white,
            dark: UIColor(red: 60 / 255.0, green: 61 / 255.0, blue: 74 / 255.0, alpha: 1)
        )
        centerView.layer.cornerRadius = 5
        centerView.layer.masksToBounds = true
        addSubview(centerView)

        titleLab.text = LanguageCls.localizableTxt("tips_1")
        titleLab.font = UIFont(name: "PingFang SC", size: 15)
            ?? UIFont.systemFont(ofSize: 15)
        titleLab.textColor = dynamicColor(
            light: UIColor(red: 36 / 255.0, green: 36 / 255.0, blue: 36 / 255.0, alpha: 1),
            dark: UIColor(red: 1, green: 1, blue: 1, alpha: 0.7)
        )
        titleLab.textAlignment = .center
        centerView.addSubview(titleLab)

        configureTipLabel(tipFirstLab, fontSize: 14)
        configureTipLabel(tipSecondLab, fontSize: 14)
        configureTipLabel(tipThirdLab, fontSize: 12)

        tipStack.axis = .vertical
        tipStack.alignment = .fill
        tipStack.spacing = 2
        tipStack.addArrangedSubview(tipFirstLab)
        tipStack.addArrangedSubview(tipSecondLab)
        tipStack.addArrangedSubview(tipThirdLab)
        centerView.addSubview(tipStack)

        let lineColor = UIColor(red: 221 / 255.0, green: 221 / 255.0, blue: 221 / 255.0, alpha: 1)
        separatorH.backgroundColor = lineColor
        separatorV.backgroundColor = lineColor
        centerView.addSubview(separatorH)
        centerView.addSubview(separatorV)

        cancelBtn.setTitleColor(
            UIColor(red: 152 / 255.0, green: 152 / 255.0, blue: 152 / 255.0, alpha: 1),
            for: .normal
        )
        cancelBtn.titleLabel?.font = UIFont(name: "PingFang SC", size: 14)
            ?? UIFont.systemFont(ofSize: 14)
        cancelBtn.titleLabel?.adjustsFontSizeToFitWidth = true
        cancelBtn.titleLabel?.minimumScaleFactor = 0.5
        cancelBtn.addTarget(self, action: #selector(cancelTapped), for: .touchUpInside)
        centerView.addSubview(cancelBtn)

        confirmBtn.setTitleColor(btnAccentColor, for: .normal)
        confirmBtn.titleLabel?.font = UIFont(name: "PingFang SC", size: 14)
            ?? UIFont.systemFont(ofSize: 14)
        confirmBtn.titleLabel?.adjustsFontSizeToFitWidth = true
        confirmBtn.titleLabel?.minimumScaleFactor = 0.5
        confirmBtn.addTarget(self, action: #selector(confirmTapped), for: .touchUpInside)
        centerView.addSubview(confirmBtn)

        layoutSubviewsManually()
        updateAlertInfo()
    }

    private func configureTipLabel(_ label: UILabel, fontSize: CGFloat) {
        label.numberOfLines = 0
        label.textAlignment = .center
        label.font = UIFont(name: "PingFang SC", size: fontSize)
            ?? UIFont.systemFont(ofSize: fontSize)
    }

    private func layoutSubviewsManually() {
        dimView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        centerView.snp.makeConstraints { make in
            make.left.right.equalToSuperview().inset(46)
            make.centerY.equalToSuperview().offset(-40)
        }

        titleLab.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(19)
            make.left.right.equalToSuperview().inset(12)
            make.height.equalTo(20)
        }

        tipStack.snp.makeConstraints { make in
            make.top.equalTo(titleLab.snp.bottom).offset(16)
            make.left.equalToSuperview().offset(20)
            make.right.equalToSuperview().offset(-20)
            make.bottom.equalTo(separatorH.snp.top).offset(-14)
        }

        separatorH.snp.makeConstraints { make in
            make.left.right.equalToSuperview()
            make.height.equalTo(0.5)
            make.bottom.equalTo(cancelBtn.snp.top)
        }

        cancelBtn.snp.makeConstraints { make in
            make.left.bottom.equalToSuperview()
            make.height.equalTo(44)
        }

        separatorV.snp.makeConstraints { make in
            make.bottom.equalToSuperview()
            make.height.equalTo(44)
            make.width.equalTo(0.5)
            make.left.equalTo(cancelBtn.snp.right)
        }

        confirmBtn.snp.makeConstraints { make in
            make.right.bottom.equalToSuperview()
            make.height.equalTo(44)
            make.left.equalTo(separatorV.snp.right)
            make.width.equalTo(cancelBtn.snp.width)
        }
    }

    // MARK: - 内容刷新

    /// 按业务类型刷新文案。
    /// 旧实现按中英文各写一套布局并硬编码英文字符串，这里统一走本地化，三种语言一致。
    func updateAlertInfo() {
        guard let alertType = ModifyNameAlertType(rawValue: funType) else { return }

        switch alertType {
        case .deviceName:
            tipFirstLab.text = ""
            tipSecondLab.text = LanguageCls.localizableTxt("device_name_change_tips")
            tipThirdLab.text = LanguageCls.localizableTxt("modify_dev_name_tips")
            tipSecondLab.isHidden = false
            tipThirdLab.isHidden = false
            cancelBtn.setTitle(LanguageCls.localizableTxt("not_immediately_effective"), for: .normal)
            confirmBtn.setTitle(LanguageCls.localizableTxt("immediately_effective"), for: .normal)

        case .advSync:
            tipFirstLab.text = LanguageCls.localizableTxt("have_new_msg")
            tipSecondLab.text = LanguageCls.localizableTxt("device_name_change_tips")
            tipThirdLab.text = LanguageCls.localizableTxt("modify_dev_name_tips")
            tipSecondLab.isHidden = false
            tipThirdLab.isHidden = false
            cancelBtn.setTitle(LanguageCls.localizableTxt("not_immediately_effective"), for: .normal)
            confirmBtn.setTitle(LanguageCls.localizableTxt("immediately_effective"), for: .normal)

        case .ignoreDevice:
            tipFirstLab.text = LanguageCls.localizableTxt("remove_history_device_tips")
            tipSecondLab.isHidden = true
            tipThirdLab.isHidden = true
            cancelBtn.setTitle(LanguageCls.localizableTxt("jl_cancel"), for: .normal)
            confirmBtn.setTitle(LanguageCls.localizableTxt("confirm"), for: .normal)
        }

        applyTipColors()
    }

    private func applyTipColors() {
        tipFirstLab.textColor = dynamicColor(
            light: UIColor(red: 36 / 255.0, green: 36 / 255.0, blue: 36 / 255.0, alpha: 1),
            dark: UIColor(red: 1, green: 1, blue: 1, alpha: 0.4)
        )
        tipSecondLab.textColor = tipFirstLab.textColor
        tipThirdLab.textColor = dynamicColor(
            light: UIColor(red: 126 / 255.0, green: 126 / 255.0, blue: 126 / 255.0, alpha: 1),
            dark: UIColor(red: 1, green: 1, blue: 1, alpha: 0.4)
        )
    }

    // MARK: - 事件

    @objc private func cancelTapped() {
        if let cancel = cancelCallback {
            cancel(self)
        } else {
            removeFromSuperview()
        }
    }

    @objc private func confirmTapped() {
        confirmCallback?(self)
    }

    // MARK: - 工具

    /// 确认按钮强调色，对应 pch 中 kJL_UI_SERIES == 0 时的 kColor_0000
    private var btnAccentColor: UIColor { UIColor.eHex("#895EE9") }

    private func dynamicColor(light: UIColor, dark: UIColor) -> UIColor {
        if #available(iOS 13.0, *) {
            return UIColor { trait in
                trait.userInterfaceStyle == .light ? light : dark
            }
        }
        return light
    }
}
