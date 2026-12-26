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

    private let relativePath: QuickSymlinkDefaults<Bool>;

    init(relativePath: QuickSymlinkDefaults<Bool> = QuickSymlinkDefaults(
        key: "relative-path-strategy", defaultValue: true
    )) {
        self.relativePath = relativePath;
    }

    public func getDestinationPath(of: URL!, with: URL!) -> URL! {
        var destinationPath: Path = ResourcePath.of(url: of);
        if (self.relativePath.get()) {
            destinationPath = destinationPath.relativize(to: ResourcePath.of(url: with?.deletingLastPathComponent()));
        }

        return destinationPath.toUrl();
    }

    func createLink(_ source: URL, _ target: URL) throws {
        try FileManager.default.createSymbolicLink(
            at: target,
            withDestinationURL: self.getDestinationPath(of: source, with: target)
        );
    }

    public func linkWith(of: URL!, with: URL!) throws {
        try LinkOperation.init().run(from: of, to: with, replacing: false, link: self.createLink);
    }

    public func replaceWith(of: URL!, with: URL!) throws {
        try LinkOperation.init().run(from: of, to: with, replacing: true, link: self.createLink);
    }
}

public class HardLinkManager: FileLinkManager {

    func createLink(_ source: URL, _ target: URL) throws {
        try FileManager.default.linkItem(at: source, to: target);
    }

    public func linkWith(of: URL!, with: URL!) throws {
        try LinkOperation.init().run(from: of, to: with, replacing: false, link: self.createLink);
    }

    public func replaceWith(of: URL!, with: URL!) throws {
        try LinkOperation.init().run(from: of, to: with, replacing: true, link: self.createLink);
    }
}
