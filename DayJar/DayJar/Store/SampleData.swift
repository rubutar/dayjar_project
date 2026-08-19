import Foundation

enum SampleData {
    @MainActor
    static func seed(into store: MomentStore) {
        let year = Calendar.current.component(.year, from: Date())
        let yearThread = JournalThread(name: "\(year)", order: 0)
        let kopi = JournalThread(name: "Kopi season", order: 1)
        let bali = JournalThread(name: "Bali trip", order: 2)
        store.threads = [yearThread, kopi, bali]
        store.currentThreadId = yearThread.id

        let now = Date()
        let cal = Calendar.current
        func t(_ hoursAgo: Int, _ minutesAgo: Int = 0) -> Date {
            cal.date(byAdding: .minute, value: -(hoursAgo * 60 + minutesAgo), to: now)!
        }

        store.moments = [
            Moment(threadId: yearThread.id, createdAt: t(1, 5),
                   text: "the light hit the kitchen counter for about ninety seconds and then it was gone."),
            Moment(threadId: yearThread.id, createdAt: t(2, 40),
                   photoNames: ["photo.1", "photo.2", "photo.3"]),
            Moment(threadId: yearThread.id, createdAt: t(4, 12),
                   text: "walking home. air feels like october already."),
            Moment(threadId: yearThread.id, createdAt: t(6, 30),
                   voiceDuration: 24),
            Moment(threadId: yearThread.id, createdAt: t(8, 55),
                   text: "coffee, second one. probably a mistake.",
                   photoNames: ["photo.4"]),
            Moment(threadId: yearThread.id, createdAt: t(11, 20),
                   text: "note to self: reply to a."),
            Moment(threadId: yearThread.id, createdAt: t(14, 5),
                   photoNames: ["photo.5", "photo.6"]),

            Moment(threadId: kopi.id, createdAt: t(30),
                   text: "flat white at that place near the office. actually good."),
            Moment(threadId: bali.id, createdAt: t(72),
                   text: "sunrise from the hill.", photoNames: ["bali.1"]),
        ]
    }
}
