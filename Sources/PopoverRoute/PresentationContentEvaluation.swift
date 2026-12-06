import SwiftUI

/// The point at which a sheet or popover builds its content.
public enum PresentationContentEvaluation: Sendable {
    /// Build content as the enclosing view is evaluated, even while the presentation is closed.
    case eager

    /// Let SwiftUI build the content at presentation time.
    case lazy
}

extension View {
    /// Presents a sheet and builds its content eagerly by default.
    @MainActor
    public func sheet<Content: View>(
        presented isPresented: Binding<Bool>,
        contentEvaluation: PresentationContentEvaluation = .eager,
        onDismiss: (() -> Void)? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        sheet(
            isPresented: isPresented,
            onDismiss: onDismiss,
            content: contentBuilder(for: contentEvaluation, content: content)
        )
    }

    /// Presents a popover and builds its content eagerly by default.
    @MainActor
    public func popover<Content: View>(
        presented isPresented: Binding<Bool>,
        contentEvaluation: PresentationContentEvaluation = .eager,
        attachmentAnchor: PopoverAttachmentAnchor = .rect(.bounds),
        arrowEdge: Edge? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        // Keep SwiftUI's native popover return type out of optimized clients' type metadata.
        AnyView(popover(
            isPresented: isPresented,
            attachmentAnchor: attachmentAnchor,
            arrowEdge: arrowEdge,
            content: contentBuilder(for: contentEvaluation, content: content)
        ))
    }
}

@MainActor
private func contentBuilder<Content: View>(
    for evaluation: PresentationContentEvaluation,
    content: @escaping () -> Content
) -> () -> Content {
    switch evaluation {
    case .eager:
        let preparedContent = content()
        return { preparedContent }
    case .lazy:
        return content
    }
}
