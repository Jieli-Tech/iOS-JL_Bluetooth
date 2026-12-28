//
//  UpgradeTipsView.swift
//  NewJieliZhiNeng
//
//  Created by EzioChan on 2020/5/19.
//  Copyright © 2020 杰理科技. All rights reserved.
//

import UIKit

class UpgradeTipsView: UIView {

    private let bgView = UIView()
    private let centerView = UIView()
    private let closeBtn = UIButton(type: .custom)
    private let titleLab = UILabel()
    private let textLab = UILabel()
    private var bottomConstraint: Constraint?

    /// 弹窗高度及底部间距，收起时整体移出屏幕
    private let centerHeight: CGFloat = 155
    private let bottomInset: CGFloat = 6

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

        bgView.backgroundColor = UIColor.black.withAlphaComponent(0.3)
        bgView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(dismissAction)))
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
            make.height.equalTo(centerHeight)
            bottomConstraint = make.bottom.equalToSuperview().offset(centerHeight + bottomInset).constraint
        }

        titleLab.textColor = UIColor.eHex("#242424")
        titleLab.font = .systemFont(ofSize: 18)
        titleLab.textAlignment = .center
        centerView.addSubview(titleLab)
        titleLab.snp.makeConstraints { make in
            make.top.equalToSuperview().inset(20)
            make.centerX.equalToSuperview()
            make.width.equalTo(200)
            make.height.equalTo(35)
        }

        closeBtn.setImage(R.Image.img("Theme.bundle/icon_close"), for: .normal)
        closeBtn.addTarget(self, action: #selector(dismissAction), for: .touchUpInside)
        centerView.addSubview(closeBtn)
        closeBtn.snp.makeConstraints { make in
            make.top.equalToSuperview().inset(5)
            make.right.equalToSuperview().inset(5)
            make.width.height.equalTo(35)
        }

        textLab.textColor = UIColor.eHex("#5A5A5A")
        textLab.font = .systemFont(ofSize: 14)
        textLab.numberOfLines = 0
        centerView.addSubview(textLab)
        textLab.snp.makeConstraints { make in
            make.top.equalToSuperview().inset(50)
            make.left.right.equalToSuperview().inset(20)
            make.bottom.equalToSuperview()
        }
    }

    @objc(initWithNews:tips:)
    func initWithNews(_ version: String, tips: String) {
        titleLab.text = R.Language.lan("new_version") + version
        textLab.text = tips

        guard superview != nil else {
            bottomConstraint?.update(offset: -bottomInset)
            return
        }
        bottomConstraint?.update(offset: centerHeight + bottomInset)
        layoutIfNeeded()

        UIView.animate(withDuration: 0.2) {
            self.bottomConstraint?.update(offset: -self.bottomInset)
            self.layoutIfNeeded()
        }
    }

    @objc private func dismissAction() {
        UIView.animate(withDuration: 0.2) {
            self.bottomConstraint?.update(offset: self.centerHeight + self.bottomInset)
            self.layoutIfNeeded()
        } completion: { _ in
            self.removeFromSuperview()
        }
    }
}
