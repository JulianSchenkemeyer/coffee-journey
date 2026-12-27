//
//  EquipmentDraft.swift
//  coffee-journey
//
import Foundation


/// The values of the equipment form while they are being edited.
public struct EquipmentDraft {
    public var name: String
    public var brand: String
    public var type: EquipmentType
    public var notes: String

    // Only asked for when the type is a grinder.
    public var isStepless: Bool {
        // The stepped display hides decimals, so a leftover one would be saved unseen.
        didSet { if !isStepless { startingPoint = startingPoint.rounded() } }
    }
    public var startingPoint: Double

    public init(
        name: String = "",
        brand: String = "",
        type: EquipmentType = EquipmentType.machine,
        notes: String = "",
        isStepless: Bool = false,
        startingPoint: Double = RecipeConstants.GrindSetting.defaultValue
    ) {
        self.name = name
        self.brand = brand
        self.type = type
        self.notes = notes
        self.isStepless = isStepless
        self.startingPoint = startingPoint
    }

    /// Whether the required fields are filled in.
    public var isComplete: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Always contains the grinder options. The use cases drop them if the type is not a grinder.
    public var request: EquipmentRequest {
        EquipmentRequest(name: name, brand: brand, type: type, notes: notes,
                         grinderOptions: GrinderOptions(isStepless: isStepless, startingPoint: startingPoint))
    }
}

extension EquipmentDraft {
    public init(equipment: Equipment) {
        self.init(name: equipment.name, brand: equipment.brand, type: equipment.type, notes: equipment.notes,
                  isStepless: equipment.isStepless, startingPoint: equipment.startingGrindSetting)
    }
}
