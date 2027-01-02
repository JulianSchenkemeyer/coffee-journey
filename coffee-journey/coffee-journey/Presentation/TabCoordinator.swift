//
//  TabCoordinator.swift
//  coffee-journey
//

import SwiftUI


/// Holds the selected tab and the navigation state of each tab, so that code outside of a tab can
/// open one of its pages.
@Observable class TabCoordinator {
    enum AppTab {
        case coffee, equipment, stats
    }

    var selectedTab = AppTab.coffee

    // Separate routers keep the navigation state of the tabs apart. Stats only displays numbers, so it needs none.
    let coffeeRouter = Router()
    let equipmentRouter = Router()
}
