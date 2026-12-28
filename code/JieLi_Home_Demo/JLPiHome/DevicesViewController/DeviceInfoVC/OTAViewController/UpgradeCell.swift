//
//  UpgradeCell.swift
//  NewJieliZhiNeng
//
//  Created by EzioChan on 2020/5/19.
//  Copyright © 2020 杰理科技. All rights reserved.
//

import UIKit

@objc protocol UpgradeCellDelegate: AnyObject {
    func upgradeCellDidTouch(_ index: Int)
    func checkUpdateCellDidTouch()
}

class UpgradeCell: UITableViewCell {

    let nameLab = UILabel()
    let downloadBtn = UIButton(type: .system)
    let checkBtn = UIButton(type: .system)
    let progress = UIProgressView()
    let presentLab = UILabel()
    let lastVersionLab = UILabel()
    let checkingView = UIActivityIndicatorView(style: .medium)

    weak var delegate: UpgradeCellDelegate?
    var index: Int = 0

    private var checkBtnWidth: Constraint?

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        initUI()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func initUI() {
        backgroundColor = .white
        contentView.backgroundColor = .white
        selectionStyle = .default

        nameLab.textColor = UIColor.eHex("#242424")
        nameLab.font = .systemFont(ofSize: 14)
        contentView.addSubview(nameLab)
        nameLab.snp.makeConstraints { make in
            make.left.equalToSuperview().inset(15)
            make.centerY.equalToSuperview()
            make.height.equalTo(35)
        }

        downloadBtn.isHidden = true
        downloadBtn.setTitle(R.Language.lan("download_tips"), for: .normal)
        downloadBtn.setTitleColor(.white, for: .normal)
        downloadBtn.titleLabel?.font = .boldSystemFont(ofSize: 13)
        downloadBtn.backgroundColor = OTATipsStyle.themeColor
        downloadBtn.layer.cornerRadius = 13
        downloadBtn.layer.masksToBounds = true
        downloadBtn.addTarget(self, action: #selector(downloadBtnAction), for: .touchUpInside)
        contentView.addSubview(downloadBtn)
        downloadBtn.snp.makeConstraints { make in
            make.right.equalToSuperview().inset(10)
            make.centerY.equalToSuperview()
            make.width.equalTo(65)
            make.height.equalTo(26)
        }

        progress.isHidden = true
        progress.progress = 0.1
        progress.progressTintColor = OTATipsStyle.progressColor
        contentView.addSubview(progress)
        progress.snp.makeConstraints { make in
            make.left.equalToSuperview().inset(88)
            make.right.equalToSuperview().inset(71)
            make.centerY.equalToSuperview()
            make.height.equalTo(3)
        }

        presentLab.isHidden = true
        presentLab.text = "370%"
        presentLab.textColor = OTATipsStyle.progressColor
        presentLab.font = .systemFont(ofSize: 13)
        contentView.addSubview(presentLab)
        presentLab.snp.makeConstraints { make in
            make.right.equalToSuperview().inset(15)
            make.centerY.equalToSuperview()
            make.width.equalTo(36)
            make.height.equalTo(16)
        }

        lastVersionLab.isHidden = true
        lastVersionLab.text = R.Language.lan("laster_version")
        lastVersionLab.textColor = UIColor.eHex("#989898")
        lastVersionLab.font = .systemFont(ofSize: 14)
        lastVersionLab.textAlignment = .right
        contentView.addSubview(lastVersionLab)
        lastVersionLab.snp.makeConstraints { make in
            make.right.equalToSuperview().inset(15)
            make.centerY.equalToSuperview()
            make.width.equalTo(140)
            make.height.equalTo(21)
        }

        checkBtn.setTitle(R.Language.lan("check_update"), for: .normal)
        checkBtn.setTitleColor(.white, for: .normal)
        checkBtn.titleLabel?.font = .systemFont(ofSize: 13)
        checkBtn.backgroundColor = OTATipsStyle.themeColor
        checkBtn.layer.cornerRadius = 13
        checkBtn.layer.masksToBounds = true
        checkBtn.addTarget(self, action: #selector(checkUpdateBtnAction), for: .touchUpInside)
        contentView.addSubview(checkBtn)
        checkBtn.snp.makeConstraints { make in
            make.right.equalToSuperview().inset(11)
            make.centerY.equalToSuperview()
            make.height.equalTo(26)
            checkBtnWidth = make.width.equalTo(72).constraint
        }
        if !LanguageCls.checkLanguage().hasPrefix("zh") {
            checkBtnWidth?.update(offset: 130)
        }

        checkingView.isHidden = true
        checkingView.hidesWhenStopped = true
        contentView.addSubview(checkingView)
        checkingView.snp.makeConstraints { make in
            make.right.equalTo(checkBtn.snp.left).offset(-5)
            make.centerY.equalToSuperview()
            make.width.height.equalTo(20)
        }
    }

    @objc private func downloadBtnAction() {
        delegate?.upgradeCellDidTouch(index)
    }

    @objc private func checkUpdateBtnAction() {
        delegate?.checkUpdateCellDidTouch()
    }
}
