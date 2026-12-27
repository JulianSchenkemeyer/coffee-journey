//
//  DialingInProgress+PreviewMocks.swift
//  coffee-journey
//

import CoffeeCore
import Foundation


extension DialingInProgress {
    // Brews one day apart, oldest first. A refill is placed the evening before `refillBefore`.
    public static func previewProgress(tastes: [Int], clarities: [Int?]? = nil, refillBefore: Int? = nil) -> DialingInProgress {
        let count = tastes.count
        let brews = tastes.enumerated().map { index, taste in
            // Clean when no clarities are given; nil entries stay nil.
            let clarity: Int? = clarities.map { $0[index] } ?? 3
            let isGood = (2...4).contains(taste) && (clarity.map { (2...4).contains($0) } ?? true)
            return Brew(date: DateHelper.daysAgo(count - index - 1, hour: 8, minute: 0), beanAge: nil,
                        amountCoffee: 18, grindSetting: 10, temperature: 94, extractionTime: 30,
                        taste: taste, output: 36, rating: isGood ? .thumbsUp : .thumbsDown,
                        clarity: clarity)
        }
        let refills = refillBefore.map { number in
            [Refill(amount: 250, roastDate: .now, date: DateHelper.daysAgo(count - number + 1, hour: 20, minute: 0))]
        } ?? []
        return DialingInProgress(brews: brews, refills: refills)
    }
}
