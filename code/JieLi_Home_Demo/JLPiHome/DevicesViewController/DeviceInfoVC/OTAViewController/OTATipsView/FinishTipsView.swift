//
//  FinishTipsView.swift
//  NewJieliZhiNeng
//
//  Created by EzioChan on 2020/5/19.
//  Copyright © 2020 杰理科技. All rights reserved.
//

import UIKit

class FinishTipsView: UIView {

    private let bgView = UIView()
    private let centerView = UIView()
    private let centerLab = UILabel()
    private let okBtn = UIButton(type: .system)
    private var blockAction: (() -> Void)?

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

        bgView.backgroundColor = UIColor.black.withAlphaComponent(0.65)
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
            make.height.equalTo(115)
        }

        centerLab.text = R.Language.lan("upgrade_success")
        centerLab.textColor = UIColor.eHex("#242424")
        centerLab.font = .systemFont(ofSize: 18)
        centerLab.textAlignment = .center
        centerView.addSubview(centerLab)
        centerLab.snp.makeConstraints { make in
            make.top.equalToSuperview().inset(16)
            make.centerX.equalToSuperview()
            make.width.equalTo(285)
            make.height.equalTo(32)
        }

        let lineView = UIView()
        lineView.backgroundColor = UIColor(white: 0.667, alpha: 1)
        centerView.addSubview(lineView)
        lineView.snp.makeConstraints { make in
            make.top.equalTo(centerLab.snp.bottom).offset(3)
            make.left.right.equalToSuperview()
            make.height.equalTo(1)
        }

        okBtn.setTitle(R.Language.lan("confirm"), for: .normal)
        okBtn.addTarget(self, action: #selector(okBtnAction), for: .touchUpInside)
        centerView.addSubview(okBtn)
        okBtn.snp.makeConstraints { make in
            make.top.equalTo(lineView.snp.bottom)
            make.left.right.bottom.equalToSuperview()
        }
    }

    @objc func okBlock(_ block: @escaping () -> Void) {
        blockAction = block
    }

    @objc private func okBtnAction() {
        blockAction?()
        removeFromSuperview()
    }
}
