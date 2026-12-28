//
//  JLShareDetailViewController.swift
//  NewJieliZhiNeng
//
//  Copyright © 2026 www.zh-jieli.com. All rights reserved.
//
//  Modify by ClaudeCode Agent DeepSeek-V4-Pro Model on 2026/12/28.
//

import UIKit
import SnapKit

class JLShareDetailViewController: DebugBasicViewController {

    var path: String = ""
    private var textView: UITextView!
    private var infoLabel: UILabel!
    private var hasScrolledToBottom = false
    /// 仅加载文件末尾预览，避免 30MB 级日志整文件读入内存导致卡顿/OOM
    private let previewByteLimit: UInt64 = 256 * 1024

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter
    }()

    override func initUI() {
        super.initUI()

        navigationView.title = (path as NSString).lastPathComponent
        navigationView.rightBtn.isHidden = false
        navigationView.rightBtn.setTitle("分享", for: .normal)
        navigationView.rightBtn.setTitleColor(.systemBlue, for: .normal)
        navigationView.rightBtn.addTarget(self, action: #selector(shareLog), for: .touchUpInside)

        subTable?.isHidden = true

        infoLabel = UILabel()
        infoLabel.font = .systemFont(ofSize: 12)
        infoLabel.textColor = .gray
        infoLabel.numberOfLines = 0
        view.addSubview(infoLabel)
        infoLabel.snp.makeConstraints { make in
            make.top.equalTo(navigationView.snp.bottom).offset(10)
            make.left.right.equalToSuperview().inset(12)
        }

        textView = UITextView()
        textView.font = .systemFont(ofSize: 13)
        textView.backgroundColor = .white
        textView.textColor = UIColor(fromHexString: "#606060")
        textView.isEditable = false
        view.addSubview(textView)
        textView.snp.makeConstraints { make in
            make.top.equalTo(infoLabel.snp.bottom).offset(8)
            make.bottom.equalTo(view.safeAreaLayoutGuide.snp.bottom).offset(-8)
            make.left.right.equalToSuperview().inset(10)
        }

        loadPreview()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // 日志看末尾最容易定位最新问题，首次进入滚动到底部
        guard !hasScrolledToBottom, !(textView.text ?? "").isEmpty else { return }
        hasScrolledToBottom = true
        textView.scrollRangeToVisible(NSRange(location: (textView.text as NSString).length, length: 0))
    }

    private func loadPreview() {
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: path) else {
            infoLabel.text = "日志文件不存在或已被删除"
            textView.text = ""
            return
        }
        let size = (attrs[.size] as? NSNumber)?.uint64Value ?? 0
        var meta = ["大小: \(ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file))"]
        if let date = attrs[.modificationDate] as? Date {
            meta.append("修改时间: \(Self.dateFormatter.string(from: date))")
        }
        if path == JLLogManager.currentLogFilePath() {
            meta.append("当前写入文件")
        }
        let truncated = size > previewByteLimit
        if truncated {
            meta.append("仅预览末尾 256 KB，完整内容请点击分享")
        }
        infoLabel.text = meta.joined(separator: " · ")

        var data = Data()
        if truncated {
            if let handle = try? FileHandle(forReadingFrom: URL(fileURLWithPath: path)) {
                defer { try? handle.close() }
                try? handle.seek(toOffset: size - previewByteLimit)
                if let tail = try? handle.readToEnd() {
                    data = tail
                }
            }
        } else if let all = try? Data(contentsOf: URL(fileURLWithPath: path)) {
            data = all
        }

        var text = String(decoding: data, as: UTF8.self)
        if truncated, let newlineIndex = text.firstIndex(of: "\n") {
            // 丢弃截断边界所在的半行
            text = String(text[text.index(after: newlineIndex)...])
        }
        textView.text = text
    }

    @objc private func shareLog() {
        guard FileManager.default.fileExists(atPath: path) else {
            view.makeToast("日志文件不存在或已被删除", position: .center)
            return
        }
        // 直接分享文件而非 whole 文本，保留完整内容并避免大文件转字符串的开销
        let url = URL(fileURLWithPath: path)
        let activityVc = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        if let popover = activityVc.popoverPresentationController {
            popover.sourceView = navigationView.rightBtn
            popover.sourceRect = navigationView.rightBtn.bounds
        }
        present(activityVc, animated: true, completion: nil)
    }
}
