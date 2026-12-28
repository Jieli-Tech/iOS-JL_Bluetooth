//
//  TransportView.swift
//  NewJieliZhiNeng
//
//  Created by EzioChan on 2020/5/19.
//  Copyright © 2020 杰理科技. All rights reserved.
//

import UIKit

class TransportView: UIView {

    private let bgView = UIView()
    private let centerView = UIView()
    private let updateIngLab = UILabel()
    private let progress = UIProgressView()
    private let updateTips = UILabel()
    private var lastText = R.Language.lan("upgrade_progress_update")

    override init(frame: CGRect) {
        super.init(frame: frame)
        initUI()
        OTATipsStyle.applyFullScreenLayout(to: self, frame: frame)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func initUI() {
        backgroundColor = .clear

        bgView.backgroundColor = UIColor.black.withAlphaComponent(0.75)
        addSubview(bgView)
        bgView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        centerView.backgroundColor = .white
        centerView.layer.cornerRadius = OTATipsStyle.cornerRadius
        centerView.layer.masksToBounds = true
        addSubview(centerView)
        centerView.snp.makeConstraints { make in
            make.left.right.equalToSuperview().inset(6)
            make.bottom.equalToSuperview().inset(6)
            make.height.equalTo(160)
        }

        updateIngLab.text = lastText
        updateIngLab.textColor = UIColor.eHex("#484848")
        updateIngLab.font = .systemFont(ofSize: 15)
        updateIngLab.textAlignment = .center
        centerView.addSubview(updateIngLab)
        updateIngLab.snp.makeConstraints { make in
            make.top.equalToSuperview().inset(22)
            make.centerX.equalToSuperview()
            make.width.equalTo(197)
            make.height.equalTo(28)
        }

        progress.progress = 0.0
        progress.progressTintColor = UIColor.eHex("#458EFF")
        centerView.addSubview(progress)
        progress.snp.makeConstraints { make in
            make.centerY.equalToSuperview()
            make.left.right.equalToSuperview().inset(51)
            make.height.equalTo(3)
        }

        updateTips.text = "\(R.Language.lan("upgrade_warning")) \n \(R.Language.lan("dont_close_device"))"
        updateTips.textColor = UIColor.eHex("#989898")
        updateTips.font = .systemFont(ofSize: 13)
        updateTips.textAlignment = .center
        updateTips.numberOfLines = 0
        centerView.addSubview(updateTips)
        updateTips.snp.makeConstraints { make in
            make.bottom.equalToSuperview().inset(5)
            make.centerX.equalToSuperview()
            make.width.equalTo(300)
            make.height.equalTo(60)
        }
    }

    @objc(update:Text:)
    func update(_ value: Float, text: String?) {
        JL_Tools.mainTask {
            if let text = text, !text.isEmpty {
                self.lastText = text
            }
            print("UI progress ---> \(value * 100)")
            self.updateIngLab.text = String(format: "%@ %.1f%%", self.lastText, value * 100)
            self.progress.setProgress(value, animated: false)
        }
    }
}
