//
//  CoffeeFactsConfiguration.swift
//  coffee-journey-widgets
//

import AppIntents


/// What can be set when editing the Coffee Facts widget.
///
/// Widgets on the Home Screen store the names of this type, its parameter and the cases of
/// `FactStyle`, so they must not change.
struct CoffeeFactsConfiguration: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Coffee Facts"
    static let description = IntentDescription("Choose how the facts are shown.")
    /// Only configures the widget, so Shortcuts and Siri shouldn't offer it.
    static let isDiscoverable = false

    @Parameter(title: "Style", default: .sentence)
    var style: FactStyle
}

enum FactStyle: String, AppEnum {
    case sentence
    case value

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Style"
    static let caseDisplayRepresentations: [FactStyle: DisplayRepresentation] = [
        .sentence: "Sentence",
        .value: "Large value"
    ]
}
