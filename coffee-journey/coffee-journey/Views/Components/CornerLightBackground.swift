//
//  CornerLightBackground.swift
//  coffee-journey
//

import SwiftUI


/// Warm background: a faint roast fade with caramel light from the window's top-leading corner.
///
/// Each split view column draws its own copy (columns can't be made transparent to share one).
/// The vertical fade lines up across columns by itself; the corner light is shifted by the column's
/// distance from the window's leading edge, so sidebar and detail read as a single surface.
struct CornerLightBackground: View {
    var body: some View {
        Color(.systemGroupedBackground)
            .overlay {
                LinearGradient(colors: [Color.roastMedium.opacity(0.18), Color.roastLight.opacity(0.06)],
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
    }
}

extension View {
    /// Sets `CornerLightBackground` as the enclosing navigation column's background.
    func cornerLightBackground() -> some View {
        // The list's own grouped gray would otherwise cover the container background.
        scrollContentBackground(.hidden)
            .containerBackground(for: .navigation) { CornerLightBackground() }
    }
}
