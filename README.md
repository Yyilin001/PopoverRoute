# PopoverRoute

[English](README.en.md)

PopoverRoute 为 SwiftUI 原生 Popover 提供值驱动的目标注册和呈现管理。使用 Swift 6 工具链，支持 iOS 17 和 macOS 14 及以上版本。

## 安装

在 Xcode 中选择 **File → Add Package Dependencies…**，添加仓库，选择 **Up to Next Major Version**，最低版本填 `0.2.0`，然后选择 `PopoverRoute` 库产品。[GitHub 仓库](https://github.com/Yyilin001/PopoverRoute)

通过 Swift Package Manager 接入时，将以下声明加入 `Package.swift` 的 `dependencies`。

```swift
.package(url: "https://github.com/Yyilin001/PopoverRoute.git", from: "0.2.0")
```

在使用它的 target 中加入 `.product(name: "PopoverRoute", package: "popoverroute")`，然后 `import PopoverRoute`。也可以在 Xcode 中将本地检出目录添加为包。

## 为什么创建这个库？

SwiftUI 原生 `.popover` 在来源视图上声明呈现绑定、锚点和内容。当一个界面有多个弹窗来源，或 ViewModel、Coordinator 也需要发起呈现时，应用还要组织这些绑定，并自行协调互斥、切换和关闭。

PopoverRoute 参考了 `NavigationStack` 和 `navigationDestination` 的值驱动设计。用 `popoverDestination` 注册内容，用 `popoverAnchor` 标记来源视图。调用方传入一个 `Hashable` 值，Host 在自己的视图作用域内匹配内容和锚点，并协调弹窗切换。

### 设计原则

- **集中管理呈现状态，由来源视图执行呈现。** 每个 Host 同时协调一个弹窗。来源视图通过原生 `.popover` 呈现内容，沿用 SwiftUI 的定位、动画、手势和局部环境。
- **由调用方持有呈现状态。** `.popoverHost(selection:)` 使用调用方持有的 `PopoverSelection`。View 可以调用 `presentPopover(value)`，ViewModel 和 Coordinator 可以通过共享模型更新选择。原生关闭会清空绑定。
- **沿用平台的适配规则。** 紧凑环境采用 SwiftUI 的默认适配行为，应用可在弹窗内容上用 `presentationCompactAdaptation` 指定呈现形式。锚点和箭头也使用 SwiftUI 的配置类型。

## 在 View 中呈现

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
            .popoverDestination(for: String.self) { name in
                ProfilePopover(name: name)
            }
    }
}

struct ProfilePopover: View {
    @Environment(\.dismiss) private var dismiss
    let name: String

    var body: some View {
        VStack {
            Text(name)
            Button("关闭") { dismiss() }
        }
        .padding()
    }
}
```

## 标记锚点

### 集中注册内容

用 `.popoverDestination(for:)` 在 Host 内集中注册内容，用 `.popoverAnchor(value:)` 标记每个要附着的视图。下面的按钮更新选择，弹窗附着在 Jordan 的名字上。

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
        .popoverDestination(for: String.self) { name in
            ProfilePopover(name: name)
        }
        .popoverHost(selection: $selection)
    }
}
```

用 `.popoverDestination(value:)` 为某个具体值单独注册内容。一个视图要承载该类型的多个值时，可以用 `.popoverAnchor(for:)` 标记。Host 分别匹配内容和锚点，两者都按值优先于按类型，并且必须处于同一个 Host 作用域。缺少匹配的锚点时，Host 保留外部选择，等锚点注册后再呈现。

### 配置附着位置和箭头

`.popoverAnchor` 接收 SwiftUI 的 `attachmentAnchor` 和 `arrowEdge`。默认锚点是 `.rect(.bounds)`，箭头使用系统默认行为。可以传入 `.point(_:)` 或自定义矩形。箭头方向遵循原生 SwiftUI 的系统版本行为，iOS 18.1 起支持显式指定方向。

```swift
Image(systemName: "person.crop.circle")
    .popoverAnchor(value: "Taylor", attachmentAnchor: .point(.bottom), arrowEdge: .top)
    .popoverDestination(value: "Taylor") {
        ProfilePopover(name: "Taylor")
    }
    .environment(\.locale, Locale(identifier: "zh_Hans"))
```

弹窗内容继承锚点位置的环境。可像使用原生 `.popover` 一样，把局部环境修饰符写在锚点修饰器之后，或由包含锚点的父视图提供。

把标记锚点的修饰器挂在一个有明确布局边界的视图上。自定义 View 如果在 `body` 中直接返回多个并列视图，用 `VStack`、`HStack` 等容器把它们组成同一个锚点。

## 在弹窗内读取和编辑实时数据

把需要实时更新的数据通过 `Binding` 或可观察模型交给弹窗内容。下面的弹窗通过 `@Binding` 读取打开时的值，也会把编辑写回源视图。

```swift
struct EditNameScreen: View {
    @State private var selection = PopoverSelection()
    @State private var name = "Taylor"

    var body: some View {
        Button("编辑名字") { selection.select("edit-name") }
            .popoverAnchor(value: "edit-name")
            .popoverDestination(value: "edit-name") {
                EditNamePopover(name: $name)
            }
            .popoverHost(selection: $selection)
    }
}

struct EditNamePopover: View {
    @Binding var name: String

    var body: some View {
        TextField("名字", text: $name)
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
        .popoverDestination(for: String.self) { name in
            ProfilePopover(name: name)
        }
        .popoverDestination(for: Int.self) { number in
            Text("编号 \(number)")
        }
        .popoverHost(selection: $selection)
    }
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
            .popoverDestination(for: String.self) { name in
                ProfilePopover(name: name)
            }
            .popoverHost(selection: $model.popoverSelection)
    }
}
```

## 运行时规则

- 嵌套 Host 各自拥有自己的目标作用域。`presentPopover` 向最近的 Host 发起请求。未连接 Host、目标尚未注册或查找失败的请求直接丢弃。
- 按值匹配优先于按类型匹配。同一优先级采用 SwiftUI 视图树上收集到的第一个目标。按值匹配也要求类型一致。
- `.popoverAnchor` 标记的视图提供锚点。新匹配的请求替换当前呈现，移除当前内容或锚点会关闭呈现。卸载 Host 也会关闭弹窗。
- 紧凑环境使用 SwiftUI 的默认适配行为。可在目标内容上使用 `.presentationCompactAdaptation(.popover)` 保留浮层形态。

## API 速查

| API | 用途 |
| --- | --- |
| `.popoverHost(selection:)` | 绑定调用方持有的 `PopoverSelection`。 |
| `.popoverDestination(for:destination:)` | 为一个 `Hashable` 类型注册内容。 |
| `.popoverDestination(value:destination:)` | 为一个具体值注册内容。 |
| `.popoverAnchor(for:)` / `.popoverAnchor(value:)` | 标记来源视图，可配置 `attachmentAnchor` 和 `arrowEdge`。 |
| `PopoverSelection` | 用 `select(_:)`、`value(as:)` 和 `clear()` 更新或读取选择。 |
| `@Environment(\.presentPopover)` | 获取当前 Host 的 `PopoverAction`，在 View 内发起呈现。 |

## 从 0.1.0 迁移

在原来的来源视图上添加 `.popoverAnchor(for:)` 或 `.popoverAnchor(value:)`，将定位参数移到锚点修饰器。内容闭包继续写在 `.popoverDestination` 中，也可以移到 Host 内的容器上。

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
