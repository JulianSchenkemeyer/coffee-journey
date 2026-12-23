//
//  SweetSpotWash.swift
//  coffee-journey
//

import SwiftUI


// Bounds of each row that shows a new sweet spot.
private struct SweetSpotRowKey: PreferenceKey {
    static let defaultValue: [Anchor<CGRect>] = []

    static func reduce(value: inout [Anchor<CGRect>], nextValue: () -> [Anchor<CGRect>]) {
        value += nextValue()
    }
}

extension View {
    /// Marks the row this view sits in for `sweetSpotWash()`. Only the view's height is used, so
    /// in a grid row mark the tallest cell; the wash always spans the full width.
    func sweetSpotRow(isActive: Bool) -> some View {
        anchorPreference(key: SweetSpotRowKey.self, value: .bounds) { isActive ? [$0] : [] }
    }

    /// Briefly washes each marked row in a soft highlight, once, when it first shows a new sweet
    /// spot. Drawn behind this whole view so a grid row gets one seamless shape across its cells.
    func sweetSpotWash() -> some View {
        modifier(SweetSpotWashModifier())
    }
}

private struct SweetSpotWashModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.backgroundPreferenceValue(SweetSpotRowKey.self) { rows in
            // A flash is exactly what Reduce Motion asks to avoid; the sparkles still mark the row.
            if !reduceMotion && !rows.isEmpty {
                GeometryReader { proxy in
                    // Identified by position, so a row that starts flashing later gets its own flash.
                    ForEach(rows.map { proxy[$0] }, id: \.minY) { row in
                        WashFlash()
                            .frame(width: proxy.size.width + 16, height: row.height + 8)
                            .position(x: proxy.size.width / 2, y: row.midY)
                    }
                }
            }
        }
    }
}

// Plays once when it appears: waits for a covering brew sheet to clear, fades in, then out.
private struct WashFlash: View {
    @State private var played = false

    var body: some View {
        RoundedRectangle(cornerRadius: 10)
            .fill(.yellow.opacity(0.18))
            .keyframeAnimator(initialValue: 0.0, trigger: played) { content, opacity in
                content.opacity(opacity)
            } keyframes: { _ in
                LinearKeyframe(0.0, duration: sheetClearDelay)
                CubicKeyframe(1.0, duration: 0.25)
                LinearKeyframe(1.0, duration: 0.3)
                CubicKeyframe(0.0, duration: 1.2)
            }
            .onAppear { played = true }
    }
}
