//
//  FileLinkManagerTest.swift
//  quick-symlink-tests
//

import XCTest

class FileLinkManagerTest: XCTestCase {
    
    private let fileManager = FileManager.default;
    
    private var root: URL!;
    
    private var originalSuiteName: String!;
    
    override func setUp() {
        super.setUp();
        
        self.root = self.fileManager.temporaryDirectory
            .resolvingSymlinksInPath()
            .appendingPathComponent("quick-symlink-tests-\(UUID().uuidString)");
        try! self.fileManager.createDirectory(at: self.root, withIntermediateDirectories: true);
        
        // A suite name that is a path keeps the settings in the temporary folder, away from the user's own
        self.originalSuiteName = QuickSymlinkSuite.name;
        QuickSymlinkSuite.name = self.root.appendingPathComponent("settings").path;
    }
    
    override func tearDown() {
        QuickSymlinkSuite.name = self.originalSuiteName;
        try? self.fileManager.removeItem(at: self.root);
        
        super.tearDown();
    }
    
    // MARK: - Symbolic links
    
    func test_softLink_whenRelativePathIsOn_thenLinkIsRelativeAndResolves() {
        self.setRelativePath(true);
        let source = self.makeFile("p/q/f.txt");
        
        let link = self.link(SoftLinkManager(), source, into: self.makeDirectory("q/r"));
        
        XCTAssertEqual(self.destination(of: link), "./../../p/q/f.txt");
        XCTAssertEqual(self.content(of: link), "p/q/f.txt");
    }
    
    func test_softLink_whenRelativePathIsOff_thenLinkIsAbsoluteAndResolves() {
        self.setRelativePath(false);
        let source = self.makeFile("a/f.txt");
        
        let link = self.link(SoftLinkManager(), source, into: self.makeDirectory("b"));
        
        XCTAssertEqual(self.destination(of: link), source.path);
        XCTAssertEqual(self.content(of: link), "a/f.txt");
    }
    
    func test_softLink_whenNamesHaveSpacesAndUnicode_thenLinkResolves() {
        for relative in [true, false] {
            self.setRelativePath(relative);
            let source = self.makeFile("my dir/ü/файл 1%20.txt");
            
            let link = self.link(SoftLinkManager(), source, into: self.makeDirectory("other dir"));
            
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
        
        XCTAssertEqual(SoftLinkManager().getTargetPath(source, to: directory).lastPathComponent, "f-1.txt");
        
        _ = self.makeFile("a/f-1.txt");
        XCTAssertEqual(SoftLinkManager().getTargetPath(source, to: directory).lastPathComponent, "f-2.txt");
    }
    
    // MARK: - Move here and replace with link
    
    func test_replaceWithSoftLink_thenFileIsMovedAndLinkTakesItsPlace() {
        for relative in [true, false] {
            self.setRelativePath(relative);
            let source = self.makeFile("from-\(relative)/q/f.txt");
            let target = self.makeDirectory("q/\(relative)").appendingPathComponent("f.txt");
            
            XCTAssertNoThrow(try SoftLinkManager().replaceWith(of: source, with: target));
            
            XCTAssertNil(self.destination(of: target), "the moved file is a real file");
            XCTAssertEqual(self.content(of: target), "from-\(relative)/q/f.txt");
            XCTAssertNotNil(self.destination(of: source), "a link is left behind");
            XCTAssertEqual(self.content(of: source), "from-\(relative)/q/f.txt");
        }
    }
    
    func test_replaceWithSoftLink_whenSourceIsFolder_thenContentsAreReachableFromBothPlaces() {
        self.setRelativePath(true);
        _ = self.makeFile("from/folder/f.txt");
        let source = self.root.appendingPathComponent("from/folder");
        let target = self.makeDirectory("to").appendingPathComponent("folder");
        
        XCTAssertNoThrow(try SoftLinkManager().replaceWith(of: source, with: target));
        
        XCTAssertEqual(self.content(of: target.appendingPathComponent("f.txt")), "from/folder/f.txt");
        XCTAssertEqual(self.content(of: source.appendingPathComponent("f.txt")), "from/folder/f.txt");
    }
    
    func test_replaceWithSoftLink_whenTargetExists_thenBothFilesAreUntouched() {
        let source = self.makeFile("from/f.txt");
        let target = self.makeFile("to/f.txt");
        
        XCTAssertThrowsError(try SoftLinkManager().replaceWith(of: source, with: target));
        
        XCTAssertNil(self.destination(of: source));
        XCTAssertEqual(self.content(of: source), "from/f.txt");
        XCTAssertEqual(self.content(of: target), "to/f.txt");
    }
    
    func test_replaceWithSoftLink_whenFolderIsMovedIntoItself_thenItIsUntouched() {
        let file = self.makeFile("folder/f.txt");
        let source = self.root.appendingPathComponent("folder");
        let target = self.makeDirectory("folder/inner").appendingPathComponent("folder");
        
        XCTAssertThrowsError(try SoftLinkManager().replaceWith(of: source, with: target));
        
        XCTAssertNil(self.destination(of: source));
        XCTAssertEqual(self.content(of: file), "folder/f.txt");
    }
    
    func test_replaceWithSoftLink_whenLinkFailsAfterMove_thenErrorTellsWhereTheFileIs() {
        class FailingLinkManager: SoftLinkManager {
            override func linkWith(of: URL!, with: URL!) throws { throw CocoaError(.fileWriteNoPermission); }
        }
        let source = self.makeFile("from/f.txt");
        let target = self.makeDirectory("to").appendingPathComponent("f.txt");
        
        XCTAssertThrowsError(try FailingLinkManager().replaceWith(of: source, with: target)) { error in
            XCTAssertEqual((error as? MovedWithoutLinkError)?.target, target);
        };
        XCTAssertEqual(self.content(of: target), "from/f.txt");
    }
    
    // MARK: - Helpers
    
    private func setRelativePath(_ value: Bool) {
        QuickSymlinkDefaults(key: "relative-path-strategy", defaultValue: true).set(value);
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
