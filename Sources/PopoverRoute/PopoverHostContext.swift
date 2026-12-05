import Foundation
import Observation

/// Owns the destinations, selection binding, and presentation lifecycle of one host.
@MainActor
@Observable
final class PopoverHostContext {
    private(set) var presentation: PopoverPresentation?
    private var visiblePresentationID: UUID?
    private var registrations = PopoverRegistrations()
    @ObservationIgnored private var selection: PopoverSelectionBinding?

    @ObservationIgnored private(set) lazy var presentAction = PopoverAction { [weak self] value in
        self?.present(value)
    }

    func attach(registrations: PopoverRegistrations, selection: PopoverSelectionBinding) {
        self.selection = selection
        updateRegistrations(registrations)
    }

    func detach() {
        guard selection != nil else { return }
        selection = nil
        registrations = PopoverRegistrations()
        visiblePresentationID = nil
        presentation = nil
    }

    func updateRegistrations(_ registrations: PopoverRegistrations) {
        guard selection != nil else { return }
        self.registrations = registrations
        syncSelection()
    }

    func updateSelectionBinding(_ selection: PopoverSelectionBinding) {
        guard self.selection != nil else { return }
        self.selection = selection
        syncSelection()
    }

    func syncSelection() {
        guard let selection else { return }
        guard let value = selection.value, let target = target(for: value) else {
            if presentation != nil { presentation = nil }
            return
        }

        guard presentation?.value != value || presentation?.target != target else { return }
        presentation = PopoverPresentation(target: target, value: value)
    }

    func presentation(for anchor: PopoverRegistration) -> PopoverPresentation? {
        guard let presentation, presentation.target.anchor == anchor else { return nil }
        // A different native modifier can present after the previous content disappears.
        guard visiblePresentationID == nil || visiblePresentationID == presentation.id else { return nil }
        return presentation
    }

    func didShow(_ presentationID: UUID) {
        guard selection != nil, visiblePresentationID == nil else { return }
        visiblePresentationID = presentationID
    }

    func didHide(_ presentationID: UUID) {
        guard visiblePresentationID == presentationID else { return }
        visiblePresentationID = nil
    }

    func didDismiss(_ presentation: PopoverPresentation) {
        guard self.presentation?.id == presentation.id else { return }
        self.presentation = nil
        selection?.clear(ifSelected: presentation.value)
    }

    func content(for presentation: PopoverPresentation) -> PopoverContentRegistration? {
        registrations.contents.first { $0.registration.id == presentation.target.contentID }
    }

    private func target(for value: PopoverValue) -> PopoverPresentation.Target? {
        guard
            let content = bestMatch(in: registrations.contents, for: value, match: \.registration.match),
            let anchor = bestMatch(in: registrations.anchors, for: value, match: \.match)
        else {
            return nil
        }
        return PopoverPresentation.Target(anchor: anchor, contentID: content.registration.id)
    }

    private func bestMatch<Registration>(
        in registrations: [Registration],
        for value: PopoverValue,
        match: (Registration) -> PopoverRegistration.Match
    ) -> Registration? {
        registrations.first { match($0) == .value(value) }
            ?? registrations.first { match($0) == .type(value.type) }
    }

    private func present(_ value: PopoverValue) {
        guard let selection, target(for: value) != nil else { return }
        selection.select(value)
    }
}

struct PopoverRegistration: Equatable {
    enum Match: Equatable {
        case type(ObjectIdentifier)
        case value(PopoverValue)
    }

    let id: UUID
    let match: Match
}

struct PopoverPresentation: Identifiable {
    struct Target: Equatable {
        let anchor: PopoverRegistration
        let contentID: UUID
    }

    let id = UUID()
    let target: Target
    let value: PopoverValue
}
