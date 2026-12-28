// Hides photos, filenames and details while the app is not active, so the app switcher snapshot shows
// only the logo. A sheet is presented separately, so every sheet needs this as well as the root.
import SwiftUI

private struct PrivacyCover: ViewModifier {
    let appearance: MewtTheme
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content.overlay {
            // Only an overlay: the screen underneath keeps its tab, scroll position, search and sheets.
            ZStack {
                if scenePhase != .active {
                    ZStack {
                        appearance.swatchBackground
                        LogoMark(ink: appearance.palette(accent: .cyan).textPrimary)
                            .frame(width: 84, height: 78)
                    }
                    .ignoresSafeArea()
                    .transition(.identity)
                }
            }
            // No animation, or iOS could take its snapshot half way through a fade.
            .transaction { $0.animation = nil }
        }
    }
}

extension View {
    func privacyCover(_ appearance: MewtTheme) -> some View {
        modifier(PrivacyCover(appearance: appearance))
    }
}
