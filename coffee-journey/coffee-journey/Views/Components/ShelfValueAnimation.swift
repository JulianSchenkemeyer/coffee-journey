//
//  ShelfValueAnimation.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 21.12.26.
//

import SwiftUI

private struct ShelfValueAnimation<Value: Equatable>: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let value: Value

    func body(content: Content) -> some View {
        // Shelf values usually change while a sheet still covers the row; the delay lets the
        // sheet clear first so the change is actually seen.
        content.animation(reduceMotion ? nil : .smooth(duration: 0.6).delay(0.35), value: value)
    }
}

extension View {
    /// Animates changes to a shelf row's numbers and supply once any covering sheet has gone.
    func shelfValueAnimation(value: some Equatable) -> some View {
        modifier(ShelfValueAnimation(value: value))
    }
}
