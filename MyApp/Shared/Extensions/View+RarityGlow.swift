import SwiftUI

// Outer glow for a ticket in its rarity colour (r20 tight + r60 wide).
extension View {
    // Adds the glow.
    func rarityGlow(_ rarity: Rarity, strength: Double = 1) -> some View {
        self
            .shadow(color: rarity.color.opacity(rarity.glow.inner * strength), radius: 20)
            .shadow(color: rarity.color.opacity(rarity.glow.outer * strength), radius: 60)
    }
}
