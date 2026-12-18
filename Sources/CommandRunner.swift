import Foundation

enum ActionError: Error, Equatable {
    case invalidCount, permission, safariRequired, targetChanged, cannotScroll, edge
    case selectionRequired, cannotOpen, cannotTransfer
}

enum CommandState: Equatable {
    case working(LocalCommand, completed: Int)
    case finished(LocalCommand)
    case failed(ActionError)
    case stopped
}

protocol ScrollSession: Sendable {
    func page(_ direction: ScrollDirection) async throws
}

@MainActor
protocol LocalActions {
    func open(_ app: LocalApp) async throws
    func beginScrolling() async throws -> any ScrollSession
    func transfer(_ text: String) throws
}

/// A single slot, with no backlog of commands to run against a later foreground app.
@MainActor
final class CommandRunner {
    private let actions: any LocalActions
    private let interval: Duration
    private let update: (CommandState) -> Void
    private var task: Task<Void, Never>?
    private(set) var active: LocalCommand?
    var isBusy: Bool { active != nil }

    init(actions: any LocalActions, interval: Duration = .milliseconds(1200),
         update: @escaping (CommandState) -> Void) {
        self.actions = actions
        self.interval = interval
        self.update = update
    }

    @discardableResult
    func start(_ command: LocalCommand, selection: String? = nil,
               scrollTarget: Task<any ScrollSession, Error>? = nil) -> Bool {
        if command == .stop {
            stop()
            return true
        }
        guard !isBusy else { return false }
        active = command
        task = Task {
            // The Task's cancellation flag belongs to this job even if another
            // job starts while macOS is still completing the previous request.
            guard !Task.isCancelled else { return }
            let outcome: CommandState
            do {
                switch command {
                case .open(let app):
                    try await actions.open(app)
                case .scroll(let direction, let count):
                    guard (1...3).contains(count) else { throw ActionError.invalidCount }
                    let target: any ScrollSession
                    if let scrollTarget {
                        target = try await scrollTarget.value
                    } else {
                        target = try await actions.beginScrolling()
                    }
                    for page in 1...count {
                        if page > 1 { try await Task.sleep(for: interval) }
                        try Task.checkCancellation()
                        try await target.page(direction)
                        try Task.checkCancellation()
                        update(.working(command, completed: page))
                    }
                case .transfer:
                    guard let selection else { throw ActionError.selectionRequired }
                    try actions.transfer(selection)
                case .stop: return
                }
                outcome = .finished(command)
            } catch {
                outcome = .failed(error as? ActionError ?? .cannotScroll)
            }
            guard !Task.isCancelled else { return }
            finish(outcome)
        }
        update(.working(command, completed: 0))
        return true
    }

    func stop() {
        guard isBusy else { return }
        task?.cancel()
        finish(.stopped)
    }

    private func finish(_ state: CommandState) {
        task = nil
        active = nil
        update(state)
    }
}
