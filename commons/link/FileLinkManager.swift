//
//  FileManagerAdapter.swift
//  quick-symlink
//
//  Created by Alexander A. Kropotin on 01/09/2021.
//  Copyright © 2021 Alexander A. Kropotin. All rights reserved.
//

import Foundation
import FinderSync

public protocol FileLinkManager {
    
    func linkWith(of: URL!, with: URL!) throws;
    
    func replaceWith(of: URL!, with: URL!) throws;
}

public extension FileLinkManager {
    
    func getDestinationPath(of: URL!, with: URL!) -> URL! {
        var destinationPath: Path = ResourcePath.of(url: of);
        if (QuickSymlinkDefaults(key: "relative-path-strategy", defaultValue: true).get()) {
            destinationPath = destinationPath.relativize(to: ResourcePath.of(url: with?.deletingLastPathComponent()));
        }
        
        return destinationPath.toUrl();
    }
    
    func getTargetPath(_ from: URL!, to: URL!) -> URL! {
        let originSourceName = from.absoluteURL.deletingPathExtension().lastPathComponent;
        let fileType = from.absoluteURL.pathExtension;
        
        var fileExtention = fileType;
        if !fileType.isEmpty {
            fileExtention = ".\(fileType)"
        }
        
        var fileName = "\(originSourceName)\(fileExtention)";
        var counter = 1
        var targetPath = to;
        targetPath = targetPath?.appendingPathComponent(fileName);
        
        while FileManager.default.fileExists(atPath: (targetPath?.path)!) {
            fileName = "\(originSourceName)-\(counter)\(fileExtention)";
            counter += 1;
            targetPath = to.appendingPathComponent(fileName);
        }
        
        return targetPath!;
    }
}

public class SoftLinkManager: FileLinkManager {
    
    public func linkWith(of: URL!, with: URL!) throws {
        try FileManager.default.createSymbolicLink(at: with!, withDestinationURL: self.getDestinationPath(of: of, with: with));
    }
    
    public func replaceWith(of: URL!, with: URL!) throws {
        //FIXME: Add checking for existance of file & resolving this case with symply pastle link
        try FileManager.default.moveItem(at: of, to: with);
        do {
            try self.linkWith(of: with, with: of);
        } catch {
            throw MovedWithoutLinkError(source: of, target: with, reason: error);
        }
    }
}

public class HardLinkManager: FileLinkManager {
    
    public func linkWith(of: URL!, with: URL!) throws {
        try FileManager.default.linkItem(at: of, to: with);
    }
    
    public func replaceWith(of: URL!, with: URL!) throws {
        try FileManager.default.moveItem(at: of, to: with);
        do {
            try self.linkWith(of: with, with: of);
        } catch {
            throw MovedWithoutLinkError(source: of, target: with, reason: error);
        }
    }
}
