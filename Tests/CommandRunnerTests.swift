import Foundation

@MainActor
private final class FakeActions: LocalActions, ScrollSession {
    var opened: [LocalApp] = []
    var transfers: [String] = []
    var pages: [ScrollDirection] = []
    var captures = 0
    var targetValid = true
    var denied = false
    var pendingOpen: CheckedContinuation<Void, Never>?

    func open(_ app: LocalApp) async throws {
        opened.append(app)
        await withCheckedContinuation { pendingOpen = $0 }
    }

    func beginScrolling() throws -> any ScrollSession {
        captures += 1
        if denied { throw ActionError.permission }
        return self
    }

    func page(_ direction: ScrollDirection) async throws {
        guard targetValid else { throw ActionError.targetChanged }
        pages.append(direction)
    }

    func transfer(_ text: String) throws { transfers.append(text) }
}

@main @MainActor
struct CommandRunnerTests {
    static func main() async {
        let actions = FakeActions()
        var states: [CommandState] = []
        var afterFirstPage: (() -> Void)?
        let runner = CommandRunner(actions: actions, interval: .milliseconds(15)) { state in
            states.append(state)
            if case .working(.scroll, completed: 1) = state { afterFirstPage?() }
        }
        func waitFor(_ check: () -> Bool) async {
            for _ in 0..<200 {
                if check() { return }
                try? await Task.sleep(for: .milliseconds(5))
            }
            fatalError("Timed out, states: \(states)")
        }
        let down = LocalCommand.scroll(.down, 3)
        precondition(runner.start(down))
        precondition(!runner.start(.open(.textEdit)))
        await waitFor { !runner.isBusy }
        precondition(actions.pages == [.down, .down, .down] && actions.captures == 1)
        precondition(states.contains(.working(down, completed: 1)) && states.last == .finished(down))
        precondition(actions.opened.isEmpty)
        print("PASS serial execution and page progress")

        actions.pages.removeAll()
        afterFirstPage = { [weak runner] in runner?.start(.stop) }
        precondition(runner.start(down))
        await waitFor { !runner.isBusy }
        precondition(!runner.isBusy && states.last == .stopped)
        try? await Task.sleep(for: .milliseconds(60))
        precondition(actions.pages.count == 1 && states.last == .stopped)
        print("PASS stop between pages")

        actions.pages.removeAll()
        afterFirstPage = { actions.targetValid = false }
        precondition(runner.start(.scroll(.up, 2)))
        await waitFor { !runner.isBusy }
        afterFirstPage = nil
        precondition(actions.pages == [.up] && states.last == .failed(.targetChanged))
        print("PASS changed target aborts remaining pages")

        let original = FakeActions()
        let target = Task<any ScrollSession, Error> { original }
        original.targetValid = false
        let previousCaptures = actions.captures
        precondition(runner.start(down, scrollTarget: target))
        await waitFor { !runner.isBusy }
        precondition(states.last == .failed(.targetChanged) && original.pages.isEmpty)
        precondition(previousCaptures == actions.captures && actions.pages == [.up])
        print("PASS spoken scroll never recaptures a changed target")

        actions.denied = true
        precondition(runner.start(down))
        await waitFor { !runner.isBusy }
        precondition(states.last == .failed(.permission) && actions.pages == [.up])
        precondition(runner.start(.scroll(.down, 4)))
        await waitFor { !runner.isBusy }
        precondition(states.last == .failed(.invalidCount))
        print("PASS permission and count checks")

        precondition(runner.start(.transfer))
        await waitFor { !runner.isBusy }
        precondition(states.last == .failed(.selectionRequired) && actions.transfers.isEmpty)
        precondition(runner.start(.transfer, selection: "do not dispatch"))
        runner.stop()
        await Task.yield()
        precondition(actions.transfers.isEmpty && states.last == .stopped)
        print("PASS missing selection and stop before dispatch")

        precondition(runner.start(.open(.safari)))
        await waitFor { actions.pendingOpen != nil }
        runner.stop()
        precondition(runner.start(.transfer, selection: "เปิด TextEdit"))
        await waitFor { !runner.isBusy }
        actions.pendingOpen?.resume()
        await Task.yield()
        precondition(actions.opened == [.safari] && actions.transfers == ["เปิด TextEdit"])
        precondition(states.last == .finished(.transfer) && !states.contains(.finished(.open(.safari))))
        print("PASS late response ignored and selection stays inert")
    }
}
