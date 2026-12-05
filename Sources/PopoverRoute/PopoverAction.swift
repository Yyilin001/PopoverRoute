/// A lightweight action that requests presentation for a hashable value.
@MainActor
public struct PopoverAction: Sendable {
    private let handler: @MainActor @Sendable (PopoverValue) -> Void

    nonisolated init(handler: @escaping @MainActor @Sendable (PopoverValue) -> Void) {
        self.handler = handler
    }

    public func callAsFunction<Value: Hashable>(_ value: Value) {
        handler(PopoverValue(value))
    }
}
