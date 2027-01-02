//
//  CoffeeShelfWidget.swift
//  coffee-journey-widgets
//

import CoffeeCore
import SwiftUI
import WidgetKit


struct CoffeeShelfWidget: Widget {
    var body: some WidgetConfiguration {
        // Widgets on the Home Screen are tied to this name, so it must not change.
        StaticConfiguration(kind: "coffee-shelf", provider: CoffeeShelfProvider()) { entry in
            CoffeeShelfWidgetView(entry: entry)
                .containerBackground(for: .widget) { WidgetCornerLight() }
        }
        .configurationDisplayName("Coffee Shelf")
        .description("Which beans to use up first, and how much is left.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

nonisolated struct CoffeeShelfEntry: TimelineEntry {
    enum Content {
        /// Has at least one coffee.
        case shelf(CoffeeShelf)
        case noBeans
        /// The store can't be read until the app has been opened.
        case appNeeded
    }

    let date: Date
    let content: Content

    static var sample: CoffeeShelfEntry {
        CoffeeShelfEntry(date: .now, content: .shelf(CoffeeShelf(items: [.sumatra, .colombia, .ethiopia])))
    }
}

nonisolated struct CoffeeShelfProvider: TimelineProvider {
    private static let daysAhead = 7

    func placeholder(in context: Context) -> CoffeeShelfEntry { .sample }

    func getSnapshot(in context: Context, completion: @escaping @Sendable (CoffeeShelfEntry) -> Void) {
        let isPreview = context.isPreview
        Task { @MainActor in
            let content = Self.readContent()
            // The widget gallery shows what the widget looks like with data, even if there is none yet.
            if isPreview, case .noBeans = content { return completion(.sample) }
            if isPreview, case .appNeeded = content { return completion(.sample) }
            completion(CoffeeShelfEntry(date: .now, content: content))
        }
    }

    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<CoffeeShelfEntry>) -> Void) {
        Task { @MainActor in
            let now = Date.now
            let content = Self.readContent()
            switch content {
            case .shelf:
                // The beans get older every day, without a save that would reload the widget.
                let dates = [now] + Calendar.current.midnights(after: now, count: Self.daysAhead)
                completion(Timeline(entries: dates.map { CoffeeShelfEntry(date: $0, content: content) }, policy: .atEnd))
            case .noBeans:
                completion(Timeline(entries: [CoffeeShelfEntry(date: now, content: content)], policy: .never))
            case .appNeeded:
                completion(Timeline(entries: [CoffeeShelfEntry(date: now, content: content)], policy: .retry(after: now)))
            }
        }
    }

    @MainActor private static func readContent() -> CoffeeShelfEntry.Content {
        guard let shelf = WidgetStore.read(CoffeeShelf.init(in:)) else { return .appNeeded }
        return shelf.items.isEmpty ? .noBeans : .shelf(shelf)
    }
}


struct CoffeeShelfWidgetView: View {
    @Environment(\.widgetFamily) private var family

    let entry: CoffeeShelfEntry

    var body: some View {
        Group {
            switch entry.content {
            case .shelf(let shelf):
                switch family {
                case .systemSmall: FirstCoffee(items: shelf.items, date: entry.date)
                default: CoffeeRows(items: shelf.items, date: entry.date)
                }
            case .noBeans: WidgetMessage("No beans left. Refill or add a coffee to see it here.")
            case .appNeeded: WidgetMessage("Open Coffee Journey to see your coffees here.")
            }
        }
        // Beyond this, the text would no longer fit.
        .dynamicTypeSize(...(.xLarge))
    }
}


/// The small widget, which only has room for the coffee to use up first.
private struct FirstCoffee: View {
    let items: [CoffeeShelf.Item]
    let date: Date

    var body: some View {
        if let item = items.first {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    CoffeeBag(item: item, height: 34)
                    Spacer()
                    MoreCoffees(count: items.count - 1)
                }
                .accessibilityHidden(true)
                Spacer(minLength: 4)
                VStack(alignment: .leading, spacing: 0) {
                    CoffeeName(item: item, style: .subheadline, lines: 2)
                    Spacer(minLength: 4)
                    Supply(item: item, size: 26, layout: .oneLine)
                    BeanAge(item: item, date: date)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label(for: item))
            .widgetURL(item.url)
        }
    }

    private func label(for item: CoffeeShelf.Item) -> Text {
        let label = item.accessibilityLabel(on: date)
        let others = items.count - 1
        return others > 0 ? Text("\(label), ^[\(others) more coffee](inflect: true)") : label
    }
}


/// The medium widget, with a row for each coffee.
private struct CoffeeRows: View {
    private static let maxRows = 3

    let items: [CoffeeShelf.Item]
    let date: Date

    var body: some View {
        // The text about the missing coffees needs the place of the last row.
        let shown = items.count > Self.maxRows ? items.prefix(Self.maxRows - 1) : items[...]

        VStack(alignment: .leading, spacing: 0) {
            ForEach(shown, id: \.url) { item in
                Link(destination: item.url) {
                    row(item, isAlone: items.count == 1)
                        .frame(maxHeight: .infinity)
                        .contentShape(.rect)
                }
                .accessibilityLabel(item.accessibilityLabel(on: date, includesGrams: items.count == 1))
            }
            MoreCoffees(count: items.count - shown.count)
        }
        // Reaches into the margins, so that three rows are easy to hit on small iPhones too.
        .padding(.vertical, -6)
    }

    // A coffee that is alone has room for more.
    private func row(_ item: CoffeeShelf.Item, isAlone: Bool) -> some View {
        HStack(spacing: 12) {
            CoffeeBag(item: item, height: isAlone ? 44 : 30)
            VStack(alignment: .leading, spacing: 2) {
                CoffeeName(item: item, style: isAlone ? .title3 : .subheadline, lines: isAlone ? 2 : 1)
                if isAlone { detail(item.roaster) }
                BeanAge(item: item, date: date)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: .trailing, spacing: 2) {
                Supply(item: item, size: isAlone ? 30 : 22, layout: .twoLines)
                if isAlone, item.brewsLeft != nil { detail("\(item.grams) \(RecipeConstants.Beans.unit)") }
            }
        }
    }

    private func detail(_ text: String) -> some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(.widgetLabel)
            .lineLimit(1)
    }
}


private struct CoffeeBag: View {
    let item: CoffeeShelf.Item
    let height: CGFloat

    var body: some View {
        CoffeeBagIndicator(roast: item.roast, fill: .level(item.fractionLeft))
            .frame(width: height * 22 / 30, height: height)
    }
}


private struct CoffeeName: View {
    let item: CoffeeShelf.Item
    let style: Font.TextStyle
    let lines: Int

    var body: some View {
        Text(item.name)
            .font(.system(style, design: .serif, weight: .semibold))
            .lineLimit(lines)
            .minimumScaleFactor(0.85)
    }
}


/// How many brews the beans are enough for, or the grams if the coffee was never brewed.
private struct Supply: View {
    enum Layout {
        case oneLine
        /// The words are below the number, which leaves more room for the name next to it.
        case twoLines
    }

    let item: CoffeeShelf.Item
    let size: CGFloat
    let layout: Layout

    private var smallSize: CGFloat { max(12, size * 0.42) }

    var body: some View {
        Group {
            switch layout {
            case .oneLine:
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    amount
                    words
                }
            case .twoLines:
                VStack(alignment: .trailing, spacing: 0) {
                    amount
                    words
                }
            }
        }
        .lineLimit(1)
        .fixedSize()
    }

    private var amount: some View {
        HStack(alignment: .firstTextBaseline, spacing: 3) {
            if item.isLow {
                Image(systemName: CJSymbol.Supply.low)
                    .font(.system(size: smallSize, weight: .semibold))
                    .foregroundStyle(Color.semanticWarning)
            }
            Group {
                if let brewsLeft = item.brewsLeft {
                    // The app marks the forecast with the same sign.
                    Text("~\(brewsLeft)")
                } else {
                    Text("\(item.grams)\(Text(" \(RecipeConstants.Beans.unit)").font(wordsFont).foregroundStyle(.widgetLabel))")
                }
            }
            .font(.system(size: size, weight: .semibold, design: .rounded))
        }
    }

    // Says "left", because the number alone could also be the brews so far.
    private var words: some View {
        Text(item.brewsLeft.map { $0 == 1 ? "brew left" : "brews left" } ?? "left")
            .font(wordsFont)
            .foregroundStyle(.widgetLabel)
    }

    private var wordsFont: Font { .system(size: smallSize, weight: .medium, design: .rounded) }
}


/// The days since the roast. Nothing if the roast date is missing.
private struct BeanAge: View {
    let item: CoffeeShelf.Item
    let date: Date

    var body: some View {
        if let freshness = item.freshness(on: date) {
            HStack(spacing: 4) {
                if let symbol = freshness.symbol {
                    Image(systemName: symbol)
                        .imageScale(.small)
                        // The app fades the color in over weeks, but the first steps are too pale for a widget.
                        .foregroundStyle(freshness.phase == .fading ? .semanticNegative : freshness.color)
                }
                // Says "old", because next to the brews left it could also be the days left.
                Text("^[\(freshness.days) day](inflect: true) old")
                    .foregroundStyle(.widgetLabel)
            }
            .font(.caption)
            .lineLimit(1)
        }
    }
}


private struct MoreCoffees: View {
    let count: Int

    var body: some View {
        if count > 0 {
            Text("+\(count) more")
                .font(.caption)
                .foregroundStyle(.widgetLabel)
        }
    }
}


private extension CoffeeShelf.Item {
    var url: URL { AppLink.coffee(roaster: roaster, name: name).url }

    var isLow: Bool { SupplyLevel.isLow(fractionLeft) }

    var grams: String { amountLeft.formatted(Self.gramsFormat) }

    var spokenGrams: String {
        Measurement(value: amountLeft, unit: UnitMass.grams)
            .formatted(.measurement(width: .wide, usage: .asProvided, numberFormatStyle: Self.gramsFormat))
    }

    private static var gramsFormat: FloatingPointFormatStyle<Double> { .number.precision(.fractionLength(0...1)) }

    /// WidgetKit draws the entries in advance, so the age counts to the date of the entry.
    func freshness(on date: Date) -> BeanFreshness? {
        roastDate.map { BeanFreshness(roastDate: $0, now: date) }
    }

    /// A coffee that was never brewed always has its grams.
    func accessibilityLabel(on date: Date, includesGrams: Bool = false) -> Text {
        var parts = [Text(name), Text(roaster)]
        if let brewsLeft {
            parts.append(Text("about ^[\(brewsLeft) brew](inflect: true) left"))
            if includesGrams { parts.append(Text(spokenGrams)) }
        } else {
            parts.append(Text("\(spokenGrams) left"))
        }
        if isLow { parts.append(Text("running low")) }
        if let freshness = freshness(on: date) {
            parts.append(Text("roasted ^[\(freshness.days) day](inflect: true) ago"))
            if let phase = freshness.spokenPhase { parts.append(Text(phase)) }
        }
        return parts.dropFirst().reduce(parts[0]) { Text("\($0), \($1)") }
    }
}


private extension BeanFreshness {
    /// What the symbol says. `nil` for the phase without one.
    var spokenPhase: LocalizedStringKey? {
        switch phase {
        case .resting: "still resting"
        case .peak: "at their peak"
        case .good: nil
        case .fading: "past their best"
        case .stale: "stale"
        }
    }
}


private extension CoffeeShelf.Item {
    nonisolated static func sample(_ name: String, roaster: String, roast: RoastCategory, daysOffRoast: Int?,
                                   amountLeft: Double, fractionLeft: Double, brewsLeft: Int?) -> CoffeeShelf.Item {
        CoffeeShelf.Item(
            roaster: roaster, name: name, roast: roast,
            roastDate: daysOffRoast.flatMap { Calendar.current.date(byAdding: .day, value: -$0, to: .now) },
            amountLeft: amountLeft, fractionLeft: fractionLeft, brewsLeft: brewsLeft
        )
    }

    nonisolated static var sumatra: CoffeeShelf.Item {
        sample("Sumatra Mandheling", roaster: "Harbor Roasters", roast: .dark, daysOffRoast: 68,
               amountLeft: 55, fractionLeft: 0.14, brewsLeft: 3)
    }
    nonisolated static var colombia: CoffeeShelf.Item {
        sample("Colombia Huila", roaster: "Northside Coffee", roast: .medium, daysOffRoast: 41,
               amountLeft: 120, fractionLeft: 0.48, brewsLeft: 6)
    }
    nonisolated static var ethiopia: CoffeeShelf.Item {
        sample("Ethiopia Yirgacheffe", roaster: "Northside Coffee", roast: .light, daysOffRoast: 14,
               amountLeft: 210, fractionLeft: 0.84, brewsLeft: 11)
    }
}

private extension CoffeeShelfEntry {
    nonisolated static func shelf(_ items: CoffeeShelf.Item..., daysFromNow days: Int = 0) -> CoffeeShelfEntry {
        CoffeeShelfEntry(date: Calendar.current.date(byAdding: .day, value: days, to: .now) ?? .now,
                         content: .shelf(CoffeeShelf(items: items)))
    }

    nonisolated static var neverBrewed: CoffeeShelfEntry {
        .shelf(.sample("Kenya Nyeri AA", roaster: "Harbor Roasters", roast: .light, daysOffRoast: 1,
                       amountLeft: 250, fractionLeft: 1, brewsLeft: nil))
    }
    nonisolated static var noRoastDate: CoffeeShelfEntry {
        .shelf(.sample("Brazil Santos", roaster: "Harbor Roasters", roast: .medium, daysOffRoast: nil,
                       amountLeft: 20, fractionLeft: 0.08, brewsLeft: 1), .ethiopia)
    }
    nonisolated static var longName: CoffeeShelfEntry {
        .shelf(.sample("Colombia Huila Pink Bourbon Anaerobic Natural", roaster: "Northside Coffee", roast: .medium,
                       daysOffRoast: 128, amountLeft: 1000, fractionLeft: 0.1, brewsLeft: 55), .colombia, .ethiopia)
    }
    nonisolated static var five: CoffeeShelfEntry {
        .shelf(.sumatra, .colombia, .ethiopia,
               .sample("Kenya Nyeri AA", roaster: "Harbor Roasters", roast: .light, daysOffRoast: 5,
                       amountLeft: 250, fractionLeft: 1, brewsLeft: nil),
               .sample("Brazil Santos", roaster: "Harbor Roasters", roast: .medium, daysOffRoast: nil,
                       amountLeft: 90, fractionLeft: 0.36, brewsLeft: 5))
    }
}

#Preview("Small", as: .systemSmall) {
    CoffeeShelfWidget()
} timeline: {
    CoffeeShelfEntry.shelf(.ethiopia)
    CoffeeShelfEntry.sample
    CoffeeShelfEntry.longName
    CoffeeShelfEntry.neverBrewed
    CoffeeShelfEntry.noRoastDate
    CoffeeShelfEntry(date: .now, content: .noBeans)
    CoffeeShelfEntry(date: .now, content: .appNeeded)
}

#Preview("Medium", as: .systemMedium) {
    CoffeeShelfWidget()
} timeline: {
    CoffeeShelfEntry.shelf(.ethiopia)
    CoffeeShelfEntry.shelf(.ethiopia, .colombia)
    CoffeeShelfEntry.sample
    CoffeeShelfEntry.five
    CoffeeShelfEntry.longName
    CoffeeShelfEntry.neverBrewed
    CoffeeShelfEntry.noRoastDate
    CoffeeShelfEntry(date: .now, content: .noBeans)
    CoffeeShelfEntry(date: .now, content: .appNeeded)
}

#Preview("A week later", as: .systemMedium) {
    CoffeeShelfWidget()
} timeline: {
    CoffeeShelfEntry.shelf(.sumatra, .colombia, .ethiopia, daysFromNow: 7)
}
