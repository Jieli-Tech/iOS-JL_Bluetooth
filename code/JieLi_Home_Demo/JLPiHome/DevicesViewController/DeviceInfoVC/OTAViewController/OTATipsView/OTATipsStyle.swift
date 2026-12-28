//
//  OTATipsStyle.swift
//  NewJieliZhiNeng
//
//  Created by EzioChan on 2020/5/19.
//  Copyright © 2020 杰理科技. All rights reserved.
//

import UIKit

enum OTATipsStyle {
    /// 底部弹窗圆角：底部安全区非 0（刘海屏）用 30，其余用 15，与旧实现保持一致
    static var cornerRadius: CGFloat {
        let bottomInset = UIApplication.shared.windows.first?.safeAreaInsets.bottom ?? 0
        return bottomInset > 0 ? 30 : 15
    }

    /// 主色，对应 pch 中 kJL_UI_SERIES == 0 时的 kColor_0000
    static let themeColor = UIColor.eHex("#895EE9")

    /// 升级进度条颜色
    static let progressColor = UIColor.eHex("#49A7FF")

    /// 旧实现由 xib 铺满全屏后直接 addSubview，这里保持同样的布局方式
    static func applyFullScreenLayout(to view: UIView, frame: CGRect) {
        view.frame = frame.isEmpty ? UIScreen.main.bounds : frame
        view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    }
}
