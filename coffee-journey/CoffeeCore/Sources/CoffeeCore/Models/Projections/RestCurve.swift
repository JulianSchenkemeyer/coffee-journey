//
//  RestCurve.swift
//  coffee-journey
//

// Good and bad brews per week off roast: days 0–7, 8–14, 15–21, …
public struct RestCurve {
    public struct Bucket: Identifiable {
        public let index: Int
        public var good = 0
        public var bad = 0

        public var id: Int { index }
        public var firstDay: Int { index == 0 ? 0 : index * 7 + 1 }
        public var lastDay: Int { index * 7 + 7 }
        public var total: Int { good + bad }
    }

    // Consecutive from the first week through the latest one, empty weeks included.
    public let buckets: [Bucket]
    // Brews with a known bean age; the others are left out rather than counted as day 0.
    public let brewCount: Int

    public static func bucketIndex(forDay day: Int) -> Int {
        Swift.max(day - 1, 0) / 7
    }

    public init(brews: [Brew]) {
        let aged = brews.compactMap { brew in brew.beanAge.map { (day: $0, rating: brew.rating) } }
        brewCount = aged.count

        guard !aged.isEmpty else {
            buckets = []
            return
        }

        let indices = aged.map { Self.bucketIndex(forDay: $0.day) }
        var buckets = (0...(indices.max() ?? 0)).map { Bucket(index: $0) }

        for (brew, index) in zip(aged, indices) {
            switch brew.rating {
            case .thumbsUp: buckets[index].good += 1
            case .thumbsDown: buckets[index].bad += 1
            }
        }
        self.buckets = buckets
    }
}
