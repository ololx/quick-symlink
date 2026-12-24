//
//  CopiedPaths.swift
//  quick-symlink
//

import AppKit

/// The paths copied with "Copy path from here", on a pasteboard that both extensions share.
/// They are stored as a list, because a file name can contain any separator character.
public class CopiedPaths {
    
    private static let type = NSPasteboard.PasteboardType(rawValue: "io.github.ololx.quick-symlink.paths");
    
    private let pasteboard: NSPasteboard;
    
    public init(pasteboard: NSPasteboard = NSPasteboard.init(name: NSPasteboard.Name.init(rawValue: "qs"))) {
        self.pasteboard = pasteboard;
    }
    
    public var isEmpty: Bool {
        return self.read().isEmpty;
    }
    
    public func write(_ paths: [String]) {
        self.pasteboard.declareTypes([CopiedPaths.type], owner: nil);
        self.pasteboard.setPropertyList(paths, forType: CopiedPaths.type);
    }
    
    public func read() -> [String] {
        return self.pasteboard.propertyList(forType: CopiedPaths.type) as? [String] ?? [];
    }
    
    /// Returns the paths and removes them, so that they are pasted only once.
    public func take() -> [String] {
        let paths = self.read();
        self.pasteboard.clearContents();
        
        return paths;
    }
}
