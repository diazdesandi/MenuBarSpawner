import Testing
@testable import MenuBarSpawner

struct ItemTintTests {
    @Test
    func neutralHasNoColor() {
        #expect(ItemTint.neutral.color == nil)
    }

    @Test(arguments: [ItemTint.info, .success, .warning, .error])
    func nonNeutralTintsHaveColor(tint: ItemTint) {
        #expect(tint.color != nil)
    }

    @Test(arguments: ItemTint.allCases)
    func labelIsCapitalizedRawValue(tint: ItemTint) {
        #expect(tint.label == tint.rawValue.capitalized)
    }
}
