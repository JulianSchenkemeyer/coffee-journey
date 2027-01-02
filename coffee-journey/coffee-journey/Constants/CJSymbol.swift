//
//  CJSymbol.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 15.03.26.
//

enum CJSymbol {
    enum Navigation {
        static let brewHistory = "square.stack.fill"
        static let coffee = "cup.and.heat.waves"
        static let equipment = "wrench.and.screwdriver"
        static let stats = "chart.bar.xaxis"
    }
    
    enum Action {
        static let add = "plus"
        static let edit = "pencil"
        static let calibrate = "target"
        static let recalibrate = "gearshape.arrow.trianglehead.2.clockwise.rotate.90"
        static let refill = "arrow.trianglehead.clockwise"
        static let brew = "cup.and.heat.waves.fill"
        static let clear = "clear"
        static let delete = "trash"
        static let retry = "arrow.clockwise"
        static let export = "square.and.arrow.up"
    }

    enum Problem {
        static let storeUnavailable = "externaldrive.badge.exclamationmark"
    }
    
    enum Coffee {
        static let roasted = "flame.fill"
        static let refilled = "arrow.trianglehead.clockwise"
        static let brew = "cup.and.heat.waves.fill"
        static let rating = "star.fill"
    }

    enum Freshness {
        static let resting = "moon.zzz.fill"
        static let peak = "sparkles"
        static let fading = "hourglass.bottomhalf.filled"
        static let stale = "exclamationmark.circle.fill"
    }

    enum Supply {
        static let low = "arrow.down.circle.fill"
    }
    
    enum BrewParameter {
        static let coffee = "scalemass.fill"
        static let grind = "dial.high.fill"
        static let temperature = "thermometer.medium"
        static let time = "timer"
        static let output = "drop.fill"
        static let ratio = "divide"
        static let flowRate = "waveform.path"
    }
    
    enum Stats {
        static let brews = "cup.and.heat.waves.fill"
        static let brewsPerDay = "calendar"
        static let beansUsed = "scalemass.fill"
        static let averageDose = "scalemass"
        static let thumbsUp = "hand.thumbsup.fill"
        static let ratio = "divide"
        static let favorite = "heart.fill"
        static let peakHour = "clock.fill"
        static let differentCoffees = "square.grid.2x2.fill"
        static let busiestDay = "calendar"
    }

    enum Equipment {
        static let type = "tag.fill"
        static let brand = "building.2.fill"
        static let uses = "cup.and.heat.waves.fill"
        static let maintenance = "wrench.fill"
        static let addMaintenance = "pencil.and.list.clipboard" //"text.pad.header.badge.plus"
        static let maintenanceInstance = "list.bullet.clipboard"
    }

    enum EquipmentType {
        static let machine = "cup.and.saucer.fill"
        static let grinder = "dial.medium.fill"
        static let kettle = "drop.fill"
        static let milkFrother = "cloud.fill"
    }
}
