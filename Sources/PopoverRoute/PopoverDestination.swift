import SwiftUI

extension View {
    /// Registers content for the given type. A matching `popoverAnchor` supplies the source view.
    @MainActor
    public func popoverDestination<Value: Hashable, Destination: View>(
        for type: Value.Type,
        @ViewBuilder destination: @escaping (Value) -> Destination
    ) -> some View {
        modifier(PopoverContentModifier(match: .type(ObjectIdentifier(type))) { value in
            value.value(as: type).map { AnyView(destination($0)) }
        })
    }

    /// Registers content for the given value. A matching `popoverAnchor` supplies the source view.
    @MainActor
    public func popoverDestination<Value: Hashable, Destination: View>(
        value: Value,
        @ViewBuilder destination: @escaping () -> Destination
    ) -> some View {
        modifier(PopoverContentModifier(match: .value(PopoverValue(value))) { _ in
            AnyView(destination())
        })
    }
}

struct PopoverRegistrations: Equatable {
    var anchors: [PopoverRegistration] = []
    var contents: [PopoverContentRegistration] = []
}

struct PopoverRegistrationsKey: PreferenceKey {
    static var defaultValue: PopoverRegistrations { PopoverRegistrations() }

    static func reduce(value: inout PopoverRegistrations, nextValue: () -> PopoverRegistrations) {
        let next = nextValue()
        value.anchors.append(contentsOf: next.anchors)
        value.contents.append(contentsOf: next.contents)
    }
}

@MainActor
final class PopoverContentRegistration: Equatable {
    let registration: PopoverRegistration
    let makeContent: @MainActor (PopoverValue) -> AnyView?

    init(registration: PopoverRegistration, makeContent: @escaping @MainActor (PopoverValue) -> AnyView?) {
        self.registration = registration
        self.makeContent = makeContent
    }

    nonisolated static func == (lhs: PopoverContentRegistration, rhs: PopoverContentRegistration) -> Bool {
        // A new builder must be installed even when the registration's route and ID stay the same.
        lhs === rhs
    }
}

private struct PopoverContentModifier: ViewModifier {
    @State private var id = UUID()
    let match: PopoverRegistration.Match
    let makeContent: @MainActor (PopoverValue) -> AnyView?

    func body(content: Content) -> some View {
        let definition = PopoverContentRegistration(
            registration: PopoverRegistration(id: id, match: match),
            makeContent: makeContent
        )
        content.transformPreference(PopoverRegistrationsKey.self) { $0.contents.append(definition) }
    }
}
