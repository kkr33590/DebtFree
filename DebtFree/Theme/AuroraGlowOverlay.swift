import SwiftUI
import Aurora

/// The Aurora glow along the edges of the screen.
/// Same calls that AuroraKit's AuroraScreen uses. Turned on or off from Settings.
struct AuroraGlowOverlay: View {
    @AppStorage("auroraGlowEnabled") private var enabled = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if enabled && !reduceMotion {
            AuroraGlow(.standard)
                .palette(.appleIntelligence)
                .ignoresSafeArea()
                .allowsHitTesting(false)
        }
    }
}

extension View {
    /// Puts the Aurora glow on top of the whole view.
    func auroraGlow() -> some View {
        overlay { AuroraGlowOverlay() }
    }
}