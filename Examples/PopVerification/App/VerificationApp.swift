import PopoverRoute
import SwiftUI

@main
struct VerificationApp: App {
    var body: some Scene {
        WindowGroup {
            if ProcessInfo.processInfo.arguments.contains("--anchor-removal") {
                AnchorRemovalScreen()
            } else if ProcessInfo.processInfo.arguments.contains("--live-content") {
                LiveContentScreen()
            } else if ProcessInfo.processInfo.arguments.contains("--item-content") {
                ItemContentScreen()
            } else if ProcessInfo.processInfo.arguments.contains("--separate-anchors") {
                SeparateAnchorsScreen()
            } else if ProcessInfo.processInfo.arguments.contains("--multiple-destinations") {
                MultipleDestinationsScreen()
            } else if ProcessInfo.processInfo.arguments.contains("--eager-sheet") {
                EagerPresentationScreen(style: .sheet)
            } else if ProcessInfo.processInfo.arguments.contains("--eager-popover") {
                EagerPresentationScreen(style: .popover)
            } else {
                BindingSwitchScreen()
            }
        }
    }
}

private struct BindingSwitchScreen: View {
    @State private var first = PopoverSelection()
    @State private var second = PopoverSelection()
    @State private var usesSecond = false
    @State private var isMounted = true
    @State private var savedAction: PopoverAction?

    var body: some View {
        VStack(spacing: 16) {
            Text(first.value(as: String.self) ?? "Empty")
                .accessibilityIdentifier("first-selection")
            Text(second.value(as: String.self) ?? "Empty")
                .accessibilityIdentifier("second-selection")

            Button("Use second selection") { usesSecond = true }
                .accessibilityIdentifier("change-binding")
            Button("Invoke saved action") { savedAction?("Saved route") }
                .accessibilityIdentifier("invoke-saved-action")
            Button(isMounted ? "Remove Host" : "Restore Host") { isMounted.toggle() }
                .accessibilityIdentifier("toggle-host")

            if isMounted {
                SaveActionButton { savedAction = $0 }
                    .popoverAnchor(for: String.self)
                    .popoverDestination(SavedRoutePopover.self)
                    .popoverHost(selection: usesSecond ? $second : $first)
            }
        }
        .padding()
    }
}

private struct SaveActionButton: View {
    @Environment(\.presentPopover) private var present
    let save: (PopoverAction) -> Void

    var body: some View {
        VStack {
            Button("Save present action") { save(present) }
                .accessibilityIdentifier("save-action")
            Text("Popover anchor")
        }
    }
}

private struct SavedRoutePopover: PopoverDestinationView {
    let route: String

    var body: some View {
        VerificationPopover {
            Text(route).accessibilityIdentifier("selected-route")
        }
    }
}

@Observable
private final class AnchorVisibility {
    var isVisible = true
}

private struct AnchorRemovalScreen: View {
    @State private var selection = PopoverSelection()
    @State private var visibility = AnchorVisibility()

    var body: some View {
        VStack(spacing: 16) {
            Text(selection.value(as: String.self) ?? "Empty")
                .accessibilityIdentifier("selection")
            Button("Select details") { selection.select("Details") }
                .accessibilityIdentifier("select-details")

            if visibility.isVisible {
                Text("Details anchor")
                    .popoverAnchor(value: "Details")
            } else {
                Button("Restore anchor") { visibility.isVisible = true }
                    .accessibilityIdentifier("restore-anchor")
                Button("Clear selection") { selection.clear() }
                    .accessibilityIdentifier("clear-selection")
            }
        }
        .padding()
        .popoverDestination(DetailsPopover.self)
        .popoverHost(selection: $selection)
        .environment(visibility)
    }
}

private struct DetailsPopover: PopoverDestinationView {
    @Environment(AnchorVisibility.self) private var visibility
    let route: String

    var body: some View {
        VerificationPopover {
            Text(route).accessibilityIdentifier("details-content")
            Button("Remove anchor") { visibility.isVisible = false }
                .accessibilityIdentifier("remove-anchor")
        }
    }
}

@MainActor
@Observable
private final class NumberRequest {
    private let response = AsyncStream<Int>.makeStream()
    private(set) var result: Int?

    func load() async {
        for await number in response.stream {
            result = number
        }
    }

    func complete() {
        response.continuation.yield(42)
        response.continuation.finish()
    }
}

private struct LiveContentScreen: View {
    @State private var selection = PopoverSelection()
    @State private var request = NumberRequest()

    var body: some View {
        Button("Open result") { selection.select("number") }
            .accessibilityIdentifier("open-result")
            .popoverAnchor(value: "number")
            .popoverDestination(LiveResultPopover.self)
            .popoverHost(selection: $selection)
            .environment(request)
            .task { await request.load() }
    }
}

private struct LiveResultPopover: PopoverDestinationView {
    @Environment(NumberRequest.self) private var request

    init(route: String) {}

    var body: some View {
        VerificationPopover {
            NumberRequestResult(result: request.result)
            FinishNumberRequestButton(request: request)
        }
    }
}

private struct ItemContentScreen: View {
    @State private var selection = PopoverSelection()
    @State private var request = NumberRequest()

    var body: some View {
        VStack(spacing: 16) {
            Button("Finish request before opening") { request.complete() }
                .accessibilityIdentifier("finish-before-opening")
            RequestReadiness(request: request)
            Button("Open result") { selection.select(PopoverItem(request)) }
                .accessibilityIdentifier("open-result")
                .popoverAnchor(for: PopoverItem<NumberRequest>.self)
        }
        .padding()
        .popoverDestination(ItemResultPopover.self)
        .popoverHost(selection: $selection)
        .task { await request.load() }
    }
}

private struct ItemResultPopover: PopoverDestinationView {
    let route: PopoverItem<NumberRequest>

    var body: some View {
        VerificationPopover {
            NumberRequestResult(result: route.model.result)
            FinishNumberRequestButton(request: route.model)
        }
    }
}

private struct RequestReadiness: View {
    let request: NumberRequest

    var body: some View {
        Text(request.result == nil ? "Waiting" : "Ready")
            .accessibilityIdentifier("request-status")
    }
}

private struct NumberRequestResult: View {
    let result: Int?

    var body: some View {
        if let result {
            Text("Number: \(result)").accessibilityIdentifier("live-result")
        } else {
            ProgressView()
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Loading result")
                .accessibilityIdentifier("live-loading")
        }
    }
}

private struct EagerPresentationScreen: View {
    enum Style {
        case sheet
        case popover
    }

    let style: Style
    @State private var isPresented = false
    @State private var result: Int?

    var body: some View {
        VStack(spacing: 16) {
            EagerRequestButton(title: "Finish before opening") { result = 42 }
                .accessibilityIdentifier("eager-finish-before-opening")
            Button("Reset result") { result = nil }
                .accessibilityIdentifier("eager-reset")

            switch style {
            case .sheet:
                openButton.sheet(presented: $isPresented) { resultContent }
            case .popover:
                openButton.popover(presented: $isPresented) {
                    resultContent.presentationCompactAdaptation(.popover)
                }
            }
        }
        .padding()
    }

    private var openButton: some View {
        Button("Open") { isPresented = true }
            .accessibilityIdentifier("eager-open")
    }

    private var resultContent: some View {
        EagerResultContent(result: result, finish: { result = 42 })
    }
}

private struct EagerResultContent: View {
    @Environment(\.dismiss) private var dismiss
    let result: Int?
    let finish: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            NumberRequestResult(result: result)
            EagerRequestButton(title: "Finish request", finish: finish)
                .accessibilityIdentifier("eager-finish-in-presentation")
            Button("Close") { dismiss() }
                .accessibilityIdentifier("eager-close")
        }
        .padding()
    }
}

private struct EagerRequestButton: View {
    let title: String
    let finish: () -> Void
    @State private var didFinish = false

    var body: some View {
        Button(title) {
            Task {
                finish()
                didFinish = true
            }
        }
        .disabled(didFinish)
    }
}

private struct FinishNumberRequestButton: View {
    @State private var didRequestCompletion = false
    let request: NumberRequest

    var body: some View {
        Button("Finish request") {
            didRequestCompletion = true
            request.complete()
        }
        .accessibilityIdentifier("finish-request")
        .disabled(didRequestCompletion)
    }
}

@Observable
private final class ProfileState {
    var hasJordanAnchor = true
    var detail = "Initial detail"
}

private struct SeparateAnchorsScreen: View {
    @State private var selection = PopoverSelection()
    @State private var profile = ProfileState()

    var body: some View {
        VStack(spacing: 24) {
            Text(selection.value(as: String.self) ?? "Empty")
                .accessibilityIdentifier("profile-selection")
            Button("Show Taylor") { selection.select("Taylor") }
                .accessibilityIdentifier("show-taylor")

            HStack {
                Text("Taylor anchor")
                    .accessibilityIdentifier("taylor-anchor")
                    .popoverAnchor(value: "Taylor", attachmentAnchor: .point(.bottom), arrowEdge: .top)
                    .environment(\.locale, Locale(identifier: "de_DE"))
                Spacer()
                if profile.hasJordanAnchor {
                    Text("Jordan anchor")
                        .accessibilityIdentifier("jordan-anchor")
                        .popoverAnchor(value: "Jordan", attachmentAnchor: .point(.bottom), arrowEdge: .top)
                        .environment(\.locale, Locale(identifier: "fr_FR"))
                } else {
                    Button("Restore Jordan anchor") { profile.hasJordanAnchor = true }
                        .accessibilityIdentifier("restore-jordan-anchor")
                }
            }
        }
        .padding(32)
        .popoverDestination(CentralProfilePopover.self)
        .popoverHost(selection: $selection)
        .environment(profile)
    }
}

private struct CentralProfilePopover: PopoverDestinationView {
    @Environment(\.locale) private var locale
    @Environment(\.presentPopover) private var present
    @Environment(ProfileState.self) private var profile
    let route: String

    var body: some View {
        VerificationPopover {
            Text(route).accessibilityIdentifier("central-profile")
            Text(locale.identifier).accessibilityIdentifier("anchor-locale")
            Text(profile.detail).accessibilityIdentifier("central-detail")
            if route == "Jordan" {
                Button("Remove Jordan anchor") { profile.hasJordanAnchor = false }
                    .accessibilityIdentifier("remove-jordan-anchor")
            } else {
                Button("Update detail") { profile.detail = "Updated detail" }
                    .accessibilityIdentifier("update-central-detail")
                Button("Switch to Jordan") { present("Jordan") }
                    .accessibilityIdentifier("switch-to-jordan")
            }
        }
    }
}

private struct MultipleDestinationsScreen: View {
    @State private var selection = PopoverSelection()

    var body: some View {
        VStack(spacing: 16) {
            Button("Show Jordan") { selection.select("Jordan") }
                .accessibilityIdentifier("select-jordan")
            Button("Show Morgan") { selection.select("Morgan") }
                .accessibilityIdentifier("select-morgan")
            Button("Show Taylor") { selection.select("Taylor") }
                .accessibilityIdentifier("select-taylor")
            NumberSelectionButtons { selection.select($0) }

            HStack(spacing: 32) {
                Text("Profile anchor").popoverAnchor(for: String.self)
                Text("Number anchor").popoverAnchor(for: Int.self)
            }
        }
        .padding()
        .popoverDestination(NamedProfilePopover.self)
        .popoverDestination(NumberPopover.self)
        .popoverDestination(DuplicateProfilePopover.self)
        .popoverHost(selection: $selection)
    }
}

private struct NamedProfilePopover: PopoverDestinationView {
    let route: String

    var body: some View {
        let label = switch route {
        case "Jordan", "Morgan": "\(route)-specific"
        default: "Profile: \(route)"
        }
        VerificationPopover {
            Text(label).accessibilityIdentifier("matched-destination")
        }
    }
}

private struct NumberPopover: PopoverDestinationView {
    let route: Int

    var body: some View {
        VerificationPopover {
            Text("Number: \(route)").accessibilityIdentifier("matched-destination")
        }
    }
}

private struct DuplicateProfilePopover: PopoverDestinationView {
    let route: String

    var body: some View {
        VerificationPopover {
            Text("Duplicate profile: \(route)").accessibilityIdentifier("matched-destination")
        }
    }
}

private struct NumberSelectionButtons: View {
    @State private var request = NumberRequest()
    let select: (Int) -> Void

    var body: some View {
        Button("Load number") { request.complete() }
            .accessibilityIdentifier("load-number")

        Button("Show number") {
            if let result = request.result { select(result) }
        }
        .accessibilityIdentifier("select-number")
        .disabled(request.result == nil)
        .task { await request.load() }
    }
}

private struct VerificationPopover<Content: View>: View {
    @Environment(\.dismiss) private var dismiss
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 14) {
            content
            Button("Close") { dismiss() }
                .accessibilityIdentifier("native-close")
        }
        .padding()
        .presentationCompactAdaptation(.popover)
    }
}
