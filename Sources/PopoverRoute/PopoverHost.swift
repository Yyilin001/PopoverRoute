import SwiftUI

extension View {
    /// Presents the selected destination and clears the selection when the popover is dismissed.
    @MainActor
    public func popoverHost(selection: Binding<PopoverSelection>) -> some View {
        modifier(PopoverHost(selection: selection))
    }
}

extension EnvironmentValues {
    /// Requests a popover from the nearest connected host.
    public var presentPopover: PopoverAction {
        get { self[PresentPopoverKey.self] }
        set { self[PresentPopoverKey.self] = newValue }
    }
}

private struct PresentPopoverKey: EnvironmentKey {
    static let defaultValue = PopoverAction { _ in }
}

private struct PopoverHostContextKey: EnvironmentKey {
    static let defaultValue: PopoverHostContext? = nil
}

extension EnvironmentValues {
    var popoverHostContext: PopoverHostContext? {
        get { self[PopoverHostContextKey.self] }
        set { self[PopoverHostContextKey.self] = newValue }
    }
}

@MainActor
final class PopoverSelectionBinding {
    private let selection: Binding<PopoverSelection>

    init(_ selection: Binding<PopoverSelection>) {
        self.selection = selection
    }

    var value: PopoverValue? { selection.wrappedValue.route }

    func select(_ value: PopoverValue) {
        selection.wrappedValue = PopoverSelection(route: value)
    }

    func clear(ifSelected value: PopoverValue) {
        guard self.value == value else { return }
        selection.wrappedValue = PopoverSelection()
    }
}

private struct PopoverHost: ViewModifier {
    @Binding var selection: PopoverSelection
    @State private var host = PopoverHostContext()

    func body(content: Content) -> some View {
        let binding = PopoverSelectionBinding($selection)
        content
            .overlayPreferenceValue(PopoverRegistrationsKey.self) { registrations in
                PopoverHostConnection(host: host, registrations: registrations, selection: binding)
            }
            // Consume this host's registrations before they reach an enclosing host.
            .transformPreference(PopoverRegistrationsKey.self) { $0 = PopoverRegistrations() }
            .environment(\.popoverHostContext, host)
            .environment(\.presentPopover, host.presentAction)
    }
}

private struct PopoverHostConnection: View {
    let host: PopoverHostContext
    let registrations: PopoverRegistrations
    let selection: PopoverSelectionBinding

    var body: some View {
        Color.clear
            .allowsHitTesting(false)
            .onAppear { host.attach(registrations: registrations, selection: selection) }
            .onChange(of: registrations) { host.updateRegistrations(registrations) }
            // A different binding can hold the same selected value.
            .onChange(of: ObjectIdentifier(selection)) { host.updateSelectionBinding(selection) }
            .onChange(of: selection.value) { host.syncSelection() }
            .onDisappear { host.detach() }
    }
}
