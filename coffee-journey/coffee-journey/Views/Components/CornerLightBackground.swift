//
//  CornerLightBackground.swift
//  coffee-journey
//

import CoffeeCore
import SwiftUI


/// Warm background: a faint tint fade with caramel light from the window's top-leading corner.
///
/// Each split view column draws its own copy (columns can't be made transparent to share one).
/// The vertical fade lines up across columns by itself; the corner light is shifted by the column's
/// distance from the window's leading edge, so sidebar and detail read as a single surface.
struct CornerLightBackground: View {
    @Environment(\.cornerLightTint) private var tint

    var body: some View {
        Color(.systemGroupedBackground)
            .overlay {
                LinearGradient(colors: [tint.opacity(0.22), tint.opacity(0.06)],
                               startPoint: .top, endPoint: .bottom)
            }
            .overlay {
                RadialGradient(colors: [Color.accentColor.opacity(0.3), .clear],
                               center: .topLeading, startRadius: 0, endRadius: 520)
                    .visualEffect { content, proxy in
                        content.offset(x: -proxy.frame(in: .global).minX)
                    }
            }
            .clipped()
            .animation(.easeInOut(duration: 0.6), value: tint)
    }
}

extension EnvironmentValues {
    @Entry var cornerLightTint: Color = .roastMedium
}

extension Router.Route {
    /// The background tint while this route is the split view's selection.
    var backgroundTint: Color {
        switch self {
        case .coffeeDetails(let coffee),
             .editCoffee(let coffee),
             .brewHistory(let coffee, _),
             .recipes(let coffee),
             .recipeDetails(let coffee, _):
            coffee.roast.color
        case .equipmentDetails, .maintenanceHistory:
            .roastMedium
        }
    }
}

extension View {
    /// Applied to a `NavigationSplitView`; tints its columns' backgrounds after the selection.
    func cornerLightTint(for selection: Router.Route?) -> some View {
        environment(\.cornerLightTint, selection?.backgroundTint ?? .roastMedium)
    }

    /// Sets `CornerLightBackground` as the enclosing navigation column's background.
    func cornerLightBackground() -> some View {
        // The list's own grouped gray would otherwise cover the container background.
        scrollContentBackground(.hidden)
            // Split view columns resolve the top edge to `.hard`: an opaque band with a sharp bottom line that keeps
            // the previous tint until the content scrolls. `.soft` blurs the live content instead.
            .scrollEdgeEffectStyle(.soft, for: .top)
            .containerBackground(for: .navigation) { CornerLightBackground() }
    }
}
