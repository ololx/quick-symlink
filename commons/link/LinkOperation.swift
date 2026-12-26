//
//  LinkOperation.swift
//  quick-symlink
//

import Foundation
import Darwin

struct LinkFailure: Error {

    enum Outcome: String {

        case notMoved = "LINK_NOT_MOVED"
        case notLinked = "LINK_NOT_CREATED"
        case restored = "LINK_RESTORED"
        case moved = "LINK_NOT_RESTORED"
        case uncertain = "LINK_CHECK_BOTH"
    }

    struct Step {

        enum Stage: String {

            case move = "LINK_MOVE"
            case link = "LINK_CREATE"
            case restore = "LINK_RESTORE"
        }

        let stage: Stage;

        let error: Error?;
    }

    let source: URL;

    let target: URL;

    let outcome: Outcome;

    let steps: [Step];

    var needsAttention: Bool {
        return self.outcome == .moved || self.outcome == .uncertain;
    }
}

// Inspect the directory entry itself. A dangling symlink also occupies a name.
private enum Entry: Equatable {

    case absent, unknown
    case file(dev_t, ino_t, time_t, Int)

    init(_ url: URL) {
        var info = stat();
        if lstat(url.path, &info) == 0 {
            self = .file(info.st_dev, info.st_ino, info.st_birthtimespec.tv_sec, info.st_birthtimespec.tv_nsec);
        } else {
            self = errno == ENOENT ? .absent : .unknown;
        }
    }

    var exists: Bool {
        if case .file = self {
            return true;
        }

        return false;
    }

    // A rename keeps the file's identity. A move across volumes creates a new file.
    func matchesAfterMove(from previous: Entry) -> Bool {
        guard case let .file(device, _, _, _) = self,
              case let .file(oldDevice, _, _, _) = previous else {
            return false;
        }

        return device != oldDevice || self == previous;
    }
}

/// One operation per item. The Finder actions run these on a serial worker queue.
struct LinkOperation {

    typealias Action = (URL, URL) throws -> Void;

    private let move: Action;

    private let wait: (TimeInterval) -> Void;

    private static let delays: [TimeInterval] = [0.1, 0.2, 0.4, 0.8];

    init(move: @escaping Action = FileManager.default.moveItem(at:to:),
         wait: @escaping (TimeInterval) -> Void = Thread.sleep(forTimeInterval:)) {
        self.move = move;
        self.wait = wait;
    }

    private func isTransient(_ error: Error) -> Bool {
        var cause = error as NSError;

        // Foundation wraps file system errors in NSCocoaErrorDomain.
        if cause.domain == NSCocoaErrorDomain {
            guard let underlying = cause.userInfo[NSUnderlyingErrorKey] as? NSError else {
                return false;
            }

            cause = underlying;
        }

        return cause.domain == NSPOSIXErrorDomain &&
            [EBUSY, EAGAIN, EINTR, ETIMEDOUT, ESTALE].contains(Int32(clamping: cause.code));
    }

    private func attempt(_ stage: LinkFailure.Step.Stage, steps: inout [LinkFailure.Step],
                         safeToRepeat: () -> Bool, action: () throws -> Void) -> Bool {
        for index in 0...Self.delays.count {
            do {
                try action();
                steps.append(.init(stage: stage, error: nil));
                return true;
            } catch {
                steps.append(.init(stage: stage, error: error));

                guard index < Self.delays.count, self.isTransient(error), safeToRepeat() else {
                    return false;
                }

                self.wait(Self.delays[index]);
                guard safeToRepeat() else {
                    return false;
                }
            }
        }

        return false;
    }

    func run(from source: URL, to target: URL, replacing: Bool, link: Action) throws {
        var steps: [LinkFailure.Step] = [];
        let original = Entry(source);

        func failure(_ outcome: LinkFailure.Outcome) -> LinkFailure {
            return LinkFailure(source: source, target: target, outcome: outcome, steps: steps);
        }

        func canStart() -> Bool {
            return original.exists && Entry(source) == original && Entry(target) == .absent;
        }

        if !replacing {
            guard self.attempt(.link, steps: &steps, safeToRepeat: canStart, action: {
                try link(source, target);
            }) else {
                throw failure(.notLinked);
            }

            return;
        }

        // Check for a collision even when the name belongs to a dangling symlink.
        if Entry(target).exists {
            steps.append(.init(stage: .move, error: POSIXError(.EEXIST)));
            throw failure(.notMoved);
        }

        let moved = self.attempt(.move, steps: &steps, safeToRepeat: canStart) {
            try self.move(source, target);
        };

        let atSource = Entry(source);
        let atTarget = Entry(target);

        if !moved {
            if atSource == original && atTarget == .absent {
                throw failure(.notMoved);
            }

            // A failed cross-volume move can leave a partial copy. Never remove it
            // or move it back unless we can identify the original unambiguously.
            guard atSource == .absent, original.exists, atTarget == original else {
                throw failure(.uncertain);
            }
        }

        guard atTarget.matchesAfterMove(from: original), atSource == .absent else {
            throw failure(.uncertain);
        }

        func canRestore() -> Bool {
            return Entry(source) == .absent && Entry(target) == atTarget;
        }

        if moved && self.attempt(.link, steps: &steps, safeToRepeat: canRestore, action: {
            try link(target, source);
        }) {
            return;
        }

        guard Entry(target) == atTarget else {
            throw failure(.uncertain);
        }

        let beforeReturn = Entry(source);
        guard beforeReturn == .absent else {
            throw failure(beforeReturn.exists ? .moved : .uncertain);
        }

        let restored = self.attempt(.restore, steps: &steps, safeToRepeat: canRestore) {
            try self.move(target, source);
        };

        if restored && Entry(source).matchesAfterMove(from: atTarget) && Entry(target) == .absent {
            throw failure(.restored);
        }

        if Entry(target) == atTarget && Entry(source) == .absent {
            throw failure(.moved);
        }

        throw failure(.uncertain);
    }
}
