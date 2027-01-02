//
//  CoffeeJourneyWidgets.swift
//  coffee-journey-widgets
//

import SwiftUI
import WidgetKit


@main
struct CoffeeJourneyWidgets: WidgetBundle {
    var body: some Widget {
        NextBrewWidget()
        CoffeeShelfWidget()
        MachineCareWidget()
        CoffeeFactsWidget()
    }
}
