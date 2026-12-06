import Observation

/// A route that keeps its identity while its observable model changes.
public struct PopoverItem<Model: AnyObject & Observable>: Hashable {
    public let model: Model

    public init(_ model: Model) {
        self.model = model
    }

    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.model === rhs.model
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(ObjectIdentifier(model))
    }
}
