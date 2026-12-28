//
//  JLShareLogViewController.swift
//  NewJieliZhiNeng
//
//  Copyright © 2026 www.zh-jieli.com. All rights reserved.
//
//  Modify by ClaudeCode Agent DeepSeek-V4-Pro Model on 2026/12/28.
//

import UIKit
import SnapKit
import Combine

class JLShareLogViewController: DebugBasicViewController {

    private var deleteView: TipsDeleteView!
    private var cancellables = Set<AnyCancellable>()
    private let shareAllButton = UIButton(type: .system)
    private let clearAllButton = UIButton(type: .system)
    private let emptyLabel = UILabel()
    private var currentLogPath: String = ""

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter
    }()

    private static let fileStampFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        return formatter
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        initUIOverWrite()
        reloadLogFiles()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // 从详情页返回或日志切分后刷新列表
        reloadLogFiles()
    }

    /// 通过 JLLogManager 获取日志文件列表，适配其目录/命名/轮转策略变更
    private func reloadLogFiles() {
        var paths = JLLogManager.logFilePaths()
        currentLogPath = JLLogManager.currentLogFilePath()
        if !currentLogPath.isEmpty, !paths.contains(currentLogPath) {
            paths.insert(currentLogPath, at: 0)
        }
        itemArray = paths
        let isEmpty = paths.isEmpty
        emptyLabel.isHidden = !isEmpty
        clearAllButton.isEnabled = !isEmpty
        clearAllButton.alpha = isEmpty ? 0.4 : 1
        shareAllButton.isEnabled = !isEmpty
        shareAllButton.alpha = isEmpty ? 0.4 : 1
        subTable?.reloadData()
    }

    private func initUIOverWrite() {
        navigationView.title = "日志文件"

        // 右上角“全部分享”（NaviView.rightBtn 固定 35pt 宽，放不下长文案，这里单独添加按钮）
        navigationView.rightBtn.isHidden = true
        shareAllButton.setTitle("全部分享", for: .normal)
        shareAllButton.setTitleColor(.systemBlue, for: .normal)
        shareAllButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .medium)
        shareAllButton.addTarget(self, action: #selector(shareAllLogs), for: .touchUpInside)
        navigationView.addSubview(shareAllButton)
        shareAllButton.snp.makeConstraints { make in
            make.centerY.equalTo(navigationView.leftBtn)
            make.right.equalToSuperview().inset(16)
            make.height.equalTo(35)
        }

        subTable?.isHidden = false
        subTable?.rowHeight = 70
        subTable?.tableFooterView = UIView()

        // 底部清空按钮
        clearAllButton.setTitle("清空全部日志", for: .normal)
        clearAllButton.setTitleColor(UIColor(fromHexString: "#FF3B30"), for: .normal)
        clearAllButton.titleLabel?.font = .systemFont(ofSize: 15, weight: .medium)
        clearAllButton.backgroundColor = .white
        clearAllButton.layer.cornerRadius = 10
        clearAllButton.layer.borderWidth = 1
        clearAllButton.layer.borderColor = UIColor(fromHexString: "#FF3B30").withAlphaComponent(0.3).cgColor
        clearAllButton.addTarget(self, action: #selector(clearAllLogs), for: .touchUpInside)
        view.addSubview(clearAllButton)
        clearAllButton.snp.makeConstraints { make in
            make.left.right.equalToSuperview().inset(16)
            make.bottom.equalTo(view.safeAreaLayoutGuide.snp.bottom).offset(-12)
            make.height.equalTo(46)
        }

        subTable?.snp.remakeConstraints { make in
            make.top.equalTo(navigationView.snp.bottom).offset(8)
            make.left.right.equalToSuperview()
            make.bottom.equalTo(clearAllButton.snp.top).offset(-8)
        }

        emptyLabel.text = "暂无日志文件"
        emptyLabel.font = .systemFont(ofSize: 14)
        emptyLabel.textColor = .gray
        emptyLabel.isHidden = true
        view.addSubview(emptyLabel)
        emptyLabel.snp.makeConstraints { make in
            make.center.equalTo(subTable)
        }

        deleteView = TipsDeleteView()
        deleteView.isHidden = true
        deleteView.onConfirm = {
            JLLogManager.clearAllLogFiles()
        }
        view.addSubview(deleteView)
        deleteView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }

        deleteView.$isHidenStatus
            .dropFirst()
            .filter { $0 }
            .sink { [weak self] _ in
                self?.reloadLogFiles()
            }
            .store(in: &cancellables)
    }

    @objc private func clearAllLogs() {
        guard !itemArray.isEmpty else {
            view.makeToast("暂无日志文件", position: .center)
            return
        }
        deleteView?.isHidenStatus = false
    }

    @objc private func shareAllLogs() {
        let paths = itemArray.filter { FileManager.default.fileExists(atPath: $0) }
        guard !paths.isEmpty else {
            view.makeToast("暂无日志文件", position: .center)
            return
        }
        let items: [Any]
        if paths.count == 1 {
            items = [URL(fileURLWithPath: paths[0])]
        } else if let mergedURL = makeMergedLogFile(from: Array(paths.reversed())) {
            // 按时间顺序（旧 -> 新）合并为单个临时文件，便于一次分享给多端
            items = [mergedURL]
        } else {
            items = paths.map { URL(fileURLWithPath: $0) }
        }
        presentShare(items: items, sourceView: shareAllButton)
    }

    /// 将多个日志文件按顺序合并为一个临时文件，流式写入避免大日志占用内存
    private func makeMergedLogFile(from paths: [String]) -> URL? {
        let fileManager = FileManager.default
        let tmpDir = fileManager.temporaryDirectory

        // 清理上次生成的合并日志
        if let oldFiles = try? fileManager.contentsOfDirectory(at: tmpDir, includingPropertiesForKeys: nil) {
            for url in oldFiles where url.lastPathComponent.hasPrefix("JLLogs_") {
                try? fileManager.removeItem(at: url)
            }
        }

        let stamp = Self.fileStampFormatter.string(from: Date())
        let url = tmpDir.appendingPathComponent("JLLogs_\(stamp).txt")
        _ = fileManager.createFile(atPath: url.path, contents: nil)
        guard let output = try? FileHandle(forWritingTo: url) else {
            return nil
        }
        defer { try? output.close() }

        for path in paths {
            guard let input = try? FileHandle(forReadingAtPath: path) else { continue }
            defer { try? input.close() }
            let header = "\n===== \((path as NSString).lastPathComponent) =====\n"
            if let headerData = header.data(using: .utf8) {
                try? output.write(contentsOf: headerData)
            }
            while true {
                guard let chunk = try? input.read(upToCount: 256 * 1024), !chunk.isEmpty else {
                    break
                }
                try? output.write(contentsOf: chunk)
            }
        }
        return url
    }

    private func presentShare(items: [Any], sourceView: UIView) {
        let activityVc = UIActivityViewController(activityItems: items, applicationActivities: nil)
        if let popover = activityVc.popoverPresentationController {
            popover.sourceView = sourceView
            popover.sourceRect = sourceView.bounds
        }
        present(activityVc, animated: true, completion: nil)
    }

    private func subtitle(for path: String) -> String {
        let attrs = try? FileManager.default.attributesOfItem(atPath: path)
        let size = (attrs?[.size] as? NSNumber)?.int64Value ?? 0
        var parts = [ByteCountFormatter.string(fromByteCount: size, countStyle: .file)]
        if let date = attrs?[.modificationDate] as? Date {
            parts.append(Self.dateFormatter.string(from: date))
        }
        if path == currentLogPath {
            parts.append("当前")
        }
        return parts.joined(separator: " · ")
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let identifier = "LogFileCell"
        let cell: UITableViewCell
        if let reused = tableView.dequeueReusableCell(withIdentifier: identifier) {
            cell = reused
        } else {
            cell = UITableViewCell(style: .subtitle, reuseIdentifier: identifier)
        }
        let path = itemArray[indexPath.row]
        cell.textLabel?.text = (path as NSString).lastPathComponent
        cell.textLabel?.font = .systemFont(ofSize: 14, weight: .medium)
        cell.textLabel?.lineBreakMode = .byTruncatingMiddle
        cell.detailTextLabel?.text = subtitle(for: path)
        cell.detailTextLabel?.font = .systemFont(ofSize: 12)
        cell.detailTextLabel?.textColor = .gray
        cell.accessoryType = .disclosureIndicator
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let vc = JLShareDetailViewController()
        vc.path = itemArray[indexPath.row]
        navigationController?.pushViewController(vc, animated: true)
    }

    func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        let path = itemArray[indexPath.row]
        let deleteAction = UIContextualAction(style: .destructive, title: "删除") { [weak self] _, _, completion in
            let success = JLLogManager.removeLogFile(atPath: path)
            self?.reloadLogFiles()
            completion(success)
        }
        return UISwipeActionsConfiguration(actions: [deleteAction])
    }
}
