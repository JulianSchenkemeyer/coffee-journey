//
//  AppLinkHandler.swift
//  coffee-journey
//

import CoffeeCore
import SwiftData
import SwiftUI


/// Opens the screen a link leads to.
struct AppLinkOpener {
    let sheetCoordinator: SheetCoordinator
    let tabCoordinator: TabCoordinator
    let context: ModelContext
    /// Alerts to delete something belong to their page, so no coordinator knows about them.
    var isAlertOpen = false

    /// Does nothing if that would discard something typed. An open brew form would even keep its values
    /// for the new coffee.
    func open(_ link: AppLink) throws {
        guard sheetCoordinator.activeSheet == nil else { return }

        switch link {
        case .nextBrew:
            guard let coffee = try NextBrew.coffee(in: context) else { return }
            sheetCoordinator.present(.brew(coffee, nil))
        case .coffee(let roaster, let name):
            let router = tabCoordinator.coffeeRouter
            // The alert would stay open and seem to belong to the new page.
            guard !isAlertOpen, !router.isEditing, let coffee = try coffee(roaster: roaster, name: name) else { return }
            router.path = []
            router.selection = .coffeeDetails(coffee)
            tabCoordinator.selectedTab = .coffee
        }
    }

    private func coffee(roaster: String, name: String) throws -> Coffee? {
        var descriptor = FetchDescriptor<Coffee>(predicate: #Predicate { $0.roaster == roaster && $0.name == name })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }
}


private struct AppLinkHandler: ViewModifier {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.sheetCoordinator) private var sheetCoordinator
    @Environment(\.alertCoordinator) private var alertCoordinator

    let tabCoordinator: TabCoordinator

    func body(content: Content) -> some View {
        content.onOpenURL { url in
            guard let link = AppLink(url) else { return }
            let opener = AppLinkOpener(sheetCoordinator: sheetCoordinator, tabCoordinator: tabCoordinator,
                                       context: modelContext, isAlertOpen: isAlertOpen)
            do {
                try opener.open(link)
            } catch {
                alertCoordinator.show(error)
            }
        }
    }

    // SwiftUI shows its alerts with UIKit, and has no way to ask whether one is open.
    private var isAlertOpen: Bool {
        UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow?.rootViewController?.presentedViewController }
            .contains { $0 is UIAlertController }
    }
}

extension View {
    /// Opens the links of widgets. Has to be inside an `AlertCoordinatorView`, which shows the errors.
    func handlesAppLinks(tabCoordinator: TabCoordinator) -> some View {
        modifier(AppLinkHandler(tabCoordinator: tabCoordinator))
    }
}
