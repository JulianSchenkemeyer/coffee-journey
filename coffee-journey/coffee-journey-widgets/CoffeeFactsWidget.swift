//
//  CoffeeFactsWidget.swift
//  coffee-journey-widgets
//

import CoffeeCore
import SwiftUI
import WidgetKit


struct CoffeeFactsWidget: Widget {
    var body: some WidgetConfiguration {
        // Widgets on the Home Screen are tied to this name, so it must not change.
        AppIntentConfiguration(kind: "coffee-facts", intent: CoffeeFactsConfiguration.self,
                               provider: CoffeeFactsProvider()) { entry in
            CoffeeFactsWidgetView(entry: entry)
                .containerBackground(for: .widget) { WidgetCornerLight() }
        }
        .configurationDisplayName("Coffee Facts")
        .description("A random fact about your coffee life every day.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

nonisolated struct CoffeeFactsEntry: TimelineEntry {
    enum Content {
        case fact(CoffeeFact, FactStyle)
        /// There are too few brews for any fact.
        case tooFewBrews
        /// The store can't be read until the app has been opened.
        case appNeeded
    }

    let date: Date
    let content: Content

    static func sample(_ style: FactStyle) -> CoffeeFactsEntry {
        CoffeeFactsEntry(date: .now, content: .fact(.brews(52), style))
    }
}

struct CoffeeFactsProvider: AppIntentTimelineProvider {
    private static let daysAhead = 7

    func placeholder(in context: Context) -> CoffeeFactsEntry { .sample(.sentence) }

    func snapshot(for configuration: CoffeeFactsConfiguration, in context: Context) async -> CoffeeFactsEntry {
        let entry = entries(for: [.now], style: configuration.style)?.first
        // The widget gallery shows what the widget looks like with data, even if there is none yet.
        if context.isPreview {
            guard case .fact = entry?.content else { return .sample(configuration.style) }
        }
        return entry ?? CoffeeFactsEntry(date: .now, content: .appNeeded)
    }

    func timeline(for configuration: CoffeeFactsConfiguration, in context: Context) async -> Timeline<CoffeeFactsEntry> {
        let now = Date.now
        // Each day has its own fact, and the time spans move with it.
        let dates = [now] + Calendar.current.midnights(after: now, count: Self.daysAhead)
        guard let entries = entries(for: dates, style: configuration.style) else {
            return Timeline(entries: [CoffeeFactsEntry(date: now, content: .appNeeded)], policy: .retry(after: now))
        }
        return Timeline(entries: entries, policy: .atEnd)
    }

    /// `nil` if the store can't be read.
    private func entries(for dates: [Date], style: FactStyle) -> [CoffeeFactsEntry]? {
        WidgetStore.read { context in
            try dates.map { date in
                let fact = try CoffeeFact.ofDay(date, in: context)
                return CoffeeFactsEntry(date: date, content: fact.map { .fact($0, style) } ?? .tooFewBrews)
            }
        }
    }
}


struct CoffeeFactsWidgetView: View {
    @Environment(\.widgetFamily) private var family

    let entry: CoffeeFactsEntry

    var body: some View {
        Group {
            switch entry.content {
            case .fact(let fact, let style): FactDetails(fact: fact, style: style)
            case .tooFewBrews: WidgetMessage("Log a few more brews to see facts about them here.")
            case .appNeeded: WidgetMessage("Open Coffee Journey to see facts about your coffee here.")
            }
        }
        // Beyond this, the text would no longer fit.
        .dynamicTypeSize(...(family == .systemSmall ? .xLarge : .xxxLarge))
    }
}

private struct FactDetails: View {
    let fact: CoffeeFact
    let style: FactStyle

    var body: some View {
        Group {
            switch style {
            case .sentence: FactSentence(fact: fact)
            case .value: FactValue(fact: fact)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(fact.spokenSentence)
        .widgetURL(AppLink.stats.url)
    }
}


/// The fact in words, with its value highlighted.
private struct FactSentence: View {
    @Environment(\.widgetFamily) private var family

    let fact: CoffeeFact

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Did you know?")
                .font(.caption.weight(.medium))
                .foregroundStyle(.widgetLabel)
            Spacer(minLength: 6)
            fact.sentence(Text(fact.value).foregroundStyle(Color(.accent)).fontWeight(.bold))
                .font(.system(family == .systemSmall ? .body : .title2, design: .serif, weight: .medium))
                .minimumScaleFactor(0.7)
            Spacer(minLength: 0)
        }
    }
}


/// The value as large as it fits, with what it means around it.
private struct FactValue: View {
    @Environment(\.widgetFamily) private var family

    let fact: CoffeeFact

    private var isSmall: Bool { family == .systemSmall }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 5) {
                Image(systemName: fact.symbol)
                    .foregroundStyle(Color(.accent))
                label(Text(fact.title), lines: 1)
            }
            .font(.caption.weight(.medium))
            Spacer(minLength: 6)
            if fact.isName {
                WidgetName(name: fact.value, style: isSmall ? .title3 : .title, lines: isSmall ? 3 : 2,
                           minimumScale: 0.7)
            } else {
                Text(fact.value)
                    .font(.widgetValue(size: isSmall ? 44 : 56))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
            Spacer(minLength: 6)
            label(Text(fact.detail), lines: 2)
                .font(.caption)
        }
    }

    private func label(_ text: Text, lines: Int) -> some View {
        text
            .foregroundStyle(.widgetLabel)
            .lineLimit(lines)
            .minimumScaleFactor(0.8)
    }
}


// MARK: - Words

private extension CoffeeFact {
    /// Says "last month" instead of "this month", because the time spans of the Stats tab end today and
    /// aren't calendar months or years.
    func sentence(_ value: Text) -> Text {
        switch self {
        case .brews: Text("You brewed \(value) coffees in the last month.")
        case .favoriteCoffee: Text("Your top coffee of the last month is \(value).")
        case .peakHour: Text("In the last month, your coffee o’clock was around \(value).")
        case .differentCoffees: Text("You brewed \(value) different coffees in the last 12 months.")
        case .beansUsed: Text("You ground \(value) of beans in the last 12 months.")
        case .favoriteRoaster: Text("Your top roaster of the last 12 months is \(value).")
        case .busiestDay(_, let brewCount): Text("Your busiest day of the last 12 months was \(value) with \(brewCount) brews.")
        case .allBrews: Text("You have brewed \(value) coffees so far.")
        }
    }

    /// Includes the number of brews, which only one of the styles shows for a name.
    var spokenSentence: Text {
        let sentence = sentence(Text(spokenValue))
        return switch self {
        case .favoriteCoffee(_, let brewCount), .favoriteRoaster(_, let brewCount): Text("\(sentence) \(brewCount) brews.")
        default: sentence
        }
    }

    var title: LocalizedStringKey {
        switch self {
        case .brews, .allBrews: "Coffees brewed"
        case .favoriteCoffee: "Top coffee"
        case .peakHour: "Coffee o’clock"
        case .differentCoffees: "Different coffees"
        case .beansUsed: "Beans used"
        case .favoriteRoaster: "Top roaster"
        case .busiestDay: "Busiest day"
        }
    }

    var detail: LocalizedStringKey {
        switch self {
        case .brews: "in the last month"
        case .favoriteCoffee(_, let brewCount): "\(brewCount) brews in the last month"
        case .peakHour: "most brews in the last month"
        case .differentCoffees, .beansUsed: "in the last 12 months"
        case .favoriteRoaster(_, let brewCount): "\(brewCount) brews in the last 12 months"
        case .busiestDay(_, let brewCount): "\(brewCount) brews, the most in the last 12 months"
        case .allBrews: "so far"
        }
    }

    var symbol: String {
        switch self {
        case .brews, .allBrews: CJSymbol.Stats.brews
        case .favoriteCoffee: CJSymbol.Stats.favorite
        case .peakHour: CJSymbol.Stats.peakHour
        case .differentCoffees: CJSymbol.Stats.differentCoffees
        case .beansUsed: CJSymbol.Stats.beansUsed
        case .favoriteRoaster: CJSymbol.Coffee.roasted
        case .busiestDay: CJSymbol.Stats.busiestDay
        }
    }

    /// Names are set in another font and may need several lines.
    var isName: Bool {
        switch self {
        case .favoriteCoffee, .favoriteRoaster: true
        default: false
        }
    }

    var value: String {
        switch self {
        case .brews(let count), .differentCoffees(let count), .allBrews(let count): StatsFormat.count(count)
        case .favoriteCoffee(let name, _), .favoriteRoaster(let name, _): name
        case .peakHour(let hour): ClockHour.text(hour).unbroken
        case .beansUsed(let grams): StatsFormat.mass(grams: grams).unbroken
        case .busiestDay(let day, _): day.formatted(.dateTime.day().month(.abbreviated)).unbroken
        }
    }

    /// Without abbreviations.
    var spokenValue: String {
        switch self {
        case .beansUsed(let grams): StatsFormat.mass(grams: grams, width: .wide)
        case .busiestDay(let day, _): day.formatted(.dateTime.day().month(.wide))
        default: value
        }
    }
}

private extension String {
    /// Keeps a number and its unit on the same line.
    var unbroken: String { replacing(" ", with: "\u{00A0}") }
}


// MARK: - Previews

private extension CoffeeFactsEntry {
    static func all(_ style: FactStyle) -> [CoffeeFactsEntry] {
        let day = Calendar.current.date(from: DateComponents(year: 2026, month: 9, day: 28)) ?? .now
        let facts: [CoffeeFact] = [
            .brews(52),
            .favoriteCoffee("Apas", brewCount: 31),
            .favoriteCoffee("Ethiopia Yirgacheffe Kochere Natural", brewCount: 31),
            .peakHour(9),
            .differentCoffees(14),
            .beansUsed(grams: 9_430),
            .favoriteRoaster("Kaffeemacher", brewCount: 120),
            .busiestDay(day, brewCount: 6),
            .allBrews(1_612)
        ]
        return facts.map { CoffeeFactsEntry(date: .now, content: .fact($0, style)) }
    }

    static var messages: [CoffeeFactsEntry] {
        [CoffeeFactsEntry(date: .now, content: .tooFewBrews), CoffeeFactsEntry(date: .now, content: .appNeeded)]
    }
}

#Preview("Sentence, small", as: .systemSmall) {
    CoffeeFactsWidget()
} timeline: {
    return CoffeeFactsEntry.all(.sentence)
}

#Preview("Sentence, medium", as: .systemMedium) {
    CoffeeFactsWidget()
} timeline: {
    return CoffeeFactsEntry.all(.sentence)
}

#Preview("Value, small", as: .systemSmall) {
    CoffeeFactsWidget()
} timeline: {
    return CoffeeFactsEntry.all(.value)
}

#Preview("Value, medium", as: .systemMedium) {
    CoffeeFactsWidget()
} timeline: {
    return CoffeeFactsEntry.all(.value)
}

#Preview("Messages", as: .systemSmall) {
    CoffeeFactsWidget()
} timeline: {
    return CoffeeFactsEntry.messages
}
