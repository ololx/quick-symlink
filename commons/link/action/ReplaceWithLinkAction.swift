//
//  ReplaceWithLinkAction.swift
//  quick-symlink
//
//  Created by Alexander A. Kropotin on 15/07/2021.
//  Copyright © 2021 Alexander A. Kropotin. All rights reserved.
//

import Foundation
import FinderSync

public class ReplaceWithLinkAction: Action {
    
    private var finderController: FIFinderSyncController;
    
    private var fileLinkManager: FileLinkManager;
    
    public init(fileLinkManager: FileLinkManager!) {
        self.finderController = FIFinderSyncController.default();
        self.fileLinkManager = fileLinkManager;
    }
    
    public func execute() {
        guard let target = self.finderController.targetedURL() else {
            return;
        }

        let paths = CopiedPaths.init().take().map { URL.init(fileURLWithPath: $0) };

        LinkFailureAlert.forEach(paths) { [fileLinkManager] pathUrl in
            let targetPath = fileLinkManager.getTargetPath(pathUrl, to: target);

            try fileLinkManager.replaceWith(of: pathUrl, with: targetPath);
        };
    }
}
