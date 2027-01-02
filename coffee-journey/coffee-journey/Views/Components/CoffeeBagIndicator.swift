//
//  CoffeeBagIndicator.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 20.12.26.
//

import CoffeeCore
import SwiftUI

struct CoffeeBagIndicator: View {
    enum Fill {
        case level(Double)
        case empty
    }

    let roast: RoastCategory
    let fill: Fill

    var body: some View {
        Group {
            switch fill {
            case .level(let fraction):
                CoffeeBagShape()
                    .fill(roast.color.opacity(0.2))
                    .overlay {
                        Rectangle()
                            .fill(roast.color.gradient)
                            .scaleEffect(x: 1, y: fraction, anchor: .bottom)
                    }
                    .clipShape(CoffeeBagShape())
            case .empty:
                CoffeeBagShape()
                    .strokeBorder(roast.color, lineWidth: 1.5)
            }
        }
        .aspectRatio(22 / 30, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

struct CoffeeBagShape: InsettableShape {
    var insetAmount: CGFloat = 0

    nonisolated func path(in rect: CGRect) -> Path {
        let rect = rect.insetBy(dx: insetAmount, dy: insetAmount)
        let w = rect.width
        let h = rect.height
        var path = Path()

        let bandHeight = h * 0.14
        path.addRoundedRect(in: CGRect(x: rect.minX + w * 0.1, y: rect.minY,
                                       width: w * 0.8, height: bandHeight),
                            cornerSize: CGSize(width: 1.5, height: 1.5))

        let bodyTop = rect.minY + bandHeight + h * 0.05
        let radius = w * 0.18
        path.move(to: CGPoint(x: rect.minX + w * 0.1, y: bodyTop))
        path.addLine(to: CGPoint(x: rect.maxX - w * 0.1, y: bodyTop))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.maxY - radius),
                          control: CGPoint(x: rect.maxX, y: bodyTop + h * 0.25))
        path.addQuadCurve(to: CGPoint(x: rect.maxX - radius, y: rect.maxY),
                          control: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + radius, y: rect.maxY))
        path.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.maxY - radius),
                          control: CGPoint(x: rect.minX, y: rect.maxY))
        path.addQuadCurve(to: CGPoint(x: rect.minX + w * 0.1, y: bodyTop),
                          control: CGPoint(x: rect.minX, y: bodyTop + h * 0.25))
        path.closeSubpath()
        return path
    }

    nonisolated func inset(by amount: CGFloat) -> CoffeeBagShape {
        var shape = self
        shape.insetAmount += amount
        return shape
    }
}

#Preview {
    HStack(spacing: 16) {
        CoffeeBagIndicator(roast: .light, fill: .level(0.9))
        CoffeeBagIndicator(roast: .medium, fill: .level(0.5))
        CoffeeBagIndicator(roast: .dark, fill: .level(0.12))
        CoffeeBagIndicator(roast: .medium, fill: .empty)
    }
    .frame(height: 30)
}
