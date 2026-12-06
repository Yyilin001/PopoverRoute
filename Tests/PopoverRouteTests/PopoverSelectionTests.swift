import Observation
import PopoverRoute
import Testing

struct PopoverSelectionTests {
    @Test
    func copiesCanBeSelectedAndClearedIndependently() {
        let original = PopoverSelection("Taylor")
        var copy = original
        #expect(copy == original)

        copy.select(42)
        #expect(original.value(as: String.self) == "Taylor")
        #expect(copy.value(as: Int.self) == 42)

        copy.clear()
        #expect(copy.isEmpty)
        #expect(copy.value(as: Int.self) == nil)
        #expect(!original.isEmpty)
    }

    @Test
    func matchingPreservesTheSelectedType() {
        let selection = PopoverSelection(42)

        #expect(selection == PopoverSelection(42))
        #expect(selection != PopoverSelection(42.0))
        #expect(selection.value(as: Double.self) == nil)
    }

    @Test
    func observableItemsKeepTheirIdentityWhenTheModelChanges() {
        let model = ResultModel()
        let item = PopoverItem(model)
        let selected = PopoverSelection(item)
        let items: Set = [item]

        model.result = 42

        #expect(items.contains(PopoverItem(model)))
        #expect(selected == PopoverSelection(PopoverItem(model)))
        #expect(selected.value(as: PopoverItem<ResultModel>.self)?.model.result == 42)

        let other = ResultModel()
        other.result = 42
        #expect(!items.contains(PopoverItem(other)))
    }
}

@Observable
private final class ResultModel {
    var result: Int?
}
