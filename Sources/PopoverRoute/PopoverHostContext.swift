import Foundation
import Observation

/// Owns the destinations, selection binding, and presentation lifecycle of one host.
@MainActor
@Observable
final class PopoverHostContext {
    private(set) var presentation: PopoverPresentation?
    private var visiblePresentationID: UUID?
    @ObservationIgnored private var destinations: [PopoverRegistration] = []
    @ObservationIgnored private var selection: PopoverSelectionBinding?

    @ObservationIgnored private(set) lazy var presentAction = PopoverAction { [weak self] value in
        self?.present(value)
    }

    func attach(destinations: [PopoverRegistration], selection: PopoverSelectionBinding) {
        self.selection = selection
        updateDestinations(destinations)
    }

    func detach() {
        guard selection != nil else { return }
        selection = nil
        destinations.removeAll()
        visiblePresentationID = nil
        presentation = nil
    }

    func updateDestinations(_ destinations: [PopoverRegistration]) {
        guard selection != nil else { return }
        self.destinations = destinations
        syncSelection()
    }

    func updateSelectionBinding(_ selection: PopoverSelectionBinding) {
        guard self.selection != nil else { return }
        self.selection = selection
        syncSelection()
    }

    func syncSelection() {
        guard let selection else { return }
        guard let value = selection.value, let destination = destination(for: value) else {
            if presentation != nil { presentation = nil }
            return
        }

        guard presentation?.value != value || presentation?.destination != destination else { return }
        presentation = PopoverPresentation(destination: destination, value: value)
    }

    func presentation(for destination: PopoverRegistration) -> PopoverPresentation? {
        guard let presentation, presentation.destination == destination else { return nil }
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

    private func destination(for value: PopoverValue) -> PopoverRegistration? {
        destinations.first { $0.match == .value(value) }
            ?? destinations.first { $0.match == .type(value.type) }
    }

    private func present(_ value: PopoverValue) {
        guard let selection, destination(for: value) != nil else { return }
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
    let id = UUID()
    let destination: PopoverRegistration
    let value: PopoverValue
}
