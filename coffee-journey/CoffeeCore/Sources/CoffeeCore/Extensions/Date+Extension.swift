//
//  Date+Extension.swift
//  coffee-journey
//
//  Created by Julian Schenkemeyer on 07.12.25.
//
import Foundation


extension Date {
    public static var oneYearAgo: Date { Calendar.current.date(byAdding: .year, value: -1, to: Date())! }
    
    public static var oneWeekAgo: Date { Calendar.current.date(byAdding: .day, value: -7, to: Date())! }
    
    public static var twoWeeksAgo: Date { Calendar.current.date(byAdding: .day, value: -14, to: Date())! }
}
