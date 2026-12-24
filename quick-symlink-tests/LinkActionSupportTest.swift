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
        defer { pasteboard.releaseGlobally(); }
        let copiedPaths = CopiedPaths(pasteboard: pasteboard);
        let paths = ["/a/one; two.txt", "/a/;", "/a/line\nbreak", "/a/ü"];
        
        XCTAssertTrue(copiedPaths.isEmpty);
        copiedPaths.write(paths);
        
        XCTAssertFalse(copiedPaths.isEmpty);
        XCTAssertEqual(copiedPaths.take(), paths);
        XCTAssertTrue(copiedPaths.isEmpty, "paths are pasted only once");
    }
    
    func test_collectErrors_whenOneItemFails_thenTheOthersStillRun() {
        var done: [Int] = [];
        
        let errors = LinkFailureAlert.collectErrors([1, 2, 3]) { item in
            if item == 2 { throw TestError(errorDescription: "two"); }
            done.append(item);
        };
        
        XCTAssertEqual(done, [1, 3]);
        XCTAssertEqual(LinkFailureAlert.message(for: errors), "two");
    }
    
    func test_message_whenManyItemsFail_thenListIsShortened() {
        let errors = (1...7).map { TestError(errorDescription: "\($0)") };
        
        XCTAssertEqual(LinkFailureAlert.message(for: errors), "1\n\n2\n\n3\n\n4\n\n5\n\n… (+2)");
    }
}
