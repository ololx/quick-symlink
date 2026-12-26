//
//  LinkActionSupportTest.swift
//  quick-symlink-tests
//

import XCTest

class LinkActionSupportTest: XCTestCase {

    private struct TestError: LocalizedError {

        let errorDescription: String?;
    }

    func test_copiedPaths_whenNamesContainSeparators_thenPathsAreUnchanged() {
        let pasteboard = NSPasteboard.withUniqueName();
        defer {
            pasteboard.releaseGlobally();
        }

        let copiedPaths = CopiedPaths(pasteboard: pasteboard);
        let paths = ["/a/one; two.txt", "/a/;", "/a/line\nbreak", "/a/ü"];

        XCTAssertTrue(copiedPaths.isEmpty);
        copiedPaths.write(paths);

        XCTAssertFalse(copiedPaths.isEmpty);
        XCTAssertEqual(copiedPaths.take(), paths);
        XCTAssertTrue(copiedPaths.isEmpty, "paths are pasted only once");
    }

    func test_collectErrors_whenOneItemFails_thenTheOthersStillRun() {
        let items = (1...3).map { URL(fileURLWithPath: "/item-\($0)") };
        var done: [URL] = [];

        let errors = LinkFailureAlert.collectErrors(items) { item in
            if item == items[1] {
                throw TestError(errorDescription: "two");
            }

            done.append(item);
        };

        XCTAssertEqual(done, [items[0], items[2]]);
        XCTAssertEqual(errors.map { $0.source }, [items[1]]);
        XCTAssertTrue(errors.first?.details(history: false).contains("two") == true);
    }

    func test_makeAlert_whenAllItemsFail_thenAllFailuresAreShown() throws {
        let items = (1...50).map { URL(fileURLWithPath: "/item-\($0)") };

        let errors = LinkFailureAlert.collectErrors(items) { item in
            throw TestError(errorDescription: item.path);
        };

        let alert = LinkFailureAlert.makeAlert(total: items.count, failures: errors);
        let panel = try XCTUnwrap(alert.accessoryView as? LinkFailurePanel);

        XCTAssertEqual(panel.table.numberOfRows, items.count);
        XCTAssertEqual(errors.map { $0.source }, items);
        XCTAssertFalse(alert.messageText.contains("LINK_"));

        panel.table.selectRowIndexes(IndexSet(integer: 49), byExtendingSelection: false);
        XCTAssertEqual(panel.table.selectedRow, 49);

        let text = panel.subviews.compactMap { ($0 as? NSScrollView)?.documentView as? NSTextView }.first;
        XCTAssertTrue(text?.string.contains(items[49].path) == true);
    }

    func test_forEach_whenBatchHasFailures_thenReportOnceOnMainThreadWithCriticalItemsFirst() {
        let finished = self.expectation(description: "One report after the entire batch");
        let items = (1...9).map { URL(fileURLWithPath: "/item-\($0)") };

        LinkFailureAlert.forEach(items, report: { _, _ in
            XCTFail("Successful batch reported");
        }) { _ in
            XCTAssertFalse(Thread.isMainThread);
        };

        LinkFailureAlert.forEach(items, report: { total, failures in
            XCTAssertTrue(Thread.isMainThread);
            XCTAssertEqual(total, items.count);
            XCTAssertEqual(failures.count, 8);
            XCTAssertEqual(failures.first?.source, items[7]);
            XCTAssertEqual(failures.first?.outcome, .moved);
            finished.fulfill();
        }) { item in
            XCTAssertFalse(Thread.isMainThread);

            if item == items[8] {
                return;
            }

            if item == items[7] {
                throw LinkFailure(source: item, target: URL(fileURLWithPath: "/new/item-8"),
                                  outcome: .moved, steps: [.init(stage: .link, error: POSIXError(.EEXIST))]);
            }

            throw TestError(errorDescription: item.path);
        };

        self.wait(for: [finished], timeout: 5);
    }
}
