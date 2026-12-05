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
            } else if ProcessInfo.processInfo.arguments.contains("--separate-anchors") {
                SeparateAnchorsScreen()
            } else if ProcessInfo.processInfo.arguments.contains("--multiple-destinations") {
                MultipleDestinationsScreen()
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
                    .popoverAnchor(value: "Details")
            } else {
                Button("Restore anchor") { hasAnchor = true }
                    .accessibilityIdentifier("restore-anchor")
                Button("Clear selection") { selection.clear() }
                    .accessibilityIdentifier("clear-selection")
            }
        }
        .padding()
        .popoverDestination(value: "Details") {
            VerificationPopover {
                Text("Details").accessibilityIdentifier("details-content")
                Button("Remove anchor") { hasAnchor = false }
                    .accessibilityIdentifier("remove-anchor")
            }
        }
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
                .popoverAnchor(value: "counter")
        }
        .padding()
        .popoverDestination(value: "counter") {
            VerificationPopover {
                CounterPopover(count: $count)
            }
        }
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

private struct SeparateAnchorsScreen: View {
    @State private var selection = PopoverSelection()
    @State private var hasJordanAnchor = true
    @State private var detail = "Initial detail"

    var body: some View {
        let currentDetail = detail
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
                if hasJordanAnchor {
                    Text("Jordan anchor")
                        .accessibilityIdentifier("jordan-anchor")
                        .popoverAnchor(value: "Jordan", attachmentAnchor: .point(.bottom), arrowEdge: .top)
                        .environment(\.locale, Locale(identifier: "fr_FR"))
                } else {
                    Button("Restore Jordan anchor") { hasJordanAnchor = true }
                        .accessibilityIdentifier("restore-jordan-anchor")
                }
            }
        }
        .padding(32)
        .popoverDestination(for: String.self) { name in
            VerificationPopover {
                Text(name).accessibilityIdentifier("central-profile")
                AnchorLocaleLabel()
                Text(currentDetail).accessibilityIdentifier("central-detail")
                if name == "Jordan" {
                    Button("Remove Jordan anchor") { hasJordanAnchor = false }
                        .accessibilityIdentifier("remove-jordan-anchor")
                } else {
                    Button("Update detail") { detail = "Updated detail" }
                        .accessibilityIdentifier("update-central-detail")
                    Button("Switch to Jordan") { selection.select("Jordan") }
                        .accessibilityIdentifier("switch-to-jordan")
                }
            }
        }
        .popoverHost(selection: $selection)
    }
}

private struct AnchorLocaleLabel: View {
    @Environment(\.locale) private var locale

    var body: some View {
        Text(locale.identifier).accessibilityIdentifier("anchor-locale")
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
            Button("Show 42") { selection.select(42) }
                .accessibilityIdentifier("select-number")

            HStack(spacing: 32) {
                Text("Profile anchor").popoverAnchor(for: String.self)
                Text("Number anchor").popoverAnchor(for: Int.self)
            }
        }
        .padding()
        .popoverDestination(for: String.self) { name in destination("Profile: \(name)") }
        .popoverDestination(value: "Jordan") { destination("Jordan-specific") }
        .popoverDestination(value: "Morgan") { destination("Morgan-specific") }
        .popoverDestination(for: Int.self) { value in destination("Number: \(value)") }
        .popoverDestination(for: String.self) { name in destination("Duplicate profile: \(name)") }
        .popoverDestination(value: "Jordan") { destination("Duplicate Jordan") }
        .popoverHost(selection: $selection)
    }

    private func destination(_ label: String) -> some View {
        VerificationPopover {
            Text(label).accessibilityIdentifier("matched-destination")
        }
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
