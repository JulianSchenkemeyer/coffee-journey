//
//  CornerLightBackground.swift
//  coffee-journey
//

import SwiftUI


/// Warm list background: a faint roast fade with caramel light from the top-leading corner.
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
            }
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
