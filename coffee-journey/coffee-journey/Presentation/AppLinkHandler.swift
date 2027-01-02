//
//  AppLinkHandler.swift
//  coffee-journey
//

import CoffeeCore
import SwiftData
import SwiftUI


extension SheetCoordinator {
    /// Opens the screen a link leads to. Does nothing if a sheet is open, because replacing it would
    /// discard what was typed. An open brew form would even keep its values for the new coffee.
    func open(_ link: AppLink, in context: ModelContext) throws {
        guard activeSheet == nil else { return }

        switch link {
        case .nextBrew:
            guard let coffee = try NextBrew.coffee(in: context) else { return }
            present(.brew(coffee, nil))
        }
    }
}


private struct AppLinkHandler: ViewModifier {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.sheetCoordinator) private var sheetCoordinator
    @Environment(\.alertCoordinator) private var alertCoordinator

    func body(content: Content) -> some View {
        content.onOpenURL { url in
            guard let link = AppLink(url) else { return }
            do {
                try sheetCoordinator.open(link, in: modelContext)
            } catch {
                alertCoordinator.show(error)
            }
        }
    }
}

extension View {
    /// Opens the links of widgets. Has to be inside an `AlertCoordinatorView`, which shows the errors.
    func handlesAppLinks() -> some View {
        modifier(AppLinkHandler())
    }
}
