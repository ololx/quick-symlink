//
//  QuickSymlinkDefaultsTest.swift
//  quick-symlink-tests
//

import XCTest

final class QuickSymlinkDefaultsTest: XCTestCase {

    private let key = "relative-path-strategy";

    private let root = FileManager.default.temporaryDirectory
        .resolvingSymlinksInPath()
        .appendingPathComponent(UUID().uuidString);

    private var legacyName: String {
        return self.root.appendingPathComponent("legacy").path;
    }

    private var currentName: String {
        return self.root.appendingPathComponent("current").path;
    }

    private var legacy: UserDefaults!;

    private var current: UserDefaults!;

    private var setting: QuickSymlinkDefaults<Bool> {
        return QuickSymlinkDefaults(key: self.key, defaultValue: true,
                                    suiteName: self.currentName, legacySuiteName: self.legacyName);
    }

    override func setUpWithError() throws {
        try FileManager.default.createDirectory(at: self.root, withIntermediateDirectories: true);
        self.legacy = try XCTUnwrap(UserDefaults(suiteName: self.legacyName));
        self.current = try XCTUnwrap(UserDefaults(suiteName: self.currentName));
    }

    override func tearDownWithError() throws {
        try FileManager.default.removeItem(at: self.root);
    }

    func test_get_whenRelativePathsAreDisabled_thenValueIsMigrated() {
        self.legacy.set(false, forKey: self.key);

        XCTAssertFalse(self.setting.get());
        XCTAssertEqual(self.current.object(forKey: self.key) as? Bool, false);
        XCTAssertEqual(self.legacy.object(forKey: self.key) as? Bool, false);
    }

    func test_get_whenSavedValueMatchesDefault_thenOnlyThatSettingIsMigrated() {
        self.legacy.set(true, forKey: self.key);
        self.legacy.set("unrelated", forKey: "other");

        XCTAssertTrue(self.setting.get());
        XCTAssertEqual(self.current.object(forKey: self.key) as? Bool, true);
        XCTAssertNil(self.current.object(forKey: "other"));
    }

    func test_get_whenBothGroupsHaveValues_thenCurrentValueIsUsed() {
        self.legacy.set(true, forKey: self.key);
        self.current.set(false, forKey: self.key);

        XCTAssertFalse(self.setting.get());
        XCTAssertEqual(self.current.object(forKey: self.key) as? Bool, false);
    }

    func test_set_whenValueIsMigrated_thenOnlyCurrentGroupIsUpdated() {
        self.legacy.set(false, forKey: self.key);
        XCTAssertFalse(self.setting.get());

        self.setting.set(true);

        XCTAssertTrue(self.setting.get());
        XCTAssertEqual(self.current.object(forKey: self.key) as? Bool, true);
        XCTAssertEqual(self.legacy.object(forKey: self.key) as? Bool, false);
    }

    func test_get_whenNeitherGroupHasValue_thenDefaultIsNotSaved() {
        XCTAssertTrue(self.setting.get());
        XCTAssertNil(self.current.object(forKey: self.key));
        XCTAssertNil(self.legacy.object(forKey: self.key));
    }

    func test_get_whenLegacyValueIsMissing_thenItIsCheckedOnlyOnce() {
        XCTAssertTrue(self.setting.get());
        self.legacy.set(false, forKey: self.key);

        // A new reader (for example Finder) should see that the app already checked.
        XCTAssertTrue(self.setting.get());
        XCTAssertNil(self.current.object(forKey: self.key));
    }

    func test_get_whenMigratedValueIsRemoved_thenLegacyValueIsNotRestored() {
        self.legacy.set(false, forKey: self.key);
        XCTAssertFalse(self.setting.get());
        self.current.removeObject(forKey: self.key);

        XCTAssertTrue(self.setting.get());
        XCTAssertNil(self.current.object(forKey: self.key));
    }

    func test_get_whenAnotherKeyWasChecked_thenMigrationStillRuns() {
        XCTAssertTrue(self.setting.get());
        self.legacy.set(false, forKey: "other");
        let other = QuickSymlinkDefaults(key: "other", defaultValue: true,
                                         suiteName: self.currentName, legacySuiteName: self.legacyName);

        XCTAssertFalse(other.get());
        XCTAssertEqual(self.current.object(forKey: "other") as? Bool, false);
    }

    func test_get_whenLegacyValueHasWrongType_thenDefaultIsUsed() {
        self.legacy.set("invalid", forKey: self.key);

        XCTAssertTrue(self.setting.get());
        XCTAssertNil(self.current.object(forKey: self.key));
    }

    func test_get_whenGroupIsUnchanged_thenSameStoreIsUsed() {
        let unchanged = QuickSymlinkDefaults(key: self.key, defaultValue: true,
                                            suiteName: self.legacyName, legacySuiteName: self.legacyName);
        XCTAssertTrue(unchanged.get());
        XCTAssertNil(self.legacy.object(forKey: self.key));

        unchanged.set(false);
        XCTAssertFalse(unchanged.get());
        XCTAssertEqual(self.legacy.object(forKey: self.key) as? Bool, false);
    }
}
