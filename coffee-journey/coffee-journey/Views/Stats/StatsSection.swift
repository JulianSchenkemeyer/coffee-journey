//
//  StatsSection.swift
//  coffee-journey
//

import SwiftUI


/// A titled group on the stats screen: the title and a one-line explanation above,
/// the content on a material card.
struct StatsSection<Content: View>: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.secondary)
                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)

            VStack(alignment: .leading, spacing: 20) {
                content
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
    }
}


/// A titled chart or list inside a `StatsSection`.
struct StatsBlock<Content: View>: View {
    let title: LocalizedStringKey
    var caption: Text?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                if let caption {
                    caption
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            content
        }
    }
}


/// A label and its value on one line, for figures that don't need a chart.
struct StatsRow: View {
    let title: LocalizedStringKey
    let value: Text
    var detail: Text?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer(minLength: 16)
            VStack(alignment: .trailing, spacing: 2) {
                value
                    .multilineTextAlignment(.trailing)
                    .monospacedDigit()
                if let detail {
                    detail
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .font(.subheadline)
        .accessibilityElement(children: .combine)
    }
}


/// A thin bar showing a share of a whole, for lists that break a total down.
/// Same hue on a same-ramp track, so the bar reads as a share of the whole.
struct ShareBar: View {
    /// 0...1
    let share: Double

    var body: some View {
        Capsule()
            .fill(Color.accentColor.opacity(0.18))
            .frame(height: 6)
            .overlay(alignment: .leading) {
                GeometryReader { proxy in
                    Capsule()
                        .fill(Color.accentColor)
                        .frame(width: proxy.size.width * min(max(share, 0), 1))
                }
            }
            .accessibilityHidden(true)
    }
}
