# PopoverRoute

[简体中文](README.md)

PopoverRoute matches a selected value to registered content and a source view, then presents it using SwiftUI's native popover. A host coordinates presentation and dismissal within its view tree.

PopoverRoute uses Swift 6 and supports deployment to iOS 17 and macOS 14 or later.

## Installation

In Xcode, choose **File → Add Package Dependencies…**, add the repository with **Up to Next Major Version** starting at `0.1.0`, and select the `PopoverRoute` library product. [GitHub repository](https://github.com/Yyilin001/PopoverRoute)

For a Swift package, add the dependency to `Package.swift`.

```swift
.package(url: "https://github.com/Yyilin001/PopoverRoute.git", from: "0.1.0")
```

Add `.product(name: "PopoverRoute", package: "popoverroute")` to your target's dependencies. You can also add a local checkout as a package in Xcode. [0.1.0 release notes](https://github.com/Yyilin001/PopoverRoute/releases/tag/0.1.0)

## Choose when content is built

| Mode | API | When to use it |
| --- | --- | --- |
| Eager by default | `.popover(presented:)` or `.sheet(presented:)` | Lightweight inline content that reads state from its enclosing view. The modifier builds the view value whenever the enclosing view is evaluated, even while the presentation is closed. |
| Opt-in lazy evaluation | Pass `contentEvaluation: .lazy` to either overload | Let SwiftUI build the content at presentation time. For centralized registration or multiple routes, `.popoverDestination(Destination.self)` with `.popoverHost(selection:)` constructs the selected view at presentation time. |

These overloads use `Binding<Bool>` for presentation. SwiftUI mounts and presents the view in either mode. `popover(presented:)` accepts `attachmentAnchor` and `arrowEdge`, and `sheet(presented:)` accepts `onDismiss`. The `isPresented:` label selects SwiftUI's native modifier. [Eager usage example](README.md#提前求值的内联内容)

## Quick start with a route

```swift
import PopoverRoute
import SwiftUI

struct ProfileScreen: View {
    @State private var selection = PopoverSelection()

    var body: some View {
        Button("Show profile") { selection.select("Taylor") }
            .popoverAnchor(for: String.self)
            .popoverDestination(ProfilePopover.self)
            .popoverHost(selection: $selection)
    }
}

struct ProfilePopover: PopoverDestinationView {
    let route: String

    init(route: String) { self.route = route }

    var body: some View { Text(route).padding() }
}
```

- Call `selection.select(value)` from a shared model to present from outside SwiftUI. Inside the host's view tree, `@Environment(\.presentPopover)` gives you a callable `PopoverAction`.
- Use `selection.clear()` to close programmatically. Native dismissal clears the bound selection too.

## Mark an anchor

Place `popoverDestination(ProfilePopover.self)` on a container within the host to register the view for its route type. Mark each source with `popoverAnchor(value:)` or `popoverAnchor(for:)`.

```swift
VStack {
    Button("Show Jordan") { selection.select("Jordan") }
    ForEach(["Taylor", "Jordan"], id: \.self) { name in
        Text(name).popoverAnchor(value: name)
    }
}
.popoverDestination(ProfilePopover.self)
.popoverHost(selection: $selection)
```

Here, `selection` is a `@State` property of type `PopoverSelection`. A `PopoverDestinationView` receives the selected value through `init(route:)`. Its `body` can choose content based on the route. The host resolves content by type and looks for an exact anchor before falling back to a type anchor. A selected value stays in the binding while its matching anchor is unavailable.

If the result is available before opening, pass it to `selection.select(result)` and render the route received by the destination view. For live updates, inject a shared `@Observable` model into the anchor's environment and read it in the destination view's `body`. [Asynchronous result example](README.md#在弹窗内读取异步结果)

### Pass an observable model with `PopoverItem`

Wrap an `@Observable` model in `PopoverItem` and read `route.model` in the destination view's `body`. The model instance gives the route a stable identity. The popover reads the latest result when it opens and updates in place if the model changes while it is open.

```swift
@MainActor
@Observable
final class ResultModel {
    var result: Int?
}

struct ItemResultScreen: View {
    let fetchResult: @MainActor () async -> Int
    @State private var selection = PopoverSelection()
    @State private var model = ResultModel()

    var body: some View {
        Button("Show result") { selection.select(PopoverItem(model)) }
            .popoverAnchor(for: PopoverItem<ResultModel>.self)
            .popoverDestination(ItemResultPopover.self)
            .popoverHost(selection: $selection)
            .task { model.result = await fetchResult() }
    }
}

struct ItemResultPopover: PopoverDestinationView {
    let route: PopoverItem<ResultModel>

    var body: some View {
        if let result = route.model.result {
            Text("Result \(result)")
        } else {
            ProgressView()
        }
    }
}
```

### Configure the attachment and arrow

`popoverAnchor` accepts `attachmentAnchor` to choose a point or rectangle relative to the source view and `arrowEdge` to set the arrow edge. The content inherits the source's local environment and can use SwiftUI's `dismiss` and `presentationCompactAdaptation`.

Put `popoverAnchor` on a view with a single layout boundary. Use a `VStack` or `HStack` to group several sibling views into one anchor. If a matching anchor or content registration temporarily disappears, the selection stays in the binding and the popover can appear again when it returns. Clear the selection to end that request.

## API reference

| API | Purpose |
| --- | --- |
| `.popover(presented:contentEvaluation:attachmentAnchor:arrowEdge:content:)` | Presents a popover with a Boolean binding. Builds content eagerly by default, with opt-in `.lazy` evaluation. |
| `.sheet(presented:contentEvaluation:onDismiss:content:)` | Presents a sheet with a Boolean binding. Builds content eagerly by default, with opt-in `.lazy` evaluation. |
| `.popoverHost(selection:)` | Binds to the caller's `PopoverSelection`. |
| `.popoverDestination(Destination.self)` | Registers a popover view type and infers its route type from `Destination.Route`. |
| `PopoverDestinationView` | Receives the selected route through `init(route:)`. |
| `PopoverItem` | Wraps an observable model as a route identified by its model instance. |
| `.popoverAnchor(for:)` / `.popoverAnchor(value:)` | Marks the source view, with optional `attachmentAnchor` and `arrowEdge` settings. |
| `PopoverSelection` | Updates and reads the selected value with `select(_:)`, `value(as:)`, and `clear()`. |
| `@Environment(\.presentPopover)` | Provides the current host's `PopoverAction` for presenting from a view. |

## Testing

Run `swift test` for unit tests. For simulator UI tests, open `Examples/PopVerification/PopVerification.xcodeproj` and test the shared `PopVerification` scheme. [Command-line instructions](README.md#运行回归测试)

## License

PopoverRoute is available under the [MIT License](LICENSE).
