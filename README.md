# PopoverRoute

[English](README.en.md)

PopoverRoute 为 SwiftUI 原生 Popover 提供值驱动的目标注册和呈现管理。使用 Swift 6 工具链，支持 iOS 17 和 macOS 14 及以上版本。

## 安装

在 Xcode 中选择 **File → Add Package Dependencies…**，添加仓库，选择 **Up to Next Major Version**，最低版本填 `0.1.0`，然后选择 `PopoverRoute` 库产品。[GitHub 仓库](https://github.com/Yyilin001/PopoverRoute)

通过 Swift Package Manager 接入时，将以下声明加入 `Package.swift` 的 `dependencies`。

```swift
.package(url: "https://github.com/Yyilin001/PopoverRoute.git", from: "0.1.0")
```

在使用它的 target 中加入 `.product(name: "PopoverRoute", package: "popoverroute")`，然后 `import PopoverRoute`。也可以在 Xcode 中将本地检出目录添加为包。[0.1.0 发布说明](https://github.com/Yyilin001/PopoverRoute/releases/tag/0.1.0)

## 为什么创建这个库？

SwiftUI 原生 `.popover` 在来源视图上声明呈现绑定、锚点和内容。当一个界面有多个弹窗来源，或 ViewModel、Coordinator 也需要发起呈现时，应用还要组织这些绑定，并自行协调互斥、切换和关闭。

PopoverRoute 参考了 `NavigationStack` 和 `navigationDestination` 的值驱动设计。用 `popoverDestination` 注册内容，用 `popoverAnchor` 标记来源视图。调用方传入一个 `Hashable` 值，Host 在自己的视图作用域内匹配内容和锚点，并协调弹窗切换。

### 设计原则

- **集中管理呈现状态，由来源视图执行呈现。** 每个 Host 同时协调一个弹窗。来源视图通过原生 `.popover` 呈现内容，沿用 SwiftUI 的定位、动画、手势和局部环境。
- **由调用方持有呈现状态。** `.popoverHost(selection:)` 使用调用方持有的 `PopoverSelection`。View 可以调用 `presentPopover(value)`，ViewModel 和 Coordinator 可以通过共享模型更新选择。原生关闭会清空绑定。
- **沿用平台的适配规则。** 紧凑环境采用 SwiftUI 的默认适配行为，应用可在弹窗内容上用 `presentationCompactAdaptation` 指定呈现形式。锚点和箭头也使用 SwiftUI 的配置类型。

## 选择内容求值时机

| 方式 | API | 适用场景 |
| --- | --- | --- |
| 默认提前求值 | `.popover(presented:)` 或 `.sheet(presented:)` | 局部、轻量的内联内容需要直接读取父视图的 `@State`。父视图每次求值时都会执行内容闭包，即使弹窗关闭。 |
| 显式惰性求值 | 给上述重载传 `contentEvaluation: .lazy` | 希望由 SwiftUI 在呈现时构建内容。集中注册和多路由也可以使用 `.popoverDestination(Destination.self)` 配合 `.popoverHost(selection:)`，由库在呈现时创建目标视图。 |

### 提前求值的内联内容

`.popover(presented:)` 和 `.sheet(presented:)` 都用 `Binding<Bool>` 控制开关。默认情况下，闭包在父视图求值时同步读取 `result`，SwiftUI 因此能在结果变化时重新构建内容。提前构建的是 `View` 值，视图挂载、动画和关闭仍由 SwiftUI 管理。换成 `.sheet(presented:)` 可以将同样的内容呈现为 Sheet。

```swift
import PopoverRoute
import SwiftUI

struct EagerResultExample: View {
    let fetchResult: @MainActor () async -> Int
    @State private var isPresented = false
    @State private var result: Int?

    var body: some View {
        Button("查看结果") { isPresented = true }
            .popover(presented: $isPresented) {
                if let result {
                    Text("结果 \(result)")
                } else {
                    ProgressView()
                }
            }
            .task { result = await fetchResult() }
    }
}
```

`.popover(presented:)` 支持 `attachmentAnchor` 和 `arrowEdge`，`.sheet(presented:)` 支持 `onDismiss`。`isPresented:` 对应 SwiftUI 的原生修饰器。

## 在 View 中按路由呈现

```swift
import PopoverRoute
import SwiftUI

struct ProfileExample: View {
    @State private var selection = PopoverSelection()

    var body: some View {
        ProfileButton().popoverHost(selection: $selection)
    }
}

struct ProfileButton: View {
    @Environment(\.presentPopover) private var presentPopover

    var body: some View {
        Button("显示资料") { presentPopover("Taylor") }
            .popoverAnchor(for: String.self)
            .popoverDestination(ProfilePopover.self)
    }
}

struct ProfilePopover: PopoverDestinationView {
    @Environment(\.dismiss) private var dismiss
    let route: String

    init(route: String) { self.route = route }

    var body: some View {
        VStack {
            Text(route)
            Button("关闭") { dismiss() }
        }
        .padding()
    }
}
```

## 标记锚点

### 集中注册内容

用 `.popoverDestination(ProfilePopover.self)` 在 Host 内集中注册视图类型，用 `.popoverAnchor(value:)` 标记每个要附着的视图。下面的按钮更新选择，弹窗附着在 Jordan 的名字上。

```swift
struct ProfileAnchors: View {
    @State private var selection = PopoverSelection()

    var body: some View {
        VStack {
            Button("显示 Jordan 的资料") { selection.select("Jordan") }

            ForEach(["Taylor", "Jordan"], id: \.self) { name in
                Text(name)
                    .popoverAnchor(value: name)
            }
        }
        .popoverDestination(ProfilePopover.self)
        .popoverHost(selection: $selection)
    }
}
```

弹窗视图遵循 `PopoverDestinationView`。库根据视图的 `Route` 匹配目标，呈现时通过 `init(route:)` 传入选中的值。需要为同一类型的不同值显示不同内容时，可以在弹窗的 `body` 中根据路由选择视图。用 `.popoverAnchor(value:)` 标记单个值的位置，用 `.popoverAnchor(for:)` 让一个视图承载整个类型。内容和锚点必须处于同一个 Host 作用域。缺少匹配锚点时，Host 保留外部选择，等锚点注册后再呈现。

### 配置附着位置和箭头

`.popoverAnchor` 接收 SwiftUI 的 `attachmentAnchor` 和 `arrowEdge`。默认锚点是 `.rect(.bounds)`，箭头使用系统默认行为。可以传入 `.point(_:)` 或自定义矩形。箭头方向遵循原生 SwiftUI 的系统版本行为，iOS 18.1 起支持显式指定方向。

```swift
Image(systemName: "person.crop.circle")
    .popoverAnchor(value: "Taylor", attachmentAnchor: .point(.bottom), arrowEdge: .top)
    .popoverDestination(ProfilePopover.self)
    .environment(\.locale, Locale(identifier: "zh_Hans"))
```

弹窗内容继承锚点位置的环境。可像使用原生 `.popover` 一样，把局部环境修饰符写在锚点修饰器之后，或由包含锚点的父视图提供。

把标记锚点的修饰器挂在一个有明确布局边界的视图上。自定义 View 如果在 `body` 中直接返回多个并列视图，用 `VStack`、`HStack` 等容器把它们组成同一个锚点。

## 在弹窗内读取异步结果

### 用 `PopoverItem` 传入可观察模型

把 `@Observable` 模型包装成 `PopoverItem`，打开时选中它。弹窗通过 `init(route:)` 接收路由，在 `body` 中从 `route.model` 读取数据。同一个模型实例具有稳定的路由身份。请求无论在打开前还是打开后完成，弹窗都能显示最新结果。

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
        Button("查看结果") { selection.select(PopoverItem(model)) }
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
            Text("结果 \(result)")
        } else {
            ProgressView()
        }
    }
}
```

### 注册弹窗视图类型

打开前已经取得结果时，可以调用 `selection.select(result)`，让弹窗在 `init(route:)` 中接收结果。需要在打开期间更新的数据，可以放在共享的可观察模型里。下面的弹窗通过锚点的 `Environment` 读取 `ResultModel`。

```swift
struct LiveResultScreen: View {
    let fetchResult: @MainActor () async -> Int
    @State private var selection = PopoverSelection()
    @State private var model = ResultModel()

    var body: some View {
        Button("查看结果") { selection.select("result") }
            .popoverAnchor(value: "result")
            .popoverDestination(LiveResultPopover.self)
            .popoverHost(selection: $selection)
            .environment(model)
            .task { model.result = await fetchResult() }
    }
}

struct LiveResultPopover: PopoverDestinationView {
    @Environment(ResultModel.self) private var model

    init(route: String) {}

    var body: some View {
        Group {
            if let result = model.result {
                Text("结果 \(result)")
            } else {
                ProgressView()
            }
        }
        .padding()
    }
}
```

## 绑定调用方的呈现状态

`.popoverHost(selection:)` 接受 `Binding<PopoverSelection>`。一个选择可以保存一个 `Hashable` 值，也可以在不同类型之间切换。

```swift
struct DetailsScreen: View {
    @State private var selection = PopoverSelection()

    var body: some View {
        VStack {
            Button("显示资料") { selection.select("Taylor") }
                .popoverAnchor(for: String.self)

            Button("显示编号") { selection.select(42) }
                .popoverAnchor(for: Int.self)
        }
        .popoverDestination(ProfilePopover.self)
        .popoverDestination(NumberPopover.self)
        .popoverHost(selection: $selection)
    }
}

struct NumberPopover: PopoverDestinationView {
    let route: Int

    var body: some View { Text("编号 \(route)") }
}
```

`PopoverSelection` 的副本可独立选中或清空。可用 `PopoverSelection(value)` 指定初始值，用 `value(as:)` 读取指定类型的选中值，或用 `clear()` 关闭。通过 `@Environment(\.dismiss)` 或系统交互关闭时，Host 会清空绑定里的选中值。

当绑定中的值暂时没有匹配目标时，Host 保留选择，等目标注册后再呈现。若移除正在呈现的锚点，弹窗会关闭，选择仍由调用方持有。相同目标重新注册时会再次呈现。需要结束这次选择时，调用 `selection.clear()`。

`@Environment(\.presentPopover)` 会将有匹配目标的请求写入当前绑定。同一个 Host 换绑后，先前取得的 `PopoverAction` 会使用新绑定。Host 卸载时会释放绑定，指向该 Host 的动作随之失效。

## 跨模块共享呈现状态

ViewModel 和 Coordinator 可以通过同一个模型修改 `PopoverSelection`，由视图将它绑定给 Host。

```swift
@MainActor
@Observable
final class ProfileViewModel {
    var popoverSelection = PopoverSelection()

    func showProfile(_ name: String) {
        popoverSelection.select(name)
    }
}

struct ProfileScreen: View {
    @Bindable var model: ProfileViewModel

    var body: some View {
        Button("显示资料") { model.showProfile("Taylor") }
            .popoverAnchor(for: String.self)
            .popoverDestination(ProfilePopover.self)
            .popoverHost(selection: $model.popoverSelection)
    }
}
```

## 运行时规则

- 嵌套 Host 各自拥有自己的目标作用域。`presentPopover` 向最近的 Host 发起请求。未连接 Host、目标尚未注册或查找失败的请求直接丢弃。
- 内容按类型匹配。锚点按值优先于按类型匹配，按值匹配也要求类型一致。内容或锚点有多个同等匹配时，采用 SwiftUI 视图树上收集到的第一个注册。
- `.popoverAnchor` 标记的视图提供锚点。新匹配的请求替换当前呈现，移除当前内容或锚点会关闭呈现。卸载 Host 也会关闭弹窗。
- 紧凑环境使用 SwiftUI 的默认适配行为。可在目标内容上使用 `.presentationCompactAdaptation(.popover)` 保留浮层形态。

## API 速查

| API | 用途 |
| --- | --- |
| `.popover(presented:contentEvaluation:attachmentAnchor:arrowEdge:content:)` | 用布尔绑定呈现 Popover。默认提前求值，可指定 `.lazy`。 |
| `.sheet(presented:contentEvaluation:onDismiss:content:)` | 用布尔绑定呈现 Sheet。默认提前求值，可指定 `.lazy`。 |
| `.popoverHost(selection:)` | 绑定调用方持有的 `PopoverSelection`。 |
| `.popoverDestination(Destination.self)` | 注册弹窗视图类型，路由类型由视图的 `Route` 推断。 |
| `PopoverDestinationView` | 使用 `init(route:)` 接收选中的路由。 |
| `PopoverItem` | 把可观察模型包装为以实例身份匹配的路由。 |
| `.popoverAnchor(for:)` / `.popoverAnchor(value:)` | 标记来源视图，可配置 `attachmentAnchor` 和 `arrowEdge`。 |
| `PopoverSelection` | 用 `select(_:)`、`value(as:)` 和 `clear()` 更新或读取选择。 |
| `@Environment(\.presentPopover)` | 获取当前 Host 的 `PopoverAction`，在 View 内发起呈现。 |

## 运行回归测试

`swift test` 运行单元测试。UI 回归可在 [PopVerification 工程](Examples/PopVerification/PopVerification.xcodeproj) 中选择 `PopVerification` Scheme 后运行。命令行可用 `xcrun simctl list devices available` 查模拟器 ID，再从仓库根目录运行。

```sh
xcodebuild test \
  -project Examples/PopVerification/PopVerification.xcodeproj \
  -scheme PopVerification \
  -destination 'platform=iOS Simulator,id=<SIMULATOR_UDID>' \
  -parallel-testing-enabled NO \
  CODE_SIGNING_ALLOWED=NO
```

提交问题时，请附上可复现的代码、Xcode 和系统版本，以及预期与实际的呈现行为。

## 许可证

本项目采用 [MIT 许可证](LICENSE)。
