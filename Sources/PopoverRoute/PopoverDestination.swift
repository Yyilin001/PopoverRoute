import SwiftUI

extension View {
    /// Registers this view as the anchor for requests of the given type.
    @MainActor
    public func popoverDestination<Value: Hashable, Destination: View>(
        for type: Value.Type,
        attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds),
        arrowEdge: Edge? = nil,
        @ViewBuilder destination: @escaping (Value) -> Destination
    ) -> some View {
        modifier(PopoverDestinationModifier(
            match: .type(ObjectIdentifier(type)),
            attachmentAnchor: attachmentAnchor,
            arrowEdge: arrowEdge
        ) { value in
            value.value(as: type).map(destination)
        })
    }

    /// Registers this view as the anchor for requests equal to the given value.
    @MainActor
    public func popoverDestination<Value: Hashable, Destination: View>(
        value: Value,
        attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds),
        arrowEdge: Edge? = nil,
        @ViewBuilder destination: @escaping () -> Destination
    ) -> some View {
        modifier(PopoverDestinationModifier(
            match: .value(PopoverValue(value)),
            attachmentAnchor: attachmentAnchor,
            arrowEdge: arrowEdge
        ) { _ in
            destination()
        })
    }
}

struct PopoverDestinationsKey: PreferenceKey {
    static var defaultValue: [PopoverRegistration] { [] }

    static func reduce(value: inout [PopoverRegistration], nextValue: () -> [PopoverRegistration]) {
        value.append(contentsOf: nextValue())
    }
}

private struct PopoverDestinationModifier<Destination: View>: ViewModifier {
    @Environment(\.popoverHostContext) private var host
    @State private var id = UUID()
    let match: PopoverRegistration.Match
    let attachmentAnchor: PopoverAttachmentAnchor
    let arrowEdge: Edge?
    let makeContent: @MainActor (PopoverValue) -> Destination?

    func body(content: Content) -> some View {
        let registration = PopoverRegistration(id: id, match: match)
        let presentation = host?.presentation(for: registration)
        let item = Binding {
            presentation
        } set: { newPresentation in
            guard newPresentation == nil, let presentation, let host else { return }
            host.didDismiss(presentation)
        }

        content
            .transformPreference(PopoverDestinationsKey.self) { $0.append(registration) }
            .popover(item: item, attachmentAnchor: attachmentAnchor, arrowEdge: arrowEdge) { presentation in
                if let host, let destination = makeContent(presentation.value) {
                    destination
                        .onAppear { host.didShow(presentation.id) }
                        .onDisappear { host.didHide(presentation.id) }
                }
            }
    }
}
