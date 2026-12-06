import SwiftUI

/// A popover view that SwiftUI constructs from the selected route.
@MainActor
public protocol PopoverDestinationView: View {
    associatedtype Route: Hashable

    init(route: Route)
}

extension View {
    /// Registers a view type for its `PopoverDestinationView.Route`.
    /// A matching `popoverAnchor` supplies the source view.
    @MainActor
    public func popoverDestination<Destination: PopoverDestinationView>(
        _ destination: Destination.Type
    ) -> some View {
        modifier(PopoverContentModifier(destination: destination))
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

struct PopoverContentRegistration: Equatable {
    let id: UUID
    let type: ObjectIdentifier
    let destinationType: ObjectIdentifier
    let makeContent: @MainActor (PopoverValue) -> AnyView?

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.id == rhs.id && lhs.type == rhs.type && lhs.destinationType == rhs.destinationType
    }
}

private struct PopoverContentModifier<Destination: PopoverDestinationView>: ViewModifier {
    @State private var id = UUID()
    let destination: Destination.Type

    func body(content: Content) -> some View {
        let definition = PopoverContentRegistration(
            id: id,
            type: ObjectIdentifier(Destination.Route.self),
            destinationType: ObjectIdentifier(destination)
        ) { [destination] value in
            value.value(as: Destination.Route.self).map { AnyView(destination.init(route: $0)) }
        }
        content.transformPreference(PopoverRegistrationsKey.self) { $0.contents.append(definition) }
    }
}
