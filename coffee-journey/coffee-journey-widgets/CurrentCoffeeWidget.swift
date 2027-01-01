//
//  CurrentCoffeeWidget.swift
//  coffee-journey-widgets
//

import CoffeeCore
import OSLog
import SwiftData
import SwiftUI
import WidgetKit


struct CurrentCoffeeWidget: Widget {
    var body: some WidgetConfiguration {
        // Widgets on the Home Screen are tied to this name, so it must not change.
        StaticConfiguration(kind: "current-coffee", provider: CurrentCoffeeProvider()) { entry in
            CurrentCoffeeWidgetView(entry: entry)
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("Current Coffee")
        .description("The coffee you brewed last and how much of it is left.")
        .supportedFamilies([.systemSmall])
    }
}

nonisolated struct CurrentCoffeeEntry: TimelineEntry {
    enum Content {
        case coffee(CurrentCoffee)
        case nothingBrewed
        /// The store can't be read until the app has been opened.
        case appNeeded
    }

    let date: Date
    let content: Content

    static let sample = CurrentCoffeeEntry(
        date: .now,
        content: .coffee(CurrentCoffee(
            name: "Ethiopia Yirgacheffe",
            amountLeft: 180,
            brewsLeft: 9,
            roastDate: Calendar.current.date(byAdding: .day, value: -12, to: .now)
        ))
    )
}

nonisolated struct CurrentCoffeeProvider: TimelineProvider {
    func placeholder(in context: Context) -> CurrentCoffeeEntry { .sample }

    func getSnapshot(in context: Context, completion: @escaping @Sendable (CurrentCoffeeEntry) -> Void) {
        // The widget gallery shows what the widget looks like with data.
        guard !context.isPreview else { return completion(.sample) }
        Task { @MainActor in completion(Self.currentEntry()) }
    }

    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<CurrentCoffeeEntry>) -> Void) {
        Task { @MainActor in
            let entry = Self.currentEntry()
            // The app reloads the widget after every change. Only the days off roast change by themselves.
            let midnight = Calendar.current.startOfDay(for: entry.date)
            let nextDay = Calendar.current.date(byAdding: .day, value: 1, to: midnight) ?? .distantFuture
            completion(Timeline(entries: [entry], policy: .after(nextDay)))
        }
    }

    @MainActor private static func currentEntry() -> CurrentCoffeeEntry {
        CurrentCoffeeEntry(date: .now, content: readContent())
    }

    // Opens the store every time, so that it isn't kept open while the app migrates it.
    @MainActor private static func readContent() -> CurrentCoffeeEntry.Content {
        guard let container = ContainerFactory.openForReading() else { return .appNeeded }
        do {
            return try CurrentCoffee(in: ModelContext(container)).map { .coffee($0) } ?? .nothingBrewed
        } catch {
            Logger(subsystem: Bundle.main.bundleIdentifier ?? "coffee-journey", category: "Widgets")
                .error("Could not read the current coffee: \(String(reflecting: error), privacy: .public)")
            return .appNeeded
        }
    }
}

struct CurrentCoffeeWidgetView: View {
    let entry: CurrentCoffeeEntry

    var body: some View {
        switch entry.content {
        case .coffee(let coffee): details(of: coffee)
        case .nothingBrewed: message("Brew a coffee to see it here.")
        case .appNeeded: message("Open Coffee Journey to see your coffee here.")
        }
    }

    private func details(of coffee: CurrentCoffee) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(coffee.name)
                .font(.headline)
                .fontDesign(.serif)

            Spacer(minLength: 0)

            if let brewsLeft = coffee.brewsLeft {
                Text("~^[\(brewsLeft) brew](inflect: true)")
                    .font(.title2)
                    .fontWeight(.semibold)
            }

            Group {
                Text(Measurement(value: coffee.amountLeft, unit: UnitMass.grams),
                     format: .measurement(width: .abbreviated, usage: .asProvided))
                if let roastDate = coffee.roastDate {
                    Text("^[\(BeanFreshness(roastDate: roastDate, now: entry.date).days) day](inflect: true) off roast")
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func message(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview(as: .systemSmall) {
    CurrentCoffeeWidget()
} timeline: {
    CurrentCoffeeEntry.sample
    CurrentCoffeeEntry(date: .now, content: .coffee(CurrentCoffee(
        name: "Colombia Huila Pink Bourbon Natural", amountLeft: 18.4, brewsLeft: 1, roastDate: .now
    )))
    CurrentCoffeeEntry(date: .now, content: .nothingBrewed)
    CurrentCoffeeEntry(date: .now, content: .appNeeded)
}
