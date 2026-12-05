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
}
