//
//  MachineCareWidget.swift
//  coffee-journey-widgets
//

import CoffeeCore
import SwiftUI
import WidgetKit


struct MachineCareWidget: Widget {
    var body: some WidgetConfiguration {
        // Widgets on the Home Screen are tied to this name, so it must not change.
        AppIntentConfiguration(kind: "machine-care", intent: MachineCareConfiguration.self,
                               provider: MachineCareProvider()) { entry in
            MachineCareWidgetView(entry: entry)
                .containerBackground(for: .widget) { WidgetCornerLight() }
        }
        .configurationDisplayName("Machine Care")
        .description("How much you used your equipment since its last maintenance.")
        .supportedFamilies([.systemSmall])
    }
}

nonisolated struct MachineCareEntry: TimelineEntry {
    enum Content {
        case equipment(MachineCare.Item)
        case noEquipment
        /// The chosen equipment was deleted or renamed.
        case notFound
        /// The store can't be read until the app has been opened.
        case appNeeded
    }

    let date: Date
    let content: Content
    var prefersTotal = false

    static var sample: MachineCareEntry {
        MachineCareEntry(date: .now, content: .equipment(.grinder))
    }
}

struct MachineCareProvider: AppIntentTimelineProvider {
    private static let daysAhead = 7

    func placeholder(in context: Context) -> MachineCareEntry { .sample }

    func snapshot(for configuration: MachineCareConfiguration, in context: Context) async -> MachineCareEntry {
        let content = content(for: configuration)
        // The widget gallery shows what the widget looks like with data, even if there is none yet.
        if context.isPreview {
            guard case .equipment = content else { return .sample }
        }
        return MachineCareEntry(date: .now, content: content, prefersTotal: configuration.number == .totalUses)
    }

    func timeline(for configuration: MachineCareConfiguration, in context: Context) async -> Timeline<MachineCareEntry> {
        let now = Date.now
        let content = content(for: configuration)
        switch content {
        case .equipment:
            // The days since the maintenance change without a save that would reload the widget.
            let dates = [now] + Calendar.current.midnights(after: now, count: Self.daysAhead)
            let prefersTotal = configuration.number == .totalUses
            return Timeline(entries: dates.map { MachineCareEntry(date: $0, content: content, prefersTotal: prefersTotal) },
                            policy: .atEnd)
        case .noEquipment, .notFound:
            return Timeline(entries: [MachineCareEntry(date: now, content: content)], policy: .never)
        case .appNeeded:
            return Timeline(entries: [MachineCareEntry(date: now, content: content)], policy: .retry(after: now))
        }
    }

    private func content(for configuration: MachineCareConfiguration) -> MachineCareEntry.Content {
        guard let machineCare = WidgetStore.read(MachineCare.init(in:)) else { return .appNeeded }
        guard let suggestion = machineCare.suggestion else { return .noEquipment }
        guard let chosen = configuration.equipment else { return .equipment(suggestion) }
        return machineCare.item(named: chosen.id).map { .equipment($0) } ?? .notFound
    }
}


struct MachineCareWidgetView: View {
    let entry: MachineCareEntry

    var body: some View {
        Group {
            switch entry.content {
            case .equipment(let item):
                EquipmentCare(item: item, count: item.count(prefersTotal: entry.prefersTotal, on: entry.date), date: entry.date)
            case .noEquipment: WidgetMessage("Add your equipment in the app to see it here.")
            case .notFound: WidgetMessage("Equipment not found. Touch and hold to edit this widget.")
            case .appNeeded: WidgetMessage("Open Coffee Journey to see your equipment here.")
            }
        }
        // Beyond this, the text would no longer fit.
        .dynamicTypeSize(...(.xLarge))
    }
}


/// One large number with what it counts, like the top of the equipment page.
private struct EquipmentCare: View {
    let item: MachineCare.Item
    let count: MachineCare.Count?
    let date: Date

    var body: some View {
        VStack(spacing: 0) {
            WidgetName(name: item.name, style: .subheadline, lines: 1)
            Spacer(minLength: 4)
            if let count {
                Text(count.value, format: .number)
                    .font(.widgetValue(size: 48))
                    .minimumScaleFactor(0.5)
                label(Text(count.meaning))
            } else {
                Image(systemName: item.type.symbol)
                    .font(.largeTitle)
                    .foregroundStyle(Color(.accent))
            }
            Spacer(minLength: 4)
            label(Text("\(Image(systemName: CJSymbol.Equipment.maintenance)) \(item.lastMaintenance(on: date, month: .abbreviated) ?? "Never maintained")"))
                .imageScale(.small)
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .widgetURL(AppLink.equipment(name: item.name).url)
    }

    private func label(_ text: Text) -> some View {
        text
            .font(.caption)
            .foregroundStyle(.widgetLabel)
            .minimumScaleFactor(0.8)
    }

    private var accessibilityLabel: Text {
        var label = Text(item.name)
        if let count { label = Text("\(label), \(count.value) \(Text(count.meaning))") }
        if let lastMaintenance = item.lastMaintenance(on: date, month: .wide) {
            return Text("\(label), last maintenance on \(lastMaintenance)")
        }
        return Text("\(label), never maintained")
    }
}


private extension MachineCare.Count {
    var value: Int {
        switch self {
        case .usesSinceMaintenance(let value), .usesSoFar(let value), .totalUses(let value), .daysSinceMaintenance(let value): value
        }
    }

    /// The words below the number.
    var meaning: LocalizedStringKey {
        switch self {
        case .usesSinceMaintenance(let uses): uses == 1 ? "use since maintenance" : "uses since maintenance"
        case .usesSoFar(let uses): uses == 1 ? "use so far" : "uses so far"
        case .totalUses(let uses): uses == 1 ? "total use" : "total uses"
        case .daysSinceMaintenance(let days): days == 1 ? "day since maintenance" : "days since maintenance"
        }
    }
}


private extension MachineCare.Item {
    /// `nil` if it was never maintained.
    func lastMaintenance(on date: Date, month: Date.FormatStyle.Symbol.Month) -> String? {
        let format = Date.FormatStyle.dateTime.day().month(month)
        return lastMaintenance?.formatted(lastMaintenanceNeedsYear(on: date) ? format.year() : format)
    }
}


private extension MachineCare.Item {
    nonisolated static func sample(_ name: String, _ type: EquipmentType, uses: Int? = nil, totalUses: Int? = nil,
                                   daysAgo: Int?) -> MachineCare.Item {
        MachineCare.Item(
            name: name, brand: "", type: type, usesSinceMaintenance: uses, totalUses: totalUses,
            lastMaintenance: daysAgo.flatMap { Calendar.current.date(byAdding: .day, value: -$0, to: .now) }
        )
    }

    nonisolated static var grinder: MachineCare.Item { sample("C40", .grinder, uses: 42, totalUses: 318, daysAgo: 23) }
    nonisolated static var kettle: MachineCare.Item { sample("Stagg EKG", .kettle, daysAgo: 37) }
    nonisolated static var justMaintained: MachineCare.Item { sample("Robot", .machine, uses: 0, totalUses: 1318, daysAgo: 0) }
    nonisolated static var neverMaintained: MachineCare.Item { sample("LAGOM Casa", .grinder, uses: 1, totalUses: 1, daysAgo: nil) }
    nonisolated static var neverMaintainedFrother: MachineCare.Item { sample("NanoFoamer", .milkFrother, daysAgo: nil) }
    nonisolated static var longName: MachineCare.Item {
        sample("Linea Micra with Flow Control", .machine, uses: 11204, totalUses: 14812, daysAgo: 410)
    }
}

private extension MachineCareEntry {
    nonisolated static func equipment(_ item: MachineCare.Item, prefersTotal: Bool = false, daysFromNow days: Int = 0) -> MachineCareEntry {
        MachineCareEntry(date: Calendar.current.date(byAdding: .day, value: days, to: .now) ?? .now,
                         content: .equipment(item), prefersTotal: prefersTotal)
    }
}

#Preview("Small", as: .systemSmall) {
    MachineCareWidget()
} timeline: {
    MachineCareEntry.sample
    MachineCareEntry.equipment(.grinder, prefersTotal: true)
    MachineCareEntry.equipment(.kettle)
    MachineCareEntry.equipment(.justMaintained)
    MachineCareEntry.equipment(.neverMaintained)
    MachineCareEntry.equipment(.neverMaintainedFrother)
    MachineCareEntry.equipment(.longName)
    MachineCareEntry(date: .now, content: .noEquipment)
    MachineCareEntry(date: .now, content: .notFound)
    MachineCareEntry(date: .now, content: .appNeeded)
}

#Preview("A week later", as: .systemSmall) {
    MachineCareWidget()
} timeline: {
    MachineCareEntry.equipment(.kettle, daysFromNow: 7)
}
