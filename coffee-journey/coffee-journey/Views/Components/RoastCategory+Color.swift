//
//  RoastCategory+Color.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 19.12.26.
//

import CoffeeCore
import SwiftUI

extension RoastCategory {
    var color: Color {
        switch self {
        case .light: .roastLight
        case .medium: .roastMedium
        case .dark: .roastDark
        }
    }
}
