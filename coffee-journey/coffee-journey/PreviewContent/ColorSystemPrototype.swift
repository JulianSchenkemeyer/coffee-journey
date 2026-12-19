//
//  ColorSystemPrototype.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 19.12.26.
//

#if DEBUG
import SwiftUI

/// Design board for the color system. Not used by the app.
private struct ColorSystemBoard: View {
    var body: some View {
        List {
            Section("Brand") {
                swatch("Accent", Color.accentColor)
                HStack {
                    Button("Brew", systemImage: CJSymbol.Action.brew) {}
                        .buttonStyle(.borderedProminent)
                    Button("Refill", systemImage: CJSymbol.Action.refill) {}
                        .buttonStyle(.bordered)
                    Toggle("", isOn: .constant(true)).labelsHidden()
                }
            }

            Section("Semantic") {
                swatch("Positive · good brew, peak freshness", .semanticPositive)
                swatch("Negative · bad brew, stale beans", .semanticNegative)
                swatch("Warning · low supply, resting beans", .semanticWarning)
            }

            Section("Roast") {
                ForEach(RoastCategory.allCases, id: \.self) { roast in
                    swatch(roast.rawValue.capitalized, roast.color)
                }
            }

            Section("Shelf rows") {
                PrototypeShelfRow(coffee: Coffee.Mock.espresso)
                PrototypeShelfRow(coffee: Coffee.Mock.darkRoast)
            }
        }
    }

    private func swatch(_ title: String, _ color: Color) -> some View {
        HStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(color)
                .frame(width: 44, height: 28)
            Text(title)
                .font(.subheadline)
        }
    }
}

/// `CoffeeShelfEntryView` with a roast-colored leading stripe and semantic freshness color.
private struct PrototypeShelfRow: View {
    var coffee: Coffee

    private var roast: RoastCategory {
        RoastCategory(rawValue: coffee.roastCategory.lowercased()) ?? .medium
    }

    var body: some View {
        HStack(spacing: 12) {
            Capsule()
                .fill(roast.color.gradient)
                .frame(width: 5)

            VStack(alignment: .leading, spacing: 6) {
                Text(coffee.name)
                    .font(.title3)

                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(coffee.roaster)
                        if let roastDate = coffee.newestRefill?.roastDate {
                            Text(roastDate, format: Date.RelativeFormatStyle(
                                allowedFields: [.day, .week], presentation: .numeric))
                                .foregroundStyle(freshnessColor(for: roastDate))
                        }
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        Text(Measurement(value: coffee.amountLeft, unit: UnitMass.grams),
                             format: .measurement(width: .abbreviated, usage: .asProvided))
                            .foregroundStyle(.primary)
                        Text("Brews: \(coffee.totalBrews)")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func freshnessColor(for date: Date) -> Color {
        let days = Calendar.current.dateComponents([.day], from: date, to: .now).day ?? 0
        switch days {
        case ..<8: return .semanticWarning
        case ..<35: return .semanticPositive
        default: return .semanticNegative
        }
    }
}

#Preview("Light") {
    ColorSystemBoard()
}

#Preview("Dark") {
    ColorSystemBoard()
        .preferredColorScheme(.dark)
}
#endif
