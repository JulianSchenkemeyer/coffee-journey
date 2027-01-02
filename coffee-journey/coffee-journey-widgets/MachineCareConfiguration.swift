//
//  MachineCareConfiguration.swift
//  coffee-journey-widgets
//

import AppIntents
import CoffeeCore


/// What can be set when editing the Machine Care widget.
///
/// Widgets on the Home Screen store the names of this type, its parameters, the entity and
/// the cases of `ShownNumber`, so they must not change.
struct MachineCareConfiguration: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Machine Care"
    static let description = IntentDescription("Shows the last maintenance of your equipment.")
    /// Only configures the widget, so Shortcuts and Siri shouldn't offer it.
    static let isDiscoverable = false

    /// `nil` until something is chosen.
    @Parameter(title: "Equipment")
    var equipment: EquipmentEntity?

    /// Changes nothing for equipment whose uses aren't counted.
    @Parameter(title: "Show", default: .sinceMaintenance)
    var number: ShownNumber
}

enum ShownNumber: String, AppEnum {
    case sinceMaintenance
    case totalUses

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Number"
    static let caseDisplayRepresentations: [ShownNumber: DisplayRepresentation] = [
        .sinceMaintenance: "Since maintenance",
        .totalUses: "Total uses"
    ]
}

/// A piece of equipment in the list to choose from.
struct EquipmentEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Equipment"
    static let defaultQuery = EquipmentQuery()

    /// The name of the equipment, until it has an identifier of its own.
    let id: String
    private let detail: String
    private let symbol: String?

    /// `item` is `nil` if there is no equipment with this name.
    @MainActor init(name: String, item: MachineCare.Item?) {
        id = name
        symbol = item?.type.symbol
        detail = item.map { [$0.type.description.capitalized, $0.brand].filter { !$0.isEmpty }.joined(separator: " · ") } ?? "Not found"
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(id)", subtitle: "\(detail)", image: symbol.map { .init(systemName: $0) })
    }
}

struct EquipmentQuery: EntityQuery {
    /// Returns an entity for every name, also for deleted and renamed equipment. iOS would drop the
    /// choice otherwise, and the widget couldn't tell it from one where nothing was chosen yet.
    @MainActor func entities(for names: [String]) async throws -> [EquipmentEntity] {
        let machineCare = WidgetStore.read(MachineCare.init(in:))
        return names.map { EquipmentEntity(name: $0, item: machineCare?.item(named: $0)) }
    }

    @MainActor func suggestedEntities() async throws -> [EquipmentEntity] {
        (WidgetStore.read(MachineCare.init(in:))?.choices ?? []).map { EquipmentEntity(name: $0.name, item: $0) }
    }
}
