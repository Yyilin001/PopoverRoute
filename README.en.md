# PopoverRoute

[简体中文](README.md)

PopoverRoute matches a selected value to a destination and presents it using SwiftUI's native popover. The source view defines the content and anchor. A host coordinates presentation and dismissal within its view tree.

PopoverRoute uses Swift 6 and supports deployment to iOS 17 and macOS 14 or later.

## Installation

In Xcode, choose **File → Add Package Dependencies…** and add the `PopoverRoute` library product. [GitHub repository](https://github.com/Yyilin001/PopoverRoute)

For a Swift package, add the dependency to `Package.swift`.

```swift
.package(url: "https://github.com/Yyilin001/PopoverRoute.git", from: "0.1.0")
```

Add `.product(name: "PopoverRoute", package: "popoverroute")` to your target's dependencies.

## Quick start

```swift
import PopoverRoute
import SwiftUI

struct ProfileScreen: View {
    @State private var selection = PopoverSelection()

    var body: some View {
        Button("Show profile") { selection.select("Taylor") }
            .popoverDestination(for: String.self) { name in
                Text(name).padding()
            }
            .popoverHost(selection: $selection)
    }
}
```

- Use `popoverDestination(value:)` when different values of the same type need different anchors. Exact value matches take priority over type matches.
- Call `selection.select(value)` from a shared model to present from outside SwiftUI. Inside the host's view tree, `@Environment(\.presentPopover)` gives you a callable `PopoverAction`.
- Use `selection.clear()` to close programmatically. Native dismissal clears the bound selection too.
- Both destination overloads accept `attachmentAnchor` and `arrowEdge`. The content inherits the source's local environment and can use SwiftUI's `dismiss` and `presentationCompactAdaptation`.

Register a destination on a view with a single layout boundary. Use a `VStack` or `HStack` to group several sibling views into one anchor. If a selected destination temporarily disappears, the selection stays in the binding. The popover can appear again when the destination returns. Clear the selection to end that request.

## Testing

Run `swift test` for unit tests. For simulator UI tests, open `Examples/PopVerification/PopVerification.xcodeproj` and test the shared `PopVerification` scheme. [Command-line instructions](README.md#运行回归测试)

## License

PopoverRoute is available under the [MIT License](LICENSE).
