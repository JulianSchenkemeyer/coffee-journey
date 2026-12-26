//
//  Date+Extension.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 07.12.25.
//
import Foundation


extension Date {
    static var oneYearAgo: Date { Calendar.current.date(byAdding: .year, value: -1, to: Date())! }
    
    static var oneWeekAgo: Date { Calendar.current.date(byAdding: .day, value: -7, to: Date())! }
    
    static var twoWeeksAgo: Date { Calendar.current.date(byAdding: .day, value: -14, to: Date())! }
}
