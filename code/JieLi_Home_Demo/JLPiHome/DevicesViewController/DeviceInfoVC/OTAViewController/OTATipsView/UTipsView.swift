//
//  UTipsView.swift
//  NewJieliZhiNeng
//
//  Created by EzioChan on 2020/5/25.
//  Copyright © 2020 杰理科技. All rights reserved.
//

import UIKit

protocol UTipsViewDelegate: AnyObject {
    func utipsOkWithIndex(_ index: Int)
}

class UTipsView: UIView {

    let tipsLab = UILabel()
    let tipsIcon = UIImageView()
    weak var delegate: UTipsViewDelegate?
    var index: Int = 0

    private let bgView = UIView()
    private let centerView = UIView()
    private let okBtn = UIButton(type: .system)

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

        bgView.backgroundColor = UIColor.black.withAlphaComponent(0.5)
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
            make.height.equalTo(166)
        }

        tipsIcon.image = R.Image.img("Theme.bundle/icon_fail")
        tipsIcon.contentMode = .center
        centerView.addSubview(tipsIcon)
        tipsIcon.snp.makeConstraints { make in
            make.top.equalToSuperview().inset(16)
            make.centerX.equalToSuperview()
            make.width.height.equalTo(43)
        }

        tipsLab.textColor = UIColor.eHex("#232323")
        tipsLab.font = .systemFont(ofSize: 15, weight: .medium)
        tipsLab.textAlignment = .center
        tipsLab.numberOfLines = 0
        centerView.addSubview(tipsLab)
        tipsLab.snp.makeConstraints { make in
            make.top.equalTo(tipsIcon.snp.bottom).offset(9)
            make.left.equalToSuperview().inset(18)
            make.right.equalToSuperview().inset(17)
            make.height.equalTo(30)
        }

        let lineView = UIView()
        lineView.backgroundColor = UIColor.eHex("#DDDDDD")
        centerView.addSubview(lineView)
        lineView.snp.makeConstraints { make in
            make.top.equalTo(tipsLab.snp.bottom).offset(7.5)
            make.left.right.equalToSuperview()
            make.height.equalTo(0.5)
        }

        okBtn.setTitle(R.Language.lan("confirm"), for: .normal)
        okBtn.addTarget(self, action: #selector(okBtnAction), for: .touchUpInside)
        centerView.addSubview(okBtn)
        okBtn.snp.makeConstraints { make in
            make.top.equalTo(lineView.snp.bottom)
            make.left.right.bottom.equalToSuperview()
            make.height.equalTo(60)
        }
    }

    @objc private func okBtnAction() {
        delegate?.utipsOkWithIndex(index)
    }
}
