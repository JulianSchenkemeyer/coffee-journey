//
//  SweetSpotWash.swift
//  coffee-journey
//

import SwiftUI


// Bounds of every cell in a row that shows a new sweet spot, keyed by row.
private struct SweetSpotRowKey: PreferenceKey {
    static let defaultValue: [String: [Anchor<CGRect>]] = [:]

    static func reduce(value: inout [String: [Anchor<CGRect>]], nextValue: () -> [String: [Anchor<CGRect>]]) {
        value.merge(nextValue(), uniquingKeysWith: +)
    }
}

extension View {
    /// Marks this view as part of the row `id`, so `sweetSpotWash()` can highlight that row.
    /// A grid row has to mark each of its cells; the wash covers all of them.
    func sweetSpotRow(_ id: String, isActive: Bool) -> some View {
        anchorPreference(key: SweetSpotRowKey.self, value: .bounds) { isActive ? [id: [$0]] : [:] }
    }

    /// Briefly washes each marked row in a soft highlight, once, when it first shows a new sweet
    /// spot. Drawn here rather than per cell so a grid row gets one seamless shape.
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
                    ForEach(rows.keys.sorted(), id: \.self) { id in
                        let rect = rows[id, default: []]
                            .map { proxy[$0] }
                            .reduce(CGRect.null) { $0.union($1) }
                            .insetBy(dx: -8, dy: -4)
                        WashFlash()
                            .frame(width: rect.width, height: rect.height)
                            .position(x: rect.midX, y: rect.midY)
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
