//
//  ReduceMotionAnimation.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 21.12.26.
//

import SwiftUI

/// How long a dismissing sheet takes to clear the view underneath. Changes made while a sheet still
/// covers a view wait this long before animating, so they're actually seen.
let sheetClearDelay: TimeInterval = 0.35

private struct ReduceMotionAnimation<Value: Equatable>: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let animation: Animation
    let value: Value

    func body(content: Content) -> some View {
        content.animation(reduceMotion ? nil : animation, value: value)
    }
}

extension View {
    /// Like `animation(_:value:)`, but changes snap into place when Reduce Motion is on.
    func animationUnlessReduceMotion(_ animation: Animation, value: some Equatable) -> some View {
        modifier(ReduceMotionAnimation(animation: animation, value: value))
    }

    /// Animates a change once any covering sheet has gone: shelf numbers and supply after a brew or
    /// refill, and a recipe's sweet spot sparkles after a brew.
    func animationAfterSheet(value: some Equatable) -> some View {
        animationUnlessReduceMotion(.smooth(duration: 0.6).delay(sheetClearDelay), value: value)
    }
}
