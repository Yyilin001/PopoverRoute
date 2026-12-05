/// A value that holds one popover destination or an empty selection.
public struct PopoverSelection: Equatable {
    private(set) var route: PopoverValue?

    /// Creates an empty selection.
    public init() {
        self.init(route: nil)
    }

    /// Creates a selection containing the given destination value.
    public init<Value: Hashable>(_ value: Value) {
        self.init(route: PopoverValue(value))
    }

    init(route: PopoverValue?) {
        self.route = route
    }

    /// Indicates whether the selection contains a destination value.
    public var isEmpty: Bool { route == nil }

    /// Returns the selected value if its registered type matches `type`.
    public func value<Value: Hashable>(as type: Value.Type) -> Value? {
        route?.value(as: type)
    }

    /// Replaces the selection with the given destination value.
    public mutating func select<Value: Hashable>(_ value: Value) {
        route = PopoverValue(value)
    }

    /// Removes the selected destination value.
    public mutating func clear() {
        route = nil
    }
}

struct PopoverValue: Equatable {
    let type: ObjectIdentifier
    let payload: any Hashable

    init<Value: Hashable>(_ value: Value) {
        type = ObjectIdentifier(Value.self)
        payload = value
    }

    func value<Value: Hashable>(as type: Value.Type) -> Value? {
        guard self.type == ObjectIdentifier(type) else { return nil }
        return payload as? Value
    }

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.type == rhs.type && AnyHashable(lhs.payload) == AnyHashable(rhs.payload)
    }
}
