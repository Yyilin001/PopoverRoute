import Foundation
import SwiftUI
import Testing
@testable import PopoverRoute

@MainActor
struct PopoverHostContextTests {
    @Test
    func dropsRequestsWithoutAHostOrMatchingDestination() throws {
        let host = PopoverHostContext()
        let selection = TestSelection()
        let destination = registration(for: String.self)

        present("before attachment", in: host)
        host.attach(destinations: [], selection: selection.binding)
        present("before registration", in: host)
        host.updateDestinations([destination])
        #expect(host.presentation == nil)
        #expect(selection.value.isEmpty)

        present("matched", in: host)
        let presentation = try #require(host.presentation)
        present(123, in: host)
        #expect(host.presentation?.id == presentation.id)
        #expect(selection.value == PopoverSelection("matched"))
    }

    @Test
    func valueMatchesTakePriorityThenUseRegistrationOrder() {
        let host = PopoverHostContext()
        let typeMatch = registration(for: Int.self)
        let firstMatch = registration(value: 3)
        let secondMatch = registration(value: 3)
        let otherType = registration(value: 3.0)
        host.attach(destinations: [typeMatch, otherType, firstMatch, secondMatch], selection: TestSelection().binding)

        present(3, in: host)
        #expect(host.presentation?.destination == firstMatch)
        present(4, in: host)
        #expect(host.presentation?.destination == typeMatch)
        present(3.0, in: host)
        #expect(host.presentation?.destination == otherType)
    }

    @Test
    func hostsKeepTheirPresentationsAndRegistrationsIndependent() throws {
        let host = PopoverHostContext()
        let otherHost = PopoverHostContext()
        let ownerDestination = registration(for: String.self)
        let otherDestination = registration(for: String.self)
        host.attach(destinations: [ownerDestination], selection: TestSelection().binding)
        otherHost.attach(destinations: [otherDestination], selection: TestSelection().binding)

        present("shared route", in: host)
        present("shared route", in: otherHost)
        let presentation = try #require(host.presentation)
        let otherPresentation = try #require(otherHost.presentation)
        #expect(presentation.destination == ownerDestination)
        #expect(otherPresentation.destination == otherDestination)

        otherHost.didDismiss(presentation)
        #expect(otherHost.presentation?.id == otherPresentation.id)
        host.detach()
        present("stale request", in: host)
        #expect(host.presentation == nil)
        #expect(otherHost.presentation?.id == otherPresentation.id)
    }

    @Test
    func lateDismissalDoesNotClearAReplacement() throws {
        let host = PopoverHostContext()
        host.attach(destinations: [registration(for: String.self)], selection: TestSelection().binding)

        present("first", in: host)
        let first = try #require(host.presentation)
        host.didDismiss(first)
        #expect(host.presentation == nil)
        present("second", in: host)
        let second = try #require(host.presentation)

        host.didDismiss(first)
        #expect(host.presentation?.id == second.id)
        host.didDismiss(second)
        #expect(host.presentation == nil)
    }

    @Test
    func nativeDismissalOnlyClearsTheSelectionItPresented() throws {
        let host = PopoverHostContext()
        let destination = registration(for: String.self)
        var selected = PopoverSelection("first")
        let selection = PopoverSelectionBinding(Binding(get: { selected }, set: { selected = $0 }))
        host.attach(destinations: [destination], selection: selection)
        let first = try #require(host.presentation)

        selected.select("second")
        host.didDismiss(first)
        #expect(selected == PopoverSelection("second"))

        host.syncSelection()
        let second = try #require(host.presentation)
        host.syncSelection()
        #expect(host.presentation?.id == second.id)
        host.didDismiss(first)
        #expect(selected == PopoverSelection("second"))

        host.didDismiss(second)
        #expect(selected.isEmpty)
        #expect(host.presentation == nil)
    }

    @Test
    func replacementWaitsForVisibleDestinationAndUsesLatestRequest() throws {
        let host = PopoverHostContext()
        let first = registration(value: "first")
        let second = registration(value: "second")
        let latest = registration(value: "latest")
        host.attach(destinations: [first, second, latest], selection: TestSelection().binding)

        present("first", in: host)
        let displayed = try #require(host.presentation(for: first))
        host.didShow(displayed.id)

        present("second", in: host)
        #expect(host.presentation(for: first) == nil)
        #expect(host.presentation(for: second) == nil)
        present("latest", in: host)
        host.didDismiss(displayed)
        #expect(host.presentation(for: latest) == nil)

        host.didHide(displayed.id)
        #expect(host.presentation(for: second) == nil)
        #expect(host.presentation(for: latest)?.destination == latest)
    }

    @Test
    func changingRegistrationsResolvesTheCurrentSelectionAgain() {
        let host = PopoverHostContext()
        let selection = TestSelection()
        let exact = registration(value: "profile")
        let fallback = registration(for: String.self)
        host.attach(destinations: [exact, fallback], selection: selection.binding)
        present("profile", in: host)
        #expect(host.presentation?.destination == exact)

        let changed = PopoverRegistration(id: exact.id, match: .value(PopoverValue("settings")))
        host.updateDestinations([changed, fallback])
        #expect(host.presentation?.destination == fallback)
        host.updateDestinations([])
        #expect(host.presentation == nil)
        #expect(selection.value == PopoverSelection("profile"))
        host.updateDestinations([exact])
        #expect(host.presentation?.destination == exact)
    }

    @Test
    func savedActionUsesTheCurrentBindingWhileTheHostIsAttached() {
        let host = PopoverHostContext()
        var first = PopoverSelection()
        var second = PopoverSelection()
        let firstBinding = PopoverSelectionBinding(Binding(get: { first }, set: { first = $0 }))
        let secondBinding = PopoverSelectionBinding(Binding(get: { second }, set: { second = $0 }))
        host.attach(destinations: [registration(for: String.self)], selection: firstBinding)
        let present = host.presentAction

        host.updateSelectionBinding(secondBinding)
        present("current")
        #expect(first.isEmpty)
        #expect(second == PopoverSelection("current"))

        host.detach()
        present("detached")
        #expect(first.isEmpty)
        #expect(second == PopoverSelection("current"))
    }

    @Test
    func actionDoesNotKeepTheHostAlive() {
        let action: PopoverAction
        weak var host: PopoverHostContext?
        do {
            let instance = PopoverHostContext()
            host = instance
            action = instance.presentAction
        }
        #expect(host == nil)
        action("host released")
    }

    private func registration<Value: Hashable>(for type: Value.Type) -> PopoverRegistration {
        PopoverRegistration(id: UUID(), match: .type(ObjectIdentifier(type)))
    }

    private func registration<Value: Hashable>(value: Value) -> PopoverRegistration {
        PopoverRegistration(id: UUID(), match: .value(PopoverValue(value)))
    }

    private func present<Value: Hashable>(_ value: Value, in host: PopoverHostContext) {
        host.presentAction(value)
        host.syncSelection()
    }
}

@MainActor
private final class TestSelection {
    var value = PopoverSelection()

    var binding: PopoverSelectionBinding {
        PopoverSelectionBinding(Binding(get: { self.value }, set: { self.value = $0 }))
    }
}
