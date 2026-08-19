import Foundation
import SwiftUI

@MainActor
final class MomentStore: ObservableObject {
    @Published var threads: [JournalThread] = []
    @Published var moments: [Moment] = []
    @Published var pendingPhotos: [PendingPhoto] = []
    @Published var currentThreadId: UUID?
    @Published var scale: Scale = .day
    @Published var referenceDate: Date = Date()

    var currentThread: JournalThread? {
        threads.first(where: { $0.id == currentThreadId }) ?? threads.first
    }

    func momentsInCurrentThread() -> [Moment] {
        guard let id = currentThread?.id else { return [] }
        return moments.filter { $0.threadId == id }.sorted(by: { $0.createdAt < $1.createdAt })
    }

    func momentsForCurrentScale() -> [Moment] {
        let all = momentsInCurrentThread()
        let cal = Calendar.current
        switch scale {
        case .day:
            return all.filter { cal.isDate($0.createdAt, inSameDayAs: referenceDate) }
        case .month:
            return all.filter { cal.isDate($0.createdAt, equalTo: referenceDate, toGranularity: .month) }
        case .year:
            return all.filter { cal.isDate($0.createdAt, equalTo: referenceDate, toGranularity: .year) }
        }
    }

    func count(for thread: JournalThread) -> Int {
        moments.filter { $0.threadId == thread.id }.count
    }

    func add(_ moment: Moment) {
        moments.append(moment)
    }

    func delete(_ moment: Moment) {
        moments.removeAll { $0.id == moment.id }
    }

    func update(_ moment: Moment) {
        if let i = moments.firstIndex(where: { $0.id == moment.id }) {
            moments[i] = moment
        }
    }

    func addThread(named name: String) {
        let t = JournalThread(name: name, order: threads.count)
        threads.append(t)
        currentThreadId = t.id
    }

    func switchThread(_ id: UUID) {
        currentThreadId = id
    }

    static var voiceDirectory: URL {
        let base = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = base.appendingPathComponent("VoiceNotes", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    static func voiceURL(for fileName: String) -> URL {
        voiceDirectory.appendingPathComponent(fileName)
    }

    /// Copies a recorded audio file into the app's voice notes directory.
    /// Returns the stored file name, or nil on failure.
    static func storeVoiceNote(from tempURL: URL) -> String? {
        let name = "\(UUID().uuidString).m4a"
        let dest = voiceURL(for: name)
        do {
            try FileManager.default.copyItem(at: tempURL, to: dest)
            return name
        } catch {
            return nil
        }
    }

    func addPendingPhoto(_ photo: PendingPhoto) {
        pendingPhotos.append(photo)
    }

    func removePendingPhoto(id: UUID) {
        pendingPhotos.removeAll { $0.id == id }
    }

    func todaysPendingPhotos() -> [PendingPhoto] {
        let cal = Calendar.current
        return pendingPhotos.filter { cal.isDateInToday($0.capturedAt) }
    }

    /// Deletes pending photos captured before today. Call on scene activation.
    func cleanupStalePhotos() {
        let cal = Calendar.current
        pendingPhotos.removeAll { !cal.isDateInToday($0.capturedAt) }
    }

    func dateLine() -> String {
        let f = DateFormatter()
        switch scale {
        case .day: f.dateFormat = "EEEE, d MMMM"
        case .month: f.dateFormat = "MMMM yyyy"
        case .year: f.dateFormat = "yyyy"
        }
        return f.string(from: referenceDate)
    }

    static func sample() -> MomentStore {
        let s = MomentStore()
        SampleData.seed(into: s)
        return s
    }
}
