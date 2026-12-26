//
//  LinkFailureAlert.swift
//  quick-symlink
//

import AppKit

enum LinkFailureAlert {

    private static let worker = DispatchQueue(label: "io.github.ololx.quick-symlink.links", qos: .userInitiated);

    static func forEach(_ items: [URL], report: @escaping (Int, [LinkFailure]) -> Void = show,
                        _ operation: @escaping (URL) throws -> Void) {
        worker.async {
            let failures = collectErrors(items, operation);
            guard !failures.isEmpty else {
                return;
            }

            DispatchQueue.main.async {
                report(items.count, failures);
            };
        };
    }

    private static func show(total: Int, failures: [LinkFailure]) {
        let alert = makeAlert(total: total, failures: failures);
        NSApplication.shared.activate(ignoringOtherApps: true);
        alert.runModal();
    }

    static func collectErrors(_ items: [URL], _ operation: (URL) throws -> Void) -> [LinkFailure] {
        var failures: [LinkFailure] = [];
        for item in items {
            do {
                try operation(item);
            } catch let failure as LinkFailure {
                failures.append(failure);
            } catch {
                failures.append(LinkFailure(source: item, target: item, outcome: .notLinked,
                                            steps: [.init(stage: .link, error: error)]));
            }
        }

        return failures.filter { $0.needsAttention } + failures.filter { !$0.needsAttention };
    }

    static func makeAlert(total: Int, failures: [LinkFailure]) -> NSAlert {
        let alert = NSAlert();
        alert.alertStyle = .warning;
        alert.messageText = total == 1 ? NSLocalizedString("LINK_FAILURE_TITLE", comment: "") :
            String(format: NSLocalizedString("LINK_COUNT", comment: ""), total - failures.count, total);
        let attention = failures.filter { $0.needsAttention }.count;
        alert.informativeText = String(format: NSLocalizedString("LINK_SUMMARY", comment: ""),
                                       failures.count, attention);
        alert.accessoryView = LinkFailurePanel(failures: failures);
        alert.addButton(withTitle: NSLocalizedString("LINK_CLOSE", comment: ""));

        return alert;
    }
}

extension LinkFailure {

    var status: String {
        return NSLocalizedString(self.outcome.rawValue, comment: "");
    }

    var revealURLs: [URL] {
        switch self.outcome {
        case .moved:
            return [self.target];
        case .uncertain:
            return [self.source.deletingLastPathComponent(), self.target.deletingLastPathComponent()];
        default:
            return [self.source];
        }
    }

    func details(history: Bool) -> String {
        var lines = [self.status];

        if self.outcome == .uncertain {
            lines.append(NSLocalizedString("LINK_PARTIAL", comment: ""));
        }

        if self.outcome == .moved {
            let key = self.steps.last?.stage == .restore ? "LINK_LEFT_AT_TARGET" : "LINK_NAME_OCCUPIED";
            lines.append(NSLocalizedString(key, comment: ""));
        }

        lines.append(NSLocalizedString("LINK_SOURCE", comment: "") + " " + self.source.path);

        if self.source != self.target {
            lines.append(NSLocalizedString("LINK_TARGET", comment: "") + " " + self.target.path);
        }

        for stage in [Step.Stage.move, .link, .restore] {
            let attempts = self.steps.filter { $0.stage == stage };
            guard let last = attempts.last else {
                continue;
            }

            let name = NSLocalizedString(stage.rawValue, comment: "");

            if history {
                for (index, step) in attempts.enumerated() {
                    let result = step.error?.localizedDescription ?? NSLocalizedString("LINK_OK", comment: "");
                    lines.append("\(name) · \(index + 1)/\(attempts.count) — \(result)");
                }
            } else if let reason = last.error {
                lines.append("\(name) (×\(attempts.count)) — \(reason.localizedDescription)");
            }
        }

        return lines.joined(separator: "\n");
    }
}

/// A scrolling list keeps every failure accessible, even for large selections.
final class LinkFailurePanel: NSView, NSTableViewDataSource, NSTableViewDelegate {

    private let failures: [LinkFailure];

    let table = NSTableView();

    private let textScroll = NSTextView.scrollableTextView();

    private let history = NSButton(checkboxWithTitle: NSLocalizedString("LINK_HISTORY", comment: ""),
                                   target: nil, action: nil);

    private let reveal = NSButton(title: "", target: nil, action: nil);

    init(failures: [LinkFailure]) {
        self.failures = failures;

        let width: CGFloat = 460;
        let height = CGFloat(min(6, failures.count)) * 27 + 4;
        super.init(frame: NSRect(x: 0, y: 0, width: width, height: height + 182));

        let scroll = NSScrollView(frame: NSRect(x: 0, y: 182, width: width, height: height));
        scroll.hasVerticalScroller = true;
        scroll.borderType = .bezelBorder;

        self.table.headerView = nil;
        self.table.rowHeight = 25;
        self.table.intercellSpacing = NSSize(width: 4, height: 2);
        self.table.usesAlternatingRowBackgroundColors = true;
        self.table.allowsEmptySelection = false;

        for id in ["name", "status"] {
            let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier(id));
            column.width = id == "name" ? 188 : 235;
            column.isEditable = false;
            self.table.addTableColumn(column);
        }

        self.table.dataSource = self;
        self.table.delegate = self;
        scroll.documentView = self.table;
        self.addSubview(scroll);

        self.textScroll.frame = NSRect(x: 0, y: 38, width: width, height: 135);
        self.textScroll.hasVerticalScroller = true;
        self.textScroll.borderType = .bezelBorder;

        if let text = self.textScroll.documentView as? NSTextView {
            text.isEditable = false;
            text.isSelectable = true;
            text.font = NSFont.systemFont(ofSize: 12);
            text.textContainerInset = NSSize(width: 5, height: 5);
        }

        self.addSubview(self.textScroll);

        self.history.target = self;
        self.history.action = #selector(updateDetails);
        self.history.sizeToFit();
        self.history.setFrameOrigin(NSPoint(x: 0, y: 7));
        self.addSubview(self.history);

        self.reveal.target = self;
        self.reveal.action = #selector(showInFinder);
        self.addSubview(self.reveal);

        self.table.reloadData();
        self.table.selectRowIndexes(IndexSet(integer: 0), byExtendingSelection: false);
        self.updateDetails();
    }

    required init?(coder: NSCoder) {
        return nil;
    }

    func numberOfRows(in tableView: NSTableView) -> Int {
        return self.failures.count;
    }

    func tableView(_ tableView: NSTableView, objectValueFor column: NSTableColumn?, row: Int) -> Any? {
        let failure = self.failures[row];

        return column?.identifier.rawValue == "name" ? failure.source.lastPathComponent : failure.status;
    }

    func tableViewSelectionDidChange(_ notification: Notification) {
        self.updateDetails();
    }

    @objc private func updateDetails() {
        guard self.failures.indices.contains(self.table.selectedRow) else {
            return;
        }

        let failure = self.failures[self.table.selectedRow];
        if let text = self.textScroll.documentView as? NSTextView {
            text.string = failure.details(history: self.history.state == .on);
            text.scrollToBeginningOfDocument(nil);
        }

        self.reveal.title = NSLocalizedString(
            failure.outcome == .uncertain ? "LINK_REVEAL_BOTH" : "LINK_REVEAL",
            comment: ""
        );
        self.reveal.sizeToFit();
        self.reveal.setFrameOrigin(NSPoint(x: self.bounds.width - self.reveal.frame.width, y: 0));
    }

    @objc private func showInFinder() {
        guard self.failures.indices.contains(self.table.selectedRow) else {
            return;
        }

        NSWorkspace.shared.activateFileViewerSelecting(self.failures[self.table.selectedRow].revealURLs);
    }
}
