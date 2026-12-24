//
//  LinkFailureAlert.swift
//  quick-symlink
//

import AppKit

/// The file was moved, but no link could be put in its place.
public struct MovedWithoutLinkError: LocalizedError {
    
    let source: URL;
    
    let target: URL;
    
    let reason: Error;
    
    public var errorDescription: String? {
        return String(
            format: NSLocalizedString("MOVED_WITHOUT_LINK_MESSAGE", comment: ""),
            self.source.lastPathComponent,
            self.target.path,
            self.reason.localizedDescription
        );
    }
}

/// Tells the user which links could not be created.
public enum LinkFailureAlert {
    
    private static let maxMessages = 5;
    
    /// Runs the operation for each item, goes on after a failure, and shows all failures in one alert.
    public static func forEach<T>(_ items: [T], _ operation: (T) throws -> Void) {
        let errors = self.collectErrors(items, operation);
        if !errors.isEmpty {
            // Let Finder's menu call return first
            DispatchQueue.main.async { self.show(errors); }
        }
    }
    
    static func collectErrors<T>(_ items: [T], _ operation: (T) throws -> Void) -> [Error] {
        var errors: [Error] = [];
        for item in items {
            do {
                try operation(item);
            } catch {
                NSLog("Failed to create a link: %@", (error as NSError).description as NSString);
                errors.append(error);
            }
        }
        
        return errors;
    }
    
    static func message(for errors: [Error]) -> String {
        var lines = errors.prefix(self.maxMessages).map { $0.localizedDescription };
        if errors.count > self.maxMessages {
            lines.append("… (+\(errors.count - self.maxMessages))");
        }
        
        return lines.joined(separator: "\n\n");
    }
    
    private static func show(_ errors: [Error]) {
        let alert = NSAlert();
        alert.alertStyle = .warning;
        alert.messageText = NSLocalizedString("LINK_FAILURE_TITLE", comment: "");
        alert.informativeText = self.message(for: errors);
        
        NSApplication.shared.activate(ignoringOtherApps: true);
        alert.runModal();
    }
}
