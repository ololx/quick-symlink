//
//  PathTypeDefaults.swift
//  quick-symlink
//
//  Created by Alexander A. Kropotin on 17/09/2021.
//  Copyright © 2021 Alexander A. Kropotin. All rights reserved.
//

import Foundation

/// The app group that the app and the extensions share their settings in.
/// Its name comes from Info.plist, because signed builds need the team identifier in front.
public enum QuickSymlinkSuite {

    static let legacyName = "io.github.ololx.QuickSymlink";

    public static let name: String = Bundle.main.object(forInfoDictionaryKey: "QuickSymlinkAppGroup") as? String
        ?? legacyName;
}

public struct QuickSymlinkDefaults<T> {

    private let key: String;

    private let defaultValue: T;

    private let suiteName: String;

    private let legacySuiteName: String;

    init(
        key: String,
        defaultValue: T,
        suiteName: String = QuickSymlinkSuite.name,
        legacySuiteName: String = QuickSymlinkSuite.legacyName
    ) {
        self.key = key;
        self.defaultValue = defaultValue;
        self.suiteName = suiteName;
        self.legacySuiteName = legacySuiteName;
    }
}

public extension QuickSymlinkDefaults {

    func get() -> T {
        guard let current = UserDefaults.init(suiteName: self.suiteName) else {
            return self.defaultValue;
        }

        if let value = current.object(forKey: self.key) {
            return value as? T ?? self.defaultValue;
        }

        // Share the result with Finder even if the old group has no saved value.
        let checkedKey = "legacy-app-group-checked.\(self.key)";
        guard self.suiteName != self.legacySuiteName,
              !current.bool(forKey: checkedKey),
              let legacy = UserDefaults.init(suiteName: self.legacySuiteName) else {
            return self.defaultValue;
        }

        defer {
            current.set(true, forKey: checkedKey);
        }

        guard let value = legacy.persistentDomain(forName: self.legacySuiteName)?[self.key] as? T else {
            return self.defaultValue;
        }

        current.set(value, forKey: self.key);

        return value;
    }

    func set(_ value: T) {
        UserDefaults.init(suiteName: self.suiteName)?.set(value, forKey: self.key);
    }
}
