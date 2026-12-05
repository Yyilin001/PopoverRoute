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
                    .popoverDestination(for: String.self) { value in
                        VerificationPopover {
                            Text(value).accessibilityIdentifier("selected-route")
                        }
                    }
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

private struct AnchorRemovalScreen: View {
    @State private var selection = PopoverSelection()
    @State private var hasAnchor = true

    var body: some View {
        VStack(spacing: 16) {
            Text(selection.value(as: String.self) ?? "Empty")
                .accessibilityIdentifier("selection")
            Button("Select details") { selection.select("Details") }
                .accessibilityIdentifier("select-details")

            if hasAnchor {
                Text("Details anchor")
                    .popoverDestination(value: "Details") {
                        VerificationPopover {
                            Text("Details").accessibilityIdentifier("details-content")
                            Button("Remove anchor") { hasAnchor = false }
                                .accessibilityIdentifier("remove-anchor")
                        }
                    }
            } else {
                Button("Restore anchor") { hasAnchor = true }
                    .accessibilityIdentifier("restore-anchor")
                Button("Clear selection") { selection.clear() }
                    .accessibilityIdentifier("clear-selection")
            }
        }
        .padding()
        .popoverHost(selection: $selection)
    }
}

private struct LiveContentScreen: View {
    @State private var count = 0
    @State private var selection = PopoverSelection()

    var body: some View {
        VStack(spacing: 16) {
            Button("Increment before opening") { count += 1 }
                .accessibilityIdentifier("increment-before-opening")
            CounterButton()
                .popoverDestination(value: "counter") {
                    VerificationPopover {
                        CounterPopover(count: $count)
                    }
                }
        }
        .padding()
        .popoverHost(selection: $selection)
    }
}

private struct CounterButton: View {
    @Environment(\.presentPopover) private var present

    var body: some View {
        Button("Open counter") { present("counter") }
            .accessibilityIdentifier("open-counter")
    }
}

private struct CounterPopover: View {
    @Binding var count: Int

    var body: some View {
        Text(String(count)).accessibilityIdentifier("count")
        Button("Increment") { count += 1 }
            .accessibilityIdentifier("increment-in-popover")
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
