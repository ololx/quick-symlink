//
//  FileLinkManagerTest.swift
//  quick-symlink-tests
//

import XCTest

class FileLinkManagerTest: XCTestCase {

    private let fileManager = FileManager.default;

    private var root: URL!;

    private var relativePath: QuickSymlinkDefaults<Bool>!;

    private var softLinkManager: SoftLinkManager!;

    override func setUp() {
        super.setUp();

        self.root = self.fileManager.temporaryDirectory
            .resolvingSymlinksInPath()
            .appendingPathComponent("quick-symlink-tests-\(UUID().uuidString)");
        try! self.fileManager.createDirectory(at: self.root, withIntermediateDirectories: true);

        self.relativePath = self.makeRelativePathSetting("settings");
        self.softLinkManager = SoftLinkManager(relativePath: self.relativePath);
    }

    override func tearDown() {
        try? self.fileManager.removeItem(at: self.root);

        super.tearDown();
    }

    // MARK: - Symbolic links

    func test_softLink_whenSettingsChange_thenEachManagerUsesItsOwnSetting() {
        let second = self.makeRelativePathSetting("second");
        self.relativePath.set(true);
        second.set(false);
        let secondManager = SoftLinkManager(relativePath: second);
        let source = self.makeFile("a/f.txt");
        let directory = self.makeDirectory("b");

        let relative = self.link(self.softLinkManager, source, into: directory);
        let absolute = self.link(secondManager, source, into: directory);
        XCTAssertEqual(self.destination(of: relative), "./../a/f.txt");
        XCTAssertEqual(self.destination(of: absolute), source.path);

        self.relativePath.set(false);
        let updated = self.link(self.softLinkManager, source, into: directory);
        XCTAssertEqual(self.destination(of: updated), source.path);
    }

    func test_softLink_whenRelativePathIsOn_thenLinkIsRelativeAndResolves() {
        self.relativePath.set(true);
        let source = self.makeFile("p/q/f.txt");

        let link = self.link(self.softLinkManager, source, into: self.makeDirectory("q/r"));

        XCTAssertEqual(self.destination(of: link), "./../../p/q/f.txt");
        XCTAssertEqual(self.content(of: link), "p/q/f.txt");
    }

    func test_softLink_whenRelativePathIsOff_thenLinkIsAbsoluteAndResolves() {
        self.relativePath.set(false);
        let source = self.makeFile("a/f.txt");

        let link = self.link(self.softLinkManager, source, into: self.makeDirectory("b"));

        XCTAssertEqual(self.destination(of: link), source.path);
        XCTAssertEqual(self.content(of: link), "a/f.txt");
    }

    func test_softLink_whenNamesHaveSpacesAndUnicode_thenLinkResolves() {
        for relative in [true, false] {
            self.relativePath.set(relative);
            let source = self.makeFile("my dir/ü/файл 1%20.txt");

            let link = self.link(self.softLinkManager, source, into: self.makeDirectory("other dir"));

            XCTAssertEqual(self.content(of: link), "my dir/ü/файл 1%20.txt", "relative: \(relative)");
        }
    }

    // MARK: - Hard links

    func test_hardLink_thenBothNamesShareOneFile() {
        let source = self.makeFile("a/f.txt");

        let link = self.link(HardLinkManager(), source, into: self.makeDirectory("b"));

        XCTAssertNil(self.destination(of: link));
        XCTAssertEqual(self.fileNumber(of: link), self.fileNumber(of: source));
    }

    // MARK: - Target names

    func test_getTargetPath_whenNameIsTaken_thenNumberIsAppended() {
        let source = self.makeFile("a/f.txt");
        let directory = self.makeDirectory("a");

        XCTAssertEqual(self.softLinkManager.getTargetPath(source, to: directory).lastPathComponent, "f-1.txt");

        _ = self.makeFile("a/f-1.txt");
        XCTAssertEqual(self.softLinkManager.getTargetPath(source, to: directory).lastPathComponent, "f-2.txt");
    }

    // MARK: - Move here and replace with link

    func test_replaceWithSoftLink_thenFileIsMovedAndLinkTakesItsPlace() {
        for relative in [true, false] {
            self.relativePath.set(relative);
            let source = self.makeFile("from-\(relative)/q/f.txt");
            let target = self.makeDirectory("q/\(relative)").appendingPathComponent("f.txt");

            XCTAssertNoThrow(try self.softLinkManager.replaceWith(of: source, with: target));

            XCTAssertNil(self.destination(of: target), "the moved file is a real file");
            XCTAssertEqual(self.content(of: target), "from-\(relative)/q/f.txt");
            XCTAssertNotNil(self.destination(of: source), "a link is left behind");
            XCTAssertEqual(self.content(of: source), "from-\(relative)/q/f.txt");
        }
    }

    func test_replaceWithSoftLink_whenSourceIsFolder_thenContentsAreReachableFromBothPlaces() {
        self.relativePath.set(true);
        _ = self.makeFile("from/folder/f.txt");
        let source = self.root.appendingPathComponent("from/folder");
        let target = self.makeDirectory("to").appendingPathComponent("folder");

        XCTAssertNoThrow(try self.softLinkManager.replaceWith(of: source, with: target));

        XCTAssertEqual(self.content(of: target.appendingPathComponent("f.txt")), "from/folder/f.txt");
        XCTAssertEqual(self.content(of: source.appendingPathComponent("f.txt")), "from/folder/f.txt");
    }

    func test_replaceWithSoftLink_whenTargetExists_thenBothFilesAreUntouched() {
        let source = self.makeFile("from/f.txt");
        let target = self.makeFile("to/f.txt");

        XCTAssertThrowsError(try self.softLinkManager.replaceWith(of: source, with: target));

        XCTAssertNil(self.destination(of: source));
        XCTAssertEqual(self.content(of: source), "from/f.txt");
        XCTAssertEqual(self.content(of: target), "to/f.txt");
    }

    func test_replaceWithSoftLink_whenFolderIsMovedIntoItself_thenItIsUntouched() {
        let file = self.makeFile("folder/f.txt");
        let source = self.root.appendingPathComponent("folder");
        let target = self.makeDirectory("folder/inner").appendingPathComponent("folder");

        XCTAssertThrowsError(try self.softLinkManager.replaceWith(of: source, with: target));

        XCTAssertNil(self.destination(of: source));
        XCTAssertEqual(self.content(of: file), "folder/f.txt");
    }

    func test_replaceWithSoftLink_whenLinkFails_thenOriginalIsRestored() {
        class FailingLinkManager: SoftLinkManager {

            override func createLink(_ source: URL, _ target: URL) throws {
                throw CocoaError(.fileWriteNoPermission);
            }
        }

        let source = self.makeFile("from/f.txt");
        let target = self.makeDirectory("to").appendingPathComponent("f.txt");

        let manager = FailingLinkManager(relativePath: self.relativePath);
        XCTAssertThrowsError(try manager.replaceWith(of: source, with: target)) { error in
            let failure = error as? LinkFailure;
            XCTAssertEqual(failure?.outcome, .restored);
            XCTAssertEqual(failure?.steps.map { $0.stage }, [.move, .link, .restore]);
            XCTAssertEqual(failure?.revealURLs, [source]);
        };

        XCTAssertEqual(self.content(of: source), "from/f.txt");
        XCTAssertNil(self.destination(of: source));
        XCTAssertFalse(self.fileManager.fileExists(atPath: target.path));
    }

    // MARK: - Retries and recovery

    func test_replaceWithSoftLink_whenLinkIsBusy_thenOnlyLinkIsRetriedWithoutReportingAnError() {
        let source = self.makeFile("from/f.txt");
        let target = self.makeDirectory("to").appendingPathComponent("f.txt");
        var delays: [TimeInterval] = [];
        var attempts = 0;
        let operation = LinkOperation(wait: { delays.append($0) });

        let errors = LinkFailureAlert.collectErrors([source]) { item in
            try operation.run(from: item, to: target, replacing: true) { from, to in
                attempts += 1;

                if attempts < 3 {
                    throw NSError(domain: NSCocoaErrorDomain, code: NSFileWriteUnknownError,
                                  userInfo: [NSUnderlyingErrorKey: POSIXError(.EBUSY)]);
                }

                try self.softLinkManager.createLink(from, to);
            };
        };

        XCTAssertTrue(errors.isEmpty);
        XCTAssertEqual(delays, [0.1, 0.2]);
        XCTAssertNotNil(self.destination(of: source));
        XCTAssertEqual(self.content(of: source), "from/f.txt");
    }

    func test_replaceWithSoftLink_whenFifthAttemptFails_thenOriginalIsRestored() {
        let source = self.makeFile("from/f.txt");
        let target = self.makeDirectory("to").appendingPathComponent("f.txt");
        var delays: [TimeInterval] = [];
        let operation = LinkOperation(wait: { delays.append($0) });

        XCTAssertThrowsError(try operation.run(from: source, to: target, replacing: true) { _, _ in
            throw POSIXError(.EAGAIN);
        }) { error in
            let failure = error as? LinkFailure;
            XCTAssertEqual(failure?.outcome, .restored);
            XCTAssertEqual(failure?.steps.filter { $0.stage == .link }.count, 5);
            XCTAssertTrue(failure?.details(history: true).contains("5/5") == true);
        };

        XCTAssertEqual(delays, [0.1, 0.2, 0.4, 0.8]);
        XCTAssertEqual(self.content(of: source), "from/f.txt");
        XCTAssertFalse(self.fileManager.fileExists(atPath: target.path));
    }

    func test_replaceWithSoftLink_whenMoveAndRestoreFailTemporarily_thenEachIsRetriedSeparately() {
        let source = self.makeFile("from/f.txt");
        let target = self.makeDirectory("to").appendingPathComponent("f.txt");
        var delays: [TimeInterval] = [];
        var moves = 0;

        let operation = LinkOperation(move: { from, to in
            moves += 1;

            if moves == 1 || moves == 3 {
                throw POSIXError(.EBUSY);
            }

            try FileManager.default.moveItem(at: from, to: to);
        }, wait: { delays.append($0) });

        XCTAssertThrowsError(try operation.run(from: source, to: target, replacing: true) { _, _ in
            throw POSIXError(.EACCES);
        }) { error in
            XCTAssertEqual((error as? LinkFailure)?.outcome, .restored);
        };

        XCTAssertEqual(delays, [0.1, 0.1]);
        XCTAssertEqual(moves, 4);
        XCTAssertEqual(self.content(of: source), "from/f.txt");
    }

    func test_linkWith_whenErrorIsPermanent_thenOperationIsNotRetried() {
        let source = self.makeFile("from/f.txt");
        let target = self.makeDirectory("to").appendingPathComponent("f.txt");
        let operation = LinkOperation(wait: { _ in XCTFail("Permanent failure retried") });

        for code in [POSIXErrorCode.EACCES, .ENOSPC, .EEXIST, .EPERM] {
            XCTAssertThrowsError(try operation.run(from: source, to: target, replacing: false) { _, _ in
                throw POSIXError(code);
            }) { error in
                XCTAssertEqual((error as? LinkFailure)?.steps.count, 1);
            };
        }

        XCTAssertEqual(self.content(of: source), "from/f.txt");
    }

    func test_replaceWithSoftLink_whenSourceIsOccupiedDuringRetry_thenBothFilesAreKept() {
        let source = self.makeFile("from/f.txt");
        let target = self.makeDirectory("to").appendingPathComponent("f.txt");

        let operation = LinkOperation(wait: { _ in
            try! "new occupant".write(to: source, atomically: true, encoding: .utf8);
        });

        XCTAssertThrowsError(try operation.run(from: source, to: target, replacing: true) { _, _ in
            throw POSIXError(.EBUSY);
        }) { error in
            let failure = error as? LinkFailure;
            XCTAssertEqual(failure?.outcome, .moved);
            XCTAssertEqual(failure?.revealURLs, [target]);
            XCTAssertEqual(failure?.steps.count, 2);
        };

        XCTAssertEqual(self.content(of: source), "new occupant");
        XCTAssertEqual(self.content(of: target), "from/f.txt");
    }

    func test_replaceWithSoftLink_whenDanglingLinkOccupiesSource_thenRollbackIsSkipped() {
        let source = self.makeFile("from/f.txt");
        let target = self.makeDirectory("to").appendingPathComponent("f.txt");
        XCTAssertThrowsError(try LinkOperation().run(from: source, to: target, replacing: true) { _, _ in
            try FileManager.default.createSymbolicLink(atPath: source.path, withDestinationPath: "missing");
            throw POSIXError(.EEXIST);
        }) { error in
            XCTAssertEqual((error as? LinkFailure)?.outcome, .moved);
        };

        XCTAssertEqual(self.destination(of: source), "missing");
        XCTAssertEqual(self.content(of: target), "from/f.txt");
    }

    func test_replaceWithSoftLink_whenTargetChanges_thenRollbackIsSkipped() {
        let source = self.makeFile("from/f.txt");
        let target = self.makeDirectory("to").appendingPathComponent("f.txt");
        let saved = target.appendingPathExtension("saved");

        let operation = LinkOperation(wait: { _ in
            try! FileManager.default.moveItem(at: target, to: saved);
            try! "unrelated".write(to: target, atomically: true, encoding: .utf8);
        });

        XCTAssertThrowsError(try operation.run(from: source, to: target, replacing: true) { _, _ in
            throw POSIXError(.EBUSY);
        }) { error in
            XCTAssertEqual((error as? LinkFailure)?.outcome, .uncertain);
        };

        XCTAssertFalse(self.fileManager.fileExists(atPath: source.path));
        XCTAssertEqual(self.content(of: saved), "from/f.txt");
        XCTAssertEqual(self.content(of: target), "unrelated");
    }

    func test_hardLink_whenInterrupted_thenRetriesUntilSuccessful() throws {
        let source = self.makeFile("from/f.txt");
        let target = self.makeDirectory("to").appendingPathComponent("f.txt");
        var delays: [TimeInterval] = [];
        let operation = LinkOperation(wait: { delays.append($0) });

        try operation.run(from: source, to: target, replacing: false) { from, to in
            if delays.isEmpty {
                throw POSIXError(.EINTR);
            }

            try HardLinkManager().createLink(from, to);
        };

        XCTAssertEqual(delays, [0.1]);
        XCTAssertEqual(self.fileNumber(of: source), self.fileNumber(of: target));
    }

    func test_replaceWithSoftLink_whenRestoreFails_thenBothErrorsAndFileLocationAreReported() {
        let source = self.makeFile("from/f.txt");
        let target = self.makeDirectory("to").appendingPathComponent("f.txt");

        let operation = LinkOperation(move: { from, to in
            if from == target {
                throw POSIXError(.EROFS);
            }

            try FileManager.default.moveItem(at: from, to: to);
        });

        XCTAssertThrowsError(try operation.run(from: source, to: target, replacing: true) { _, _ in
            throw POSIXError(.EACCES);
        }) { error in
            let failure = error as? LinkFailure;
            XCTAssertEqual(failure?.outcome, .moved);
            XCTAssertEqual(failure?.steps.compactMap { ($0.error as? POSIXError)?.code }, [.EACCES, .EROFS]);
            XCTAssertTrue(failure?.details(history: false).contains(target.path) == true);
        };

        XCTAssertEqual(self.content(of: target), "from/f.txt");
    }

    func test_replaceWithSoftLink_whenCopyIsInterrupted_thenBothFilesAreKept() {
        let source = self.makeFile("from/f.txt");
        let target = self.makeDirectory("to").appendingPathComponent("f.txt");

        let operation = LinkOperation(move: { _, to in
            try "partial".write(to: to, atomically: true, encoding: .utf8);
            throw POSIXError(.ETIMEDOUT);
        }, wait: { _ in XCTFail("Ambiguous move retried") });

        XCTAssertThrowsError(try operation.run(from: source, to: target, replacing: true) { _, _ in
            XCTFail("Must not create a link after partial copy");
        }) { error in
            let failure = error as? LinkFailure;
            XCTAssertEqual(failure?.outcome, .uncertain);
            XCTAssertEqual(failure?.revealURLs.count, 2);
        };

        XCTAssertEqual(self.content(of: source), "from/f.txt");
        XCTAssertEqual(self.content(of: target), "partial");
    }

    func test_replaceWithSoftLink_whenMoveFailsAfterRename_thenOriginalIsRestored() {
        let source = self.makeFile("from/f.txt");
        let target = self.makeDirectory("to").appendingPathComponent("f.txt");

        let operation = LinkOperation(move: { from, to in
            try FileManager.default.moveItem(at: from, to: to);

            if from == source {
                throw POSIXError(.EINTR);
            }
        }, wait: { _ in XCTFail("Completed move retried") });

        XCTAssertThrowsError(try operation.run(from: source, to: target, replacing: true) { _, _ in
            XCTFail("Must not create a link after move failure");
        }) { error in
            XCTAssertEqual((error as? LinkFailure)?.outcome, .restored);
        };

        XCTAssertEqual(self.content(of: source), "from/f.txt");
        XCTAssertFalse(self.fileManager.fileExists(atPath: target.path));
    }

    // MARK: - Helpers

    private func makeRelativePathSetting(_ name: String) -> QuickSymlinkDefaults<Bool> {
        let suite = self.root.appendingPathComponent(name).path;

        return QuickSymlinkDefaults(key: "relative-path-strategy", defaultValue: true,
                                    suiteName: suite, legacySuiteName: suite);
    }

    private func makeDirectory(_ path: String) -> URL {
        let url = self.root.appendingPathComponent(path);
        try! self.fileManager.createDirectory(at: url, withIntermediateDirectories: true);

        return url;
    }

    /// Creates a file whose content is its own path, so a test can tell which file it reached.
    private func makeFile(_ path: String) -> URL {
        let url = self.root.appendingPathComponent(path);
        _ = try! self.fileManager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true);
        try! path.write(to: url, atomically: true, encoding: .utf8);

        return url;
    }

    private func link(_ manager: FileLinkManager, _ source: URL, into directory: URL) -> URL {
        let target: URL = manager.getTargetPath(source, to: directory);
        XCTAssertNoThrow(try manager.linkWith(of: source, with: target));

        return target;
    }

    private func destination(of url: URL) -> String? {
        return try? self.fileManager.destinationOfSymbolicLink(atPath: url.path);
    }

    private func content(of url: URL) -> String? {
        return try? String(contentsOf: url, encoding: .utf8);
    }

    private func fileNumber(of url: URL) -> Int? {
        return (try? self.fileManager.attributesOfItem(atPath: url.path))?[.systemFileNumber] as? Int;
    }
}
