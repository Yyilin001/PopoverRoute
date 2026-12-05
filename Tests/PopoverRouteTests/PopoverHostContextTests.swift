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
        host.attach(registrations: PopoverRegistrations(), selection: selection.binding)
        present("before registration", in: host)
        host.updateRegistrations(PopoverRegistrations(anchors: [destination]))
        present("before content registration", in: host)
        host.updateRegistrations(registrations(for: destination))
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
        host.attach(
            registrations: registrations(for: typeMatch, otherType, firstMatch, secondMatch),
            selection: TestSelection().binding
        )

        present(3, in: host)
        #expect(host.presentation?.target.anchor == firstMatch)
        present(4, in: host)
        #expect(host.presentation?.target.anchor == typeMatch)
        present(3.0, in: host)
        #expect(host.presentation?.target.anchor == otherType)
    }

    @Test
    func hostsKeepTheirPresentationsAndRegistrationsIndependent() throws {
        let host = PopoverHostContext()
        let otherHost = PopoverHostContext()
        let ownerDestination = registration(for: String.self)
        let otherDestination = registration(for: String.self)
        host.attach(registrations: registrations(for: ownerDestination), selection: TestSelection().binding)
        otherHost.attach(registrations: registrations(for: otherDestination), selection: TestSelection().binding)

        present("shared route", in: host)
        present("shared route", in: otherHost)
        let presentation = try #require(host.presentation)
        let otherPresentation = try #require(otherHost.presentation)
        #expect(presentation.target.anchor == ownerDestination)
        #expect(otherPresentation.target.anchor == otherDestination)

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
        host.attach(registrations: registrations(for: registration(for: String.self)), selection: TestSelection().binding)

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
        host.attach(registrations: registrations(for: destination), selection: selection)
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
        host.attach(registrations: registrations(for: first, second, latest), selection: TestSelection().binding)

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
        #expect(host.presentation(for: latest)?.target.anchor == latest)
    }

    @Test
    func changingRegistrationsResolvesTheCurrentSelectionAgain() {
        let host = PopoverHostContext()
        let selection = TestSelection()
        let exact = registration(value: "profile")
        let fallback = registration(for: String.self)
        host.attach(registrations: registrations(for: exact, fallback), selection: selection.binding)
        present("profile", in: host)
        #expect(host.presentation?.target.anchor == exact)

        let changed = PopoverRegistration(id: exact.id, match: .value(PopoverValue("settings")))
        host.updateRegistrations(registrations(for: changed, fallback))
        #expect(host.presentation?.target.anchor == fallback)
        host.updateRegistrations(PopoverRegistrations())
        #expect(host.presentation == nil)
        #expect(selection.value == PopoverSelection("profile"))
        host.updateRegistrations(registrations(for: exact))
        #expect(host.presentation?.target.anchor == exact)
    }

    @Test
    func matchesRegisteredContentAndAnchorsIndependently() throws {
        let host = PopoverHostContext()
        let type = registration(for: String.self)
        let jordan = registration(value: "Jordan")
        let typeContent = PopoverContentRegistration(registration: registration(for: String.self)) { _ in
            AnyView(Text("Profile"))
        }
        let jordanContent = PopoverContentRegistration(registration: registration(value: "Jordan")) { _ in
            AnyView(Text("Jordan profile"))
        }
        host.attach(
            registrations: PopoverRegistrations(anchors: [type, jordan], contents: [typeContent, jordanContent]),
            selection: TestSelection().binding
        )

        present("Jordan", in: host)
        let exact = try #require(host.presentation(for: jordan))
        #expect(host.content(for: exact) === jordanContent)
        #expect(host.presentation(for: type) == nil)

        present("Taylor", in: host)
        let fallback = try #require(host.presentation(for: type))
        #expect(host.content(for: fallback) === typeContent)
    }

    @Test
    func duplicateContentRegistrationsUseTheFirstMatchAtEachSpecificity() throws {
        let host = PopoverHostContext()
        let anchor = registration(for: String.self)
        let firstType = content(for: registration(for: String.self))
        let duplicateType = content(for: registration(for: String.self))
        let firstValue = content(for: registration(value: "Jordan"))
        let duplicateValue = content(for: registration(value: "Jordan"))
        host.attach(
            registrations: PopoverRegistrations(
                anchors: [anchor], contents: [firstType, duplicateType, firstValue, duplicateValue]
            ),
            selection: TestSelection().binding
        )

        present("Jordan", in: host)
        let exact = try #require(host.presentation(for: anchor))
        #expect(host.content(for: exact) === firstValue)

        present("Taylor", in: host)
        let fallback = try #require(host.presentation(for: anchor))
        #expect(host.content(for: fallback) === firstType)
    }

    @Test
    func separateContentWaitsForAnAnchorAndKeepsTheSelectionWhenItDisappears() throws {
        let host = PopoverHostContext()
        let selection = TestSelection()
        let anchor = registration(value: "Details")
        let content = PopoverContentRegistration(registration: registration(for: String.self)) { _ in
            AnyView(Text("Details"))
        }
        var registrations = PopoverRegistrations(contents: [content])
        selection.value.select("Details")
        host.attach(registrations: registrations, selection: selection.binding)
        #expect(host.presentation == nil)

        registrations.anchors = [anchor]
        host.updateRegistrations(registrations)
        let shown = try #require(host.presentation(for: anchor))
        host.didShow(shown.id)

        registrations.anchors.removeAll()
        host.updateRegistrations(registrations)
        #expect(host.presentation == nil)
        #expect(selection.value == PopoverSelection("Details"))
        host.didHide(shown.id)

        registrations.anchors = [anchor]
        host.updateRegistrations(registrations)
        let reopened = try #require(host.presentation(for: anchor))
        #expect(reopened.id != shown.id)
        #expect(host.content(for: reopened) === content)
    }

    @Test
    func savedActionUsesTheCurrentBindingWhileTheHostIsAttached() {
        let host = PopoverHostContext()
        var first = PopoverSelection()
        var second = PopoverSelection()
        let firstBinding = PopoverSelectionBinding(Binding(get: { first }, set: { first = $0 }))
        let secondBinding = PopoverSelectionBinding(Binding(get: { second }, set: { second = $0 }))
        host.attach(registrations: registrations(for: registration(for: String.self)), selection: firstBinding)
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

    private func content(for registration: PopoverRegistration) -> PopoverContentRegistration {
        PopoverContentRegistration(registration: registration) { _ in AnyView(EmptyView()) }
    }

    private func registrations(for anchors: PopoverRegistration...) -> PopoverRegistrations {
        let contents = anchors.map { anchor in
            content(for: PopoverRegistration(id: UUID(), match: anchor.match))
        }
        return PopoverRegistrations(anchors: anchors, contents: contents)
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
