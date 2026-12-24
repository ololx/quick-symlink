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
    
    public static var name: String = Bundle.main.object(forInfoDictionaryKey: "QuickSymlinkAppGroup") as? String
        ?? "io.github.ololx.QuickSymlink";
}

public struct QuickSymlinkDefaults<T> {
    
    var key: String
    
    var defaultValue: T
}

public extension QuickSymlinkDefaults {
    
    func get() -> T {
        guard let valueUntyped = UserDefaults.init(suiteName: QuickSymlinkSuite.name)?.object(forKey: self.key) else {
            return self.defaultValue;
        }
        
        guard let value = valueUntyped as? T else {
            return self.defaultValue;
        }
        
        return value;
    }
    
    func set(_ value: T) {
        UserDefaults.init(suiteName: QuickSymlinkSuite.name)?.set(value, forKey: self.key);
    }
}
