import Foundation

enum Scale: String, CaseIterable, Identifiable {
    case day, month, year
    var id: String { rawValue }
    var label: String {
        switch self {
        case .day: return "Day"
        case .month: return "Month"
        case .year: return "Year"
        }
    }
}

struct Moment: Identifiable, Hashable {
    let id: UUID
    var threadId: UUID
    var createdAt: Date
    var text: String?
    var photoNames: [String]
    var voiceDuration: TimeInterval?
    var voiceFileName: String?
    var location: String?
    var mood: String?

    init(id: UUID = UUID(),
         threadId: UUID,
         createdAt: Date = Date(),
         text: String? = nil,
         photoNames: [String] = [],
         voiceDuration: TimeInterval? = nil,
         voiceFileName: String? = nil,
         location: String? = nil,
         mood: String? = nil) {
        self.id = id
        self.threadId = threadId
        self.createdAt = createdAt
        self.text = text
        self.photoNames = photoNames
        self.voiceDuration = voiceDuration
        self.voiceFileName = voiceFileName
        self.location = location
        self.mood = mood
    }

    var isEmpty: Bool {
        (text?.isEmpty ?? true) && photoNames.isEmpty && voiceDuration == nil
    }

    var volume: Int {
        var v = 0
        if let t = text, !t.isEmpty { v += max(1, t.count / 40) }
        v += photoNames.count
        if voiceDuration != nil { v += 1 }
        return v
    }
}

struct JournalThread: Identifiable, Hashable {
    let id: UUID
    var name: String
    var createdAt: Date
    var order: Int

    init(id: UUID = UUID(), name: String, createdAt: Date = Date(), order: Int = 0) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.order = order
    }
}
