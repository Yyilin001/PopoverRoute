import PopoverRoute
import SwiftUI
import Testing

struct PresentationContentEvaluationTests {
    @MainActor
    @Test
    func defaultBuildersRunImmediatelyWhileLazyAndNativeBuildersWait() {
        let source = EmptyView()
        let isPresented = Binding.constant(false)
        var buildCount = 0

        func buildContent() -> some View {
            buildCount += 1
            return EmptyView()
        }

        _ = source.sheet(presented: isPresented, contentEvaluation: .lazy) { buildContent() }
        _ = source.popover(presented: isPresented, contentEvaluation: .lazy) { buildContent() }
        _ = source.sheet(isPresented: isPresented) { buildContent() }
        _ = source.popover(isPresented: isPresented) { buildContent() }
        #expect(buildCount == 0)

        _ = source.sheet(presented: isPresented) { buildContent() }
        #expect(buildCount == 1)
        _ = source.popover(presented: isPresented) { buildContent() }
        #expect(buildCount == 2)
    }
}
