//
//  FaceToFaceTraBottomView.swift
//  NewJieliZhiNeng
//
//  Created by EzioChan on 2025/5/27.
//  Copyright © 2025 杰理科技. All rights reserved.
//
//  Modify by ClaudeCode Agent claude-haiku-5-5 Model on 2026/12/24.
//

import RxSwift
import RxCocoa
import UIKit


class FaceToFaceTraBottomView: BasicView {
    let languageBtn = UIButton()
    /// 空闲态：控制耳机开始录音
    let headPhonesCtrlBtn = UIButton()
    /// 录音态：停止录制（与 headPhonesCtrlBtn 同位置，隐藏互斥）
    let stopRecordBtn = UIButton()
    let spectogramView = SpectrogramView()
    let controlBtn = UIButton()
    private let bgView = UIView()
    private let lineView = UIView()
    /// 录音态“停止录制”按钮内的动效图标
    private let stopRecordIcon = UIImageView()
    private let stopRecordLab = UILabel()
    private let tipsLab = PaddingLabel()
    private var isRecordingValid = false
    private var lastActionTime: TimeInterval = 0
    /// 按住说话展开态：此时语言键与耳机控制键均隐藏
    private var isControlBtnExpanded = false
    /// 设备正在说话（录音）态
    private var isDeviceSpeaking = false

    override func initUI() {
        super.initUI()
        backgroundColor = .clear
        lineView.backgroundColor = .eHex("#EBEBEB")

        languageBtn.setImage(R.Image.img("icon_language"), for: .normal)
        languageBtn.setTitle(LanguageCls.localizableTxt("Language"), for: .normal)
        languageBtn.setTitleColor(.eHex("#000000", alpha: 0.8), for: .normal)
        languageBtn.titleLabel?.font = R.Font.medium(13)
        languageBtn.layoutButtonImageTopTitleBottom()
        languageBtn.alpha = 0.6

        controlBtn.setTitle(LanguageCls.localizableTxt("Press and hold to speak"), for: .normal)
        controlBtn.backgroundColor = .eHex("#7657EC", alpha: 0.08)
        controlBtn.setTitleColor(.eHex("#7657EC"), for: .normal)
        controlBtn.titleLabel?.font = R.Font.medium(13)
        controlBtn.layer.cornerRadius = 8
        controlBtn.layer.masksToBounds = true

        headPhonesCtrlBtn.setImage(R.Image.img("icon_headphone"), for: .normal)
        headPhonesCtrlBtn.setTitle(LanguageCls.localizableTxt("Control headphones"), for: .normal)
        headPhonesCtrlBtn.setTitleColor(.eHex("#000000", alpha: 0.8), for: .normal)
        headPhonesCtrlBtn.titleLabel?.font = R.Font.medium(13)
        headPhonesCtrlBtn.layoutButtonImageTopTitleBottom()

        /*--- 录音态停止按钮：独立控件，与耳机控制键同位置隐藏互斥 ---*/
        stopRecordBtn.backgroundColor = .clear
        stopRecordBtn.isHidden = true

        stopRecordIcon.contentMode = .scaleAspectFit

        stopRecordLab.text = LanguageCls.localizableTxt("Stop recording")
        stopRecordLab.font = R.Font.medium(13)
        stopRecordLab.textColor = .eHex("#000000", alpha: 0.8)
        stopRecordLab.textAlignment = .center
        stopRecordLab.adjustsFontSizeToFitWidth = true

        tipsLab.topInset = 4
        tipsLab.bottomInset = 4
        tipsLab.leftInset = 8
        tipsLab.rightInset = 8
        tipsLab.text = R.Language.lan("Release to send/swipe up to cancel")
        tipsLab.font = R.Font.medium(10)
        tipsLab.textColor = .eHex("#FFFFFF")
        tipsLab.backgroundColor = .eHex("#7E7D85")
        tipsLab.layer.cornerRadius = 4
        tipsLab.layer.masksToBounds = true
        tipsLab.isHidden = true

        spectogramView.currentBgColor = .eHex("#7657EC")
        spectogramView.barColor = .white
        spectogramView.maxVisibleSamples = 50

        bgView.backgroundColor = .white

        addSubview(bgView)
        addSubview(lineView)
        addSubview(languageBtn)
        addSubview(controlBtn)
        addSubview(headPhonesCtrlBtn)
        addSubview(stopRecordBtn)
        stopRecordBtn.addSubview(stopRecordIcon)
        stopRecordBtn.addSubview(stopRecordLab)
        addSubview(tipsLab)
        controlBtn.addSubview(spectogramView)
        spectogramView.isHidden = true

        bgView.snp.makeConstraints { make in
            make.left.right.bottom.equalToSuperview()
            make.top.equalTo(lineView.snp.bottom)
        }

        tipsLab.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.centerY.equalTo(lineView)
        }

        lineView.snp.makeConstraints { make in
            make.left.right.equalToSuperview()
            make.height.equalTo(0.5)
            make.top.equalToSuperview().inset(12)
        }
        controlBtn.snp.makeConstraints { make in
            make.centerY.equalToSuperview()
            make.left.equalTo(languageBtn.snp.right).offset(6)
            make.right.equalTo(headPhonesCtrlBtn.snp.left).offset(-6)
            make.height.equalTo(40)
        }

        languageBtn.snp.makeConstraints { make in
            make.left.equalToSuperview().offset(12)
            make.centerY.equalTo(controlBtn)
            make.right.equalTo(controlBtn.snp.left).offset(-6)
            make.bottom.equalToSuperview()
            make.top.equalTo(lineView)
        }
        headPhonesCtrlBtn.snp.makeConstraints { make in
            make.right.equalToSuperview().inset(6)
            make.centerY.equalTo(controlBtn)
            make.bottom.equalToSuperview()
            make.top.equalTo(lineView)
        }
        /*--- 停止录制：与耳机控制键同位置，隐藏互斥 ---*/
        stopRecordBtn.snp.makeConstraints { make in
            make.right.equalToSuperview().inset(6)
            make.centerY.equalTo(controlBtn)
            make.bottom.equalToSuperview()
            make.top.equalTo(lineView)
            make.width.equalTo(72)
        }
        stopRecordIcon.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.top.equalToSuperview().inset(4)
            make.width.height.equalTo(26)
        }
        stopRecordLab.snp.makeConstraints { make in
            make.top.equalTo(stopRecordIcon.snp.bottom).offset(4)
            make.left.right.equalToSuperview()
        }
        spectogramView.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.top.bottom.equalToSuperview().inset(3)
            make.width.equalToSuperview().multipliedBy(0.4)
        }
    }

    override func initData() {
        super.initData()
        // 按下事件
        controlBtn.rx.controlEvent(.touchDown)
            .subscribe(onNext: { [weak self] in
                guard let self = self else { return }
                
                // 防止频繁操作
                let now = Date().timeIntervalSince1970
                if now - self.lastActionTime < 0.5 {
                    return
                }
                
                // 检查状态
                if !TranslateVM.shared.sendQueueStatus.value {
                    JLLogManager.logLevel(.DEBUG, content: "FaceToFace 按住说话被发送队列状态拦截")
                    if let vc = self.contextView {
                        vc.view.makeToast(R.Language.lan("Busy processing, please try again later"))
                    }
                    return
                }
                
                self.lastActionTime = now
                self.isRecordingValid = true
                self.isControlBtnExpanded = true

                languageBtn.isHidden = true
                headPhonesCtrlBtn.isHidden = true
                stopRecordBtn.isHidden = true
                controlBtn.setTitle("", for: .normal)
                spectogramView.isHidden = false
                tipsLab.isHidden = false
                controlBtn.backgroundColor = .eHex("#7657EC")
                controlBtn.snp.remakeConstraints { make in
                    make.left.equalToSuperview().inset(16)
                    make.right.equalToSuperview().inset(16)
                    make.centerY.equalToSuperview()
                    make.height.equalTo(40)
                }
                UIView.animate(withDuration: 0.3) {
                    self.layoutIfNeeded()
                }
                guard let vm = getVM() else { return }
                vm.startPhoneRecord()
                TimerHelper.createTimer(timeOut: 1.6) { _ in
                    if !self.controlBtn.isTouchInside {
                        vm.cancelSend()
                    }
                }
            })
            .disposed(by: disposeBag)

        // 在按钮内部松开
        controlBtn.rx.controlEvent(.touchUpInside)
            .subscribe(onNext: { [weak self] in
                guard let self = self else { return }
                guard self.isRecordingValid else { return }
                self.isRecordingValid = false
                resetControlBtn()
                guard let vm = getVM() else { return }
                vm.sendAndExit()
            })
            .disposed(by: disposeBag)

        // 在按钮外部松开
        controlBtn.rx.controlEvent(.touchUpOutside)
            .subscribe(onNext: { [weak self] in
                guard let self = self else { return }
                guard self.isRecordingValid else { return }
                self.isRecordingValid = false
                resetControlBtn()
                guard let vm = getVM() else { return }
                vm.cancelSend()
            })
            .disposed(by: disposeBag)

        // 手指滑出按钮外部
        controlBtn.rx.controlEvent(.touchDragOutside)
            .subscribe(onNext: { [weak self] in
                guard let self = self else { return }
                controlBtn.setTitle(R.Language.lan("Release to cancel"), for: .normal)
                controlBtn.backgroundColor = .eHex("#F07373")
                controlBtn.setTitleColor(.white, for: .normal)
                spectogramView.isHidden = true
                tipsLab.isHidden = true
            })
            .disposed(by: disposeBag)
        // 在按钮内部拖动
        controlBtn.rx.controlEvent(.touchDragInside)
            .subscribe(onNext: { [weak self] in
                guard let self = self else { return }
                controlBtn.setTitle("", for: .normal)
                spectogramView.isHidden = false
                controlBtn.backgroundColor = .eHex("#7657EC")
                tipsLab.isHidden = false
            })
            .disposed(by: disposeBag)

        controlBtn.rx.controlEvent(.touchDragExit)
            .subscribe(onNext: { [weak self] in
                guard let self = self else { return }
                controlBtn.setTitle(R.Language.lan("Release to cancel"), for: .normal)
                controlBtn.backgroundColor = .eHex("#F07373")
                controlBtn.setTitleColor(.white, for: .normal)
                spectogramView.isHidden = true
                tipsLab.isHidden = true
            })
            .disposed(by: disposeBag)

        controlBtn.rx.controlEvent(.touchDragEnter)
            .subscribe(onNext: { [weak self] in
                guard let self = self else { return }
                controlBtn.setTitle("", for: .normal)
                spectogramView.isHidden = false
                controlBtn.backgroundColor = .eHex("#7657EC")
                tipsLab.isHidden = false
            })
            .disposed(by: disposeBag)

        /*--- 空闲态：点击开始用耳机录音 ---*/
        headPhonesCtrlBtn.rx.tap
            .throttle(.seconds(1), latest: false, scheduler: MainScheduler.instance)
            .subscribe(onNext: { [weak self] in
                guard let self = self else { return }
                guard let vm = getVM() else { return }
                vm.startEarpieceRecord()
            }).disposed(by: disposeBag)

        /*--- 录音态：点击停止录制（独立控件，不与空闲态按钮共用） ---*/
        stopRecordBtn.rx.tap
            .throttle(.seconds(1), latest: false, scheduler: MainScheduler.instance)
            .subscribe(onNext: { [weak self] in
                guard let self = self else { return }
                guard let vm = getVM() else { return }
                vm.stopEarpieceRecord()
            }).disposed(by: disposeBag)

        languageBtn.rx.tap.subscribe(onNext: {  _ in
//            guard let self = self else { return }
//            guard let vc = contextView as? FaceToFaceTranslateVC else { return }
//            vc.showLanguageView()
        }).disposed(by: disposeBag)
        
        if let localUrl = Bundle.main.url(forResource: "devSpeaking", withExtension: "gif") {
            stopRecordIcon.sd_setImage(with: localUrl)
        }
        refreshBottomState()
    }

    /// 设备说话（耳机录音）状态切换：两个独立控件隐藏互斥
    func isDeviceSpeak(_ status: Bool) {
        isDeviceSpeaking = status
        refreshBottomState()
    }

    /// 统一根据「按住说话展开态」「设备录音态」刷新底部控件显隐，避免多入口各自改状态导致不一致
    private func refreshBottomState() {
        /*--- 按住说话展开态：语言键/耳机控制键/停止键全部让位给大号录音条 ---*/
        if isControlBtnExpanded {
            languageBtn.isHidden = true
            headPhonesCtrlBtn.isHidden = true
            stopRecordBtn.isHidden = true
            controlBtn.isUserInteractionEnabled = true
            return
        }
        languageBtn.isHidden = false
        controlBtn.isUserInteractionEnabled = !isDeviceSpeaking
        /*--- 空闲态与录音态：同位置两控件隐藏互斥 ---*/
        headPhonesCtrlBtn.isHidden = isDeviceSpeaking
        stopRecordBtn.isHidden = !isDeviceSpeaking
    }

    func resetControlBtn() {
        isControlBtnExpanded = false
        controlBtn.setTitle(R.Language.lan("Press and hold to speak"), for: .normal)
        spectogramView.isHidden = true
        tipsLab.isHidden = true
        controlBtn.backgroundColor = .eHex("#7657EC", alpha: 0.08)
        controlBtn.setTitleColor(.eHex("#7657EC"), for: .normal)
        controlBtn.snp.remakeConstraints { make in
            make.centerY.equalToSuperview()
            make.left.equalTo(languageBtn.snp.right).offset(6)
            make.right.equalTo(headPhonesCtrlBtn.snp.left).offset(-6)
            make.height.equalTo(40)
        }
        refreshBottomState()
        UIView.animate(withDuration: 0.3) {
            self.layoutIfNeeded()
        }
    }

    private func getVM() -> FaceToFaceTranslateVM? {
        guard let vc = contextView as? FaceToFaceTranslateVC,
              let vm = vc.dataVM else { return nil }
        return vm
    }
}

class PaddingLabel: UILabel {
    var topInset: CGFloat = 0.0
    var bottomInset: CGFloat = 0.0
    var leftInset: CGFloat = 0.0
    var rightInset: CGFloat = 0.0

    override func drawText(in rect: CGRect) {
        let insets = UIEdgeInsets(top: topInset, left: leftInset, bottom: bottomInset, right: rightInset)
        super.drawText(in: rect.inset(by: insets))
    }

    override var intrinsicContentSize: CGSize {
        let size = super.intrinsicContentSize
        return CGSize(width: size.width + leftInset + rightInset,
                      height: size.height + topInset + bottomInset)
    }

    override var bounds: CGRect {
        didSet {
            // 确保内容在 bounds 改变时正确重绘
            preferredMaxLayoutWidth = bounds.width - (leftInset + rightInset)
        }
    }
}

class FaceToFaceStartTipsView: BasicView {
    private let mainView = UIView()
    private let originalLab = UILabel()
    private let translateLab = UILabel()
    override func initUI() {
        super.initUI()
        backgroundColor = .clear
        mainView.backgroundColor = .eHex("#F3F4F6")
        mainView.layer.cornerRadius = 8
        mainView.layer.masksToBounds = true

        originalLab.textColor = .eHex("#000000", alpha: 0.9)
        originalLab.numberOfLines = 0
        originalLab.font = R.Font.medium(14)

        translateLab.textColor = .eHex("#000000", alpha: 0.5)
        translateLab.numberOfLines = 0
        translateLab.font = R.Font.medium(14)

        addSubview(mainView)
        mainView.addSubview(originalLab)
        mainView.addSubview(translateLab)

        mainView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        originalLab.snp.makeConstraints { make in
            make.top.equalToSuperview().inset(8)
            make.left.right.equalToSuperview().inset(12)
        }

        translateLab.snp.makeConstraints { make in
            make.top.equalTo(originalLab.snp.bottom).offset(8)
            make.left.right.equalToSuperview().inset(12)
            make.bottom.equalToSuperview().inset(8)
        }
    }

    func configContent(original: String, translate: String, translateColor: UIColor = .eHex("#000000", alpha: 0.5)) {
        originalLab.text = original
        translateLab.text = translate
        translateLab.textColor = translateColor
    }
    
    func configTitleLanguage(original: TranslateLanguage, translate: TranslateLanguage) {
        originalLab.text = R.Language.lan("Please put on your headphones and click the button below to start the translation.", original.getLan())
        translateLab.text = R.Language.lan("Please put on your headphones and click the button below to start the translation.", translate.getLan())
    }
}

fileprivate extension TranslateLanguage {
    func getLan() ->R.LanguageType {
        switch self {
        case .en:
            return .en
        case .zh:
            return .zh
        case .ja:
            return .ja
        }
    }
}
