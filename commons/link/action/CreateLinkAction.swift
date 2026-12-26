//
//  CreateLinkAction.swift
//  quick-symlink
//
//  Created by Alexander A. Kropotin on 02/08/2021.
//  Copyright © 2021 Alexander A. Kropotin. All rights reserved.
//

import Foundation
import FinderSync

public class CreateLinkAction: Action {
    
    private var finderController: FIFinderSyncController;
    
    private var fileLinkManager: FileLinkManager;
    
    public init(fileLinkManager: FileLinkManager!) {
        self.finderController = FIFinderSyncController.default();
        self.fileLinkManager = fileLinkManager;
    }
    
    public func execute() {
        // Finder's selection and target are valid only during the menu action.
        guard let selection = self.finderController.selectedItemURLs(),
              let directory = self.finderController.targetedURL() else {
            return;
        }

        let items = selection.isEmpty ? [directory] : selection;

        LinkFailureAlert.forEach(items) { [fileLinkManager] path in
            let parent = path == directory ? directory : path.deletingLastPathComponent();
            let targetPath = fileLinkManager.getTargetPath(path, to: parent);

            try fileLinkManager.linkWith(of: path, with: targetPath);
        };
    }
}
