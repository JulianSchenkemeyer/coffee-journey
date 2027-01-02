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
        .description("When you last took care of your equipment.")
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

    static var sample: MachineCareEntry {
        MachineCareEntry(date: .now, content: .equipment(MachineCare.Item(
            name: "C40", brand: "Comandante", type: .grinder, usesSinceMaintenance: 42, totalUses: 318,
            lastMaintenance: Calendar.current.date(byAdding: .day, value: -23, to: .now)
        )))
    }
}

struct MachineCareProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> MachineCareEntry { .sample }

    func snapshot(for configuration: MachineCareConfiguration, in context: Context) async -> MachineCareEntry {
        let content = content(for: configuration)
        // The widget gallery shows what the widget looks like with data, even if there is none yet.
        if context.isPreview {
            guard case .equipment = content else { return .sample }
        }
        return MachineCareEntry(date: .now, content: content)
    }

    func timeline(for configuration: MachineCareConfiguration, in context: Context) async -> Timeline<MachineCareEntry> {
        let entry = MachineCareEntry(date: .now, content: content(for: configuration))
        guard case .appNeeded = entry.content else { return Timeline(entries: [entry], policy: .never) }
        return Timeline(entries: [entry], policy: .retry(after: entry.date))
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
        switch entry.content {
        case .equipment(let item): details(item)
        case .noEquipment: WidgetMessage("Add your equipment in the app to see it here.")
        case .notFound: WidgetMessage("Equipment not found. Touch and hold to edit this widget.")
        case .appNeeded: WidgetMessage("Open Coffee Journey to see your equipment here.")
        }
    }

    private func details(_ item: MachineCare.Item) -> some View {
        VStack(alignment: .leading) {
            Text(item.name)
                .font(.headline)
            if let uses = item.usesSinceMaintenance {
                Text("^[\(uses) use](inflect: true)")
            }
            if let days = item.daysSinceMaintenance(on: entry.date) {
                Text("^[\(days) day](inflect: true)")
            } else {
                Text("Never maintained")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}


#Preview("Small", as: .systemSmall) {
    MachineCareWidget()
} timeline: {
    MachineCareEntry.sample
    MachineCareEntry(date: .now, content: .noEquipment)
    MachineCareEntry(date: .now, content: .notFound)
    MachineCareEntry(date: .now, content: .appNeeded)
}
