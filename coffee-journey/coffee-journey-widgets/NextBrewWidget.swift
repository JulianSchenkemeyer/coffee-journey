//
//  NextBrewWidget.swift
//  coffee-journey-widgets
//

import CoffeeCore
import OSLog
import SwiftData
import SwiftUI
import WidgetKit


struct NextBrewWidget: Widget {
    var body: some WidgetConfiguration {
        // Widgets on the Home Screen are tied to this name, so it must not change.
        StaticConfiguration(kind: "next-brew", provider: NextBrewProvider()) { entry in
            NextBrewWidgetView(entry: entry)
                .containerBackground(for: .widget) { WidgetCornerLight() }
        }
        .configurationDisplayName("Next Brew")
        .description("What to set up for your next brew.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

nonisolated struct NextBrewEntry: TimelineEntry {
    enum Content {
        case nextBrew(NextBrew)
        case nothingToBrew
        /// The store can't be read until the app has been opened.
        case appNeeded
    }

    let date: Date
    let content: Content

    /// The app reloads the widget after every save. Only a failed read needs another try, because
    /// opening an app that is still in memory reloads nothing.
    var reloadPolicy: TimelineReloadPolicy {
        switch content {
        case .nextBrew, .nothingToBrew: .never
        case .appNeeded: .after(date.addingTimeInterval(15 * 60))
        }
    }

    var hasParameters: Bool {
        guard case .nextBrew(let nextBrew) = content else { return false }
        return nextBrew.parameters != nil
    }

    static let sample = NextBrewEntry(date: .now, content: .nextBrew(NextBrew(
        coffeeName: "Ethiopia Yirgacheffe",
        parameters: NextBrew.Parameters(amountCoffee: 18, grindSetting: 12, grindFractionDigits: 0, temperature: 94)
    )))
}

nonisolated struct NextBrewProvider: TimelineProvider {
    func placeholder(in context: Context) -> NextBrewEntry { .sample }

    func getSnapshot(in context: Context, completion: @escaping @Sendable (NextBrewEntry) -> Void) {
        let isPreview = context.isPreview
        Task { @MainActor in
            let entry = Self.currentEntry()
            // The widget gallery shows what the widget looks like with data, even if there is none yet.
            completion(isPreview && !entry.hasParameters ? .sample : entry)
        }
    }

    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<NextBrewEntry>) -> Void) {
        Task { @MainActor in
            let entry = Self.currentEntry()
            completion(Timeline(entries: [entry], policy: entry.reloadPolicy))
        }
    }

    @MainActor private static func currentEntry() -> NextBrewEntry {
        NextBrewEntry(date: .now, content: readContent())
    }

    // Opens the store every time, so that it isn't kept open while the app migrates it.
    @MainActor private static func readContent() -> NextBrewEntry.Content {
        guard let container = ContainerFactory.openForReading() else { return .appNeeded }
        do {
            return try NextBrew(in: ModelContext(container)).map { .nextBrew($0) } ?? .nothingToBrew
        } catch {
            Logger(subsystem: Bundle.main.bundleIdentifier ?? "coffee-journey", category: "Widgets")
                .error("Could not read the next brew: \(String(reflecting: error), privacy: .public)")
            return .appNeeded
        }
    }
}


struct NextBrewWidgetView: View {
    @Environment(\.widgetFamily) private var family

    let entry: NextBrewEntry

    var body: some View {
        Group {
            switch entry.content {
            case .nextBrew(let nextBrew): NextBrewDetails(nextBrew: nextBrew)
            case .nothingToBrew: message("Brew a coffee to see it here.")
            case .appNeeded: message("Open Coffee Journey to see your next brew here.")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        // The values are already large. Beyond this, the labels would push them out of the widget.
        .dynamicTypeSize(...(family == .systemSmall ? .xLarge : .xxxLarge))
    }

    private func message(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(.widgetLabel)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}


private struct NextBrewDetails: View {
    @Environment(\.widgetFamily) private var family

    let nextBrew: NextBrew

    var body: some View {
        switch family {
        case .systemSmall: small
        default: medium
        }
    }

    private var medium: some View {
        VStack(alignment: .leading, spacing: 0) {
            name(.title3, lines: 2)
            Spacer(minLength: 4)
            HStack(alignment: .bottom, spacing: 12) {
                if let parameters = nextBrew.parameters {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        grind(parameters, size: 30)
                        temperature(parameters, size: 30)
                        beans(parameters, size: 30)
                    }
                } else {
                    noRecipe
                }
                StartLink(diameter: 52)
            }
        }
    }

    // Start takes the place of a fourth value.
    private var small: some View {
        VStack(alignment: .leading, spacing: 0) {
            name(.subheadline, lines: 1)
            Spacer(minLength: 4)
            if let parameters = nextBrew.parameters {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    grind(parameters, size: 22)
                    temperature(parameters, size: 22)
                }
                Spacer(minLength: 4)
            }
            HStack(alignment: .bottom, spacing: 6) {
                if let parameters = nextBrew.parameters {
                    beans(parameters, size: 22)
                } else {
                    noRecipe
                }
                StartLink(diameter: 44)
            }
        }
    }

    private func name(_ style: Font.TextStyle, lines: Int) -> some View {
        Text(nextBrew.coffeeName)
            .font(.system(style, design: .serif, weight: .semibold))
            .lineLimit(lines)
            .minimumScaleFactor(0.85)
    }

    private var noRecipe: some View {
        Text("No recipe yet")
            .font(.footnote)
            .foregroundStyle(.widgetLabel)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func grind(_ parameters: NextBrew.Parameters, size: CGFloat) -> some View {
        cell("Grind", parameters.grindSetting.formatted(.number.precision(.fractionLength(parameters.grindFractionDigits))), size: size)
    }

    private func temperature(_ parameters: NextBrew.Parameters, size: CGFloat) -> some View {
        cell("Temp", parameters.temperature.formatted(), unit: RecipeConstants.Temperature.unit, size: size)
    }

    private func beans(_ parameters: NextBrew.Parameters, size: CGFloat) -> some View {
        cell("Beans", parameters.amountCoffee.formatted(.number.precision(.fractionLength(0...1))),
             unit: RecipeConstants.Beans.unit, size: size)
    }

    private func cell(_ label: LocalizedStringKey, _ value: String, unit: String = "", size: CGFloat) -> some View {
        // One text with the space in the small font, so that value and unit stay close and shrink together.
        let unit = Text(unit.isEmpty ? "" : " \(unit)")
            .font(.system(size: max(12, size * 0.42), weight: .medium, design: .rounded))
            .foregroundStyle(.widgetLabel)

        return VStack(alignment: .leading, spacing: 0) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.widgetLabel)
            Text("\(value)\(unit)")
                .font(.system(size: size, weight: .semibold, design: .rounded))
                .minimumScaleFactor(0.7)
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}


private extension ShapeStyle where Self == Color {
    /// Darker than `.secondary`, which is hard to read at this size in light mode.
    static var widgetLabel: Color { .primary.opacity(0.6) }
}


private struct StartLink: View {
    @Environment(\.widgetRenderingMode) private var renderingMode

    let diameter: CGFloat

    var body: some View {
        Link(destination: AppLink.nextBrew.url) {
            Image(systemName: CJSymbol.Action.brew)
                .font(.system(size: diameter * 0.42, weight: .semibold))
                .foregroundStyle(renderingMode == .fullColor ? Color.white : Color.primary)
                .frame(width: diameter, height: diameter)
                // A tinted widget draws every color the same, so a solid circle would hide its symbol.
                // Named directly, because `Color.accentColor` was blue in the previews.
                .background(Color(.accent).opacity(renderingMode == .fullColor ? 1 : 0.25), in: .circle)
        }
        .accessibilityLabel("Start brew")
    }
}


/// The warm corner light of the app's screens, sized for a widget.
private struct WidgetCornerLight: View {
    var body: some View {
        Color(.secondarySystemGroupedBackground)
            .overlay {
                LinearGradient(colors: [Color(.roastMedium).opacity(0.10), Color(.roastMedium).opacity(0.02)],
                               startPoint: .top, endPoint: .bottom)
            }
            .overlay {
                RadialGradient(colors: [Color(.accent).opacity(0.18), .clear],
                               center: .topLeading, startRadius: 0, endRadius: 260)
            }
    }
}


private extension NextBrewEntry {
    nonisolated static let longName = NextBrewEntry(date: .now, content: .nextBrew(NextBrew(
        coffeeName: "Colombia Huila Pink Bourbon Natural",
        parameters: NextBrew.Parameters(amountCoffee: 18.5, grindSetting: 10.4, grindFractionDigits: 1, temperature: 100)
    )))

    nonisolated static let noRecipe = NextBrewEntry(date: .now, content: .nextBrew(NextBrew(
        coffeeName: "Sumatra Mandheling", parameters: nil
    )))
}

#Preview("Small", as: .systemSmall) {
    NextBrewWidget()
} timeline: {
    NextBrewEntry.sample
    NextBrewEntry.longName
    NextBrewEntry.noRecipe
    NextBrewEntry(date: .now, content: .nothingToBrew)
    NextBrewEntry(date: .now, content: .appNeeded)
}

#Preview("Medium", as: .systemMedium) {
    NextBrewWidget()
} timeline: {
    NextBrewEntry.sample
    NextBrewEntry.longName
    NextBrewEntry.noRecipe
    NextBrewEntry(date: .now, content: .nothingToBrew)
    NextBrewEntry(date: .now, content: .appNeeded)
}
