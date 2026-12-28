//
//  RenameAlertView.swift
//  JL_PiHome
//
//  改名 / 通透增益弹窗（Swift 版）
//
//  替换原先 Objective-C 的 ReNameView：
//  旧实现用 UIToolbar + alpha 0.45 作为遮罩，弹窗与页面区分度不足，
//  这里改为 0.6 黑色遮罩，并保留原有三种业务类型与校验规则。
//

import UIKit
import SnapKit

/// 弹窗业务类型
enum RenameAlertType: Int {
    /// 修改设备名称
    case deviceName = 0
    /// 修改左耳通透增益值
    case leftGain = 1
    /// 修改右耳通透增益值
    case rightGain = 2
}

@objcMembers
class RenameAlertView: UIView, UITextFieldDelegate {

    // MARK: - 对外属性

    /// 业务类型：0 改名、1 左耳增益、2 右耳增益
    var type: Int = 0 {
        didSet { applyType() }
    }

    /// 名称最大字节数（UTF-8），改名默认 20
    var sizeLength: Int = 20

    /// 左耳增益上限
    var maxLeft: Int = 0

    /// 右耳增益上限
    var maxRight: Int = 0

    /// 初始输入内容
    var txfdStr: String?

    /// 标题（增益场景由外部直接覆盖）
    var titleText: String? {
        get { titleLab.text }
        set { titleLab.text = newValue }
    }

    /// 确认回调：window 传入 `self` 以兼容旧的按钮参数
    var confirmCallback: ((_ window: RenameAlertView, _ text: String) -> Void)?

    /// 左耳增益确认回调
    var leftCallback: ((_ window: RenameAlertView, _ text: String) -> Void)?

    /// 右耳增益确认回调
    var rightCallback: ((_ window: RenameAlertView, _ text: String) -> Void)?

    // MARK: - 子控件

    private let dimView = UIView()
    private let centerView = UIView()
    /// 标题（对外可读写，兼容旧调用方直接覆盖文案）
    let titleLab = UILabel()
    /// 输入框（对外可读写，兼容旧调用方直接赋值）
    let nameTxfd = UITextField()
    private let separatorH = UIView()
    private let separatorV = UIView()
    private let cancelBtn = UIButton(type: .custom)
    private let confirmBtn = UIButton(type: .custom)

    /// 内部统一使用 nameTxfd
    private var inputTF: UITextField { nameTxfd }

    /// 键盘弹出时的中心偏移
    private var centerYConstraint: Constraint?

    // MARK: - 初始化

    override init(frame: CGRect) {
        super.init(frame: frame)
        initUI()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        initUI()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - UI

    private func initUI() {
        backgroundColor = .clear

        /*--- 遮罩：0.6 黑色，确保弹窗与页面有明显区分 ---*/
        dimView.backgroundColor = UIColor(red: 0, green: 0, blue: 0, alpha: 0.6)
        let tap = UITapGestureRecognizer(target: self, action: #selector(dismissSelf))
        dimView.addGestureRecognizer(tap)
        addSubview(dimView)

        centerView.backgroundColor = dynamicColor(
            light: UIColor.white,
            dark: UIColor(red: 60 / 255.0, green: 61 / 255.0, blue: 74 / 255.0, alpha: 1)
        )
        centerView.layer.cornerRadius = 5
        centerView.layer.masksToBounds = true
        addSubview(centerView)

        titleLab.textAlignment = .center
        titleLab.font = UIFont(name: "PingFangSC-Medium", size: 15)
            ?? UIFont.systemFont(ofSize: 15, weight: .medium)
        titleLab.textColor = dynamicColor(
            light: UIColor(red: 67 / 255.0, green: 67 / 255.0, blue: 67 / 255.0, alpha: 1),
            dark: UIColor(red: 1, green: 1, blue: 1, alpha: 0.7)
        )
        centerView.addSubview(titleLab)

        inputTF.borderStyle = .roundedRect
        inputTF.font = UIFont(name: "PingFangSC-Regular", size: 14)
            ?? UIFont.systemFont(ofSize: 14)
        inputTF.textColor = dynamicColor(
            light: UIColor(red: 67 / 255.0, green: 67 / 255.0, blue: 67 / 255.0, alpha: 1),
            dark: UIColor(red: 1, green: 1, blue: 1, alpha: 0.4)
        )
        inputTF.backgroundColor = dynamicColor(
            light: UIColor.white,
            dark: UIColor(red: 60 / 255.0, green: 61 / 255.0, blue: 74 / 255.0, alpha: 1)
        )
        inputTF.returnKeyType = .done
        inputTF.delegate = self
        centerView.addSubview(inputTF)

        let lineColor = UIColor(red: 221 / 255.0, green: 221 / 255.0, blue: 221 / 255.0, alpha: 1)
        separatorH.backgroundColor = lineColor
        separatorV.backgroundColor = lineColor
        centerView.addSubview(separatorH)
        centerView.addSubview(separatorV)

        cancelBtn.setTitle(LanguageCls.localizableTxt("cancel_1"), for: .normal)
        cancelBtn.setTitleColor(
            UIColor(red: 152 / 255.0, green: 152 / 255.0, blue: 152 / 255.0, alpha: 1),
            for: .normal
        )
        cancelBtn.titleLabel?.font = UIFont(name: "PingFangSC-Medium", size: 14)
            ?? UIFont.systemFont(ofSize: 14, weight: .medium)
        cancelBtn.addTarget(self, action: #selector(dismissSelf), for: .touchUpInside)
        centerView.addSubview(cancelBtn)

        confirmBtn.setTitle(LanguageCls.localizableTxt("confirm_1"), for: .normal)
        confirmBtn.setTitleColor(
            UIColor(red: 68 / 255.0, green: 142 / 255.0, blue: 1, alpha: 1),
            for: .normal
        )
        confirmBtn.titleLabel?.font = UIFont(name: "PingFangSC-Medium", size: 14)
            ?? UIFont.systemFont(ofSize: 14, weight: .medium)
        confirmBtn.addTarget(self, action: #selector(confirmTapped), for: .touchUpInside)
        centerView.addSubview(confirmBtn)

        layoutSubviewsManually()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillChange(_:)),
            name: UIResponder.keyboardWillChangeFrameNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillHide),
            name: UIResponder.keyboardWillHideNotification,
            object: nil
        )

        applyType()
        if let text = txfdStr { inputTF.text = text }
    }

    private func layoutSubviewsManually() {
        dimView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        centerView.snp.makeConstraints { make in
            make.left.right.equalToSuperview().inset(46)
            make.height.equalTo(165)
            make.centerX.equalToSuperview()
            self.centerYConstraint = make.centerY.equalToSuperview().constraint
        }

        titleLab.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(19)
            make.centerX.equalToSuperview()
            make.height.equalTo(20)
        }

        inputTF.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(50)
            make.left.right.equalToSuperview().inset(22)
            make.height.equalTo(46)
        }

        separatorH.snp.makeConstraints { make in
            make.left.right.equalToSuperview()
            make.bottom.equalToSuperview().offset(-44)
            make.height.equalTo(0.5)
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

    // MARK: - 类型适配

    private func applyType() {
        guard let renameType = RenameAlertType(rawValue: type) else {
            inputTF.keyboardType = .default
            return
        }
        switch renameType {
        case .deviceName:
            titleLab.text = LanguageCls.localizableTxt("name2")
            inputTF.keyboardType = .default
        case .leftGain, .rightGain:
            // 增益场景的标题由调用方通过 titleText 覆盖
            inputTF.keyboardType = .numberPad
        }
    }

    // MARK: - 事件

    /// 供外部设置初始输入文字
    func setName(_ name: String) {
        inputTF.text = name
    }

    /// 点击遮罩关闭
    @objc private func dismissSelf() {
        inputTF.endEditing(true)
        removeFromSuperview()
    }

    @objc private func confirmTapped() {
        inputTF.endEditing(true)

        if type == RenameAlertType.deviceName.rawValue {
            guard let text = inputTF.text, text.count > 0 else {
                showTip("tip_empty_device_name")
                return
            }
            if text.utf8.count > sizeLength {
                showTip("tip_device_name_len_err")
                return
            }
            let currentName = JL_RunSDK.sharedMe().mBleEntityM?.mItem
            if text == currentName {
                showTip("tip_same_device_name")
                return
            }
            confirmCallback?(self, text)
            return
        }

        if type == RenameAlertType.leftGain.rawValue || type == RenameAlertType.rightGain.rawValue {
            let text = inputTF.text ?? ""
            guard let value = Int(text) else {
                showTip("outof_transparent_value")
                return
            }
            let limit = (type == RenameAlertType.leftGain.rawValue) ? maxLeft : maxRight
            if value > limit || value < 0 {
                showTip("outof_transparent_value")
                return
            }
            if type == RenameAlertType.leftGain.rawValue {
                leftCallback?(self, text)
            } else {
                rightCallback?(self, text)
            }
        }
    }

    private func showTip(_ key: String) {
        DFUITools.showText(LanguageCls.localizableTxt(key), on: self, delay: 1.0)
    }

    // MARK: - UITextFieldDelegate

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        confirmTapped()
        return true
    }

    // MARK: - 键盘适配

    @objc private func keyboardWillChange(_ note: Notification) {
        guard let info = note.userInfo,
              let frame = (info[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue
        else { return }

        let screenH = UIScreen.main.bounds.height
        let keyboardTop = frame.minY
        // 弹窗中心到屏幕中心的可用高度
        let safeBottom = screenH - keyboardTop
        guard safeBottom > 0 else { return }
        let offset = -(safeBottom - (screenH - 165) / 2 + 20)
        centerYConstraint?.update(offset: min(offset, -20))
    }

    @objc private func keyboardWillHide() {
        centerYConstraint?.update(offset: 0)
    }

    // MARK: - 工具

    private func dynamicColor(light: UIColor, dark: UIColor) -> UIColor {
        if #available(iOS 13.0, *) {
            return UIColor { trait in
                trait.userInterfaceStyle == .light ? light : dark
            }
        }
        return light
    }
}
