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

    @MainActor init(_ item: MachineCare.Item) {
        id = item.name
        symbol = item.type.symbol
        detail = [item.type.description.capitalized, item.brand].filter { !$0.isEmpty }.joined(separator: " · ")
    }

    @MainActor init(_ choice: MachineCare.StoredChoice) {
        switch choice.status {
        case .found(let item):
            self.init(item)
        case .notFound:
            self.init(id: choice.name, detail: "Not found", symbol: nil)
        case .unknown:
            self.init(id: choice.name, detail: "Open Coffee Journey first", symbol: nil)
        }
    }

    private init(id: String, detail: String, symbol: String?) {
        self.id = id
        self.detail = detail
        self.symbol = symbol
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(id)", subtitle: "\(detail)", image: symbol.map { .init(systemName: $0) })
    }
}

struct EquipmentQuery: EntityQuery {
    /// Must return an entity for every name, see `MachineCare.storedChoices(named:in:)`.
    @MainActor func entities(for names: [String]) async throws -> [EquipmentEntity] {
        MachineCare.storedChoices(named: names, in: WidgetStore.read(MachineCare.init(in:))).map(EquipmentEntity.init)
    }

    @MainActor func suggestedEntities() async throws -> [EquipmentEntity] {
        (WidgetStore.read(MachineCare.init(in:))?.choices ?? []).map(EquipmentEntity.init)
    }
}
