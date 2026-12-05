# PopoverRoute

[简体中文](README.md)

PopoverRoute matches a selected value to registered content and a source view, then presents it using SwiftUI's native popover. A host coordinates presentation and dismissal within its view tree.

PopoverRoute uses Swift 6 and supports deployment to iOS 17 and macOS 14 or later.

## Installation

In Xcode, choose **File → Add Package Dependencies…**, add the repository with **Up to Next Major Version** starting at `0.2.0`, and select the `PopoverRoute` library product. [GitHub repository](https://github.com/Yyilin001/PopoverRoute)

For a Swift package, add the dependency to `Package.swift`.

```swift
.package(url: "https://github.com/Yyilin001/PopoverRoute.git", from: "0.2.0")
```

Add `.product(name: "PopoverRoute", package: "popoverroute")` to your target's dependencies. You can also add a local checkout as a package in Xcode.

## Quick start

```swift
import PopoverRoute
import SwiftUI

struct ProfileScreen: View {
    @State private var selection = PopoverSelection()

    var body: some View {
        Button("Show profile") { selection.select("Taylor") }
            .popoverAnchor(for: String.self)
            .popoverDestination(for: String.self) { name in
                Text(name).padding()
            }
            .popoverHost(selection: $selection)
    }
}
```

- Call `selection.select(value)` from a shared model to present from outside SwiftUI. Inside the host's view tree, `@Environment(\.presentPopover)` gives you a callable `PopoverAction`.
- Use `selection.clear()` to close programmatically. Native dismissal clears the bound selection too.

## Mark an anchor

Place `popoverDestination(for:)` on a container within the host to register content by type. Mark each source with `popoverAnchor(value:)` or `popoverAnchor(for:)`.

```swift
VStack {
    Button("Show Jordan") { selection.select("Jordan") }
    ForEach(["Taylor", "Jordan"], id: \.self) { name in
        Text(name).popoverAnchor(value: name)
    }
}
.popoverDestination(for: String.self) { name in
    Text(name).padding()
}
.popoverHost(selection: $selection)
```

Here, `selection` is a `@State` property of type `PopoverSelection`. Use `popoverDestination(value:)` to register content for a specific value. The host resolves content and source independently, and each lookup prefers an exact value match over a type match. A selected value stays in the binding while its matching anchor is unavailable.

### Configure the attachment and arrow

`popoverAnchor` accepts `attachmentAnchor` to choose a point or rectangle relative to the source view and `arrowEdge` to set the arrow edge. The content inherits the source's local environment and can use SwiftUI's `dismiss` and `presentationCompactAdaptation`.

Put `popoverAnchor` on a view with a single layout boundary. Use a `VStack` or `HStack` to group several sibling views into one anchor. If a matching anchor or content registration temporarily disappears, the selection stays in the binding and the popover can appear again when it returns. Clear the selection to end that request.

## API reference

| API | Purpose |
| --- | --- |
| `.popoverHost(selection:)` | Binds to the caller's `PopoverSelection`. |
| `.popoverDestination(for:destination:)` | Registers content for a `Hashable` type. |
| `.popoverDestination(value:destination:)` | Registers content for a specific value. |
| `.popoverAnchor(for:)` / `.popoverAnchor(value:)` | Marks the source view, with optional `attachmentAnchor` and `arrowEdge` settings. |
| `PopoverSelection` | Updates and reads the selected value with `select(_:)`, `value(as:)`, and `clear()`. |
| `@Environment(\.presentPopover)` | Provides the current host's `PopoverAction` for presenting from a view. |

## Migrating from 0.1.0

Add `popoverAnchor(for:)` or `popoverAnchor(value:)` to the original source view and move any attachment and arrow options to it. Keep the content closure in `popoverDestination`, either on the same view or on a container within the host.

## Testing

Run `swift test` for unit tests. For simulator UI tests, open `Examples/PopVerification/PopVerification.xcodeproj` and test the shared `PopVerification` scheme. [Command-line instructions](README.md#运行回归测试)

## License

PopoverRoute is available under the [MIT License](LICENSE).
