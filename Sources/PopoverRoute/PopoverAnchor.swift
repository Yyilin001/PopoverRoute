import SwiftUI

extension View {
    /// Marks this view as the source for popovers matching the given type.
    @MainActor
    public func popoverAnchor<Value: Hashable>(
        for type: Value.Type,
        attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds),
        arrowEdge: Edge? = nil
    ) -> some View {
        popoverAnchor(match: .type(ObjectIdentifier(type)), attachmentAnchor: attachmentAnchor, arrowEdge: arrowEdge)
    }

    /// Marks this view as the source for popovers matching the given value.
    @MainActor
    public func popoverAnchor<Value: Hashable>(
        value: Value,
        attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds),
        arrowEdge: Edge? = nil
    ) -> some View {
        popoverAnchor(match: .value(PopoverValue(value)), attachmentAnchor: attachmentAnchor, arrowEdge: arrowEdge)
    }

    @MainActor
    private func popoverAnchor(
        match: PopoverRegistration.Match,
        attachmentAnchor: PopoverAttachmentAnchor,
        arrowEdge: Edge?
    ) -> some View {
        modifier(PopoverAnchorModifier(
            match: match,
            attachmentAnchor: attachmentAnchor,
            arrowEdge: arrowEdge
        ))
    }
}

private struct RegisteredPopoverContent: View {
    let host: PopoverHostContext
    let presentation: PopoverPresentation

    var body: some View {
        host.content(for: presentation)?.makeContent(presentation.value)
    }
}

private struct PopoverAnchorModifier: ViewModifier {
    @Environment(\.popoverHostContext) private var host
    @State private var id = UUID()
    let match: PopoverRegistration.Match
    let attachmentAnchor: PopoverAttachmentAnchor
    let arrowEdge: Edge?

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
            .transformPreference(PopoverRegistrationsKey.self) { $0.anchors.append(registration) }
            .popover(item: item, attachmentAnchor: attachmentAnchor, arrowEdge: arrowEdge) { presentation in
                if let host {
                    RegisteredPopoverContent(host: host, presentation: presentation)
                        .onAppear { host.didShow(presentation.id) }
                        .onDisappear { host.didHide(presentation.id) }
                }
            }
    }
}
