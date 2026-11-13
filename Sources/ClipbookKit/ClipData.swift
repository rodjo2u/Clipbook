import Foundation

public struct SavedClip: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var videoPath: String
    public var name: String
    public var start: Double
    public var end: Double
    public var isDone: Bool
    public var createdAt: Date

    public init(id: UUID = UUID(), videoPath: String, name: String, start: Double, end: Double, isDone: Bool = false, createdAt: Date = .now) {
        self.id = id
        self.videoPath = videoPath
        self.name = name
        self.start = start
        self.end = end
        self.isDone = isDone
        self.createdAt = createdAt
    }

    public var videoName: String {
        URL(fileURLWithPath: videoPath).deletingPathExtension().lastPathComponent
    }
}

public enum ClipValidation {
    public static func message(name: String, start: Double, end: Double, duration: Double?) -> String? {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return "Give the clip a name." }
        guard start.isFinite, end.isFinite, start >= 0, end > start else { return "End must be later than Start." }
        guard let duration, duration.isFinite, duration > 0 else { return "The video is not ready to create a clip." }
        guard end <= duration + 0.1 else { return "End must be within the video." }
        return nil
    }
}

public enum LibraryScanner {
    public static func scan(_ folder: URL) -> [URL] {
        let extensions: Set<String> = ["mp4", "mov", "m4v"]
        let keys: [URLResourceKey] = [.isRegularFileKey]
        guard let enumerator = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: keys, options: [.skipsHiddenFiles]) else { return [] }
        var found: [URL] = []
        for case let url as URL in enumerator {
            guard extensions.contains(url.pathExtension.lowercased()),
                  (try? url.resourceValues(forKeys: Set(keys)).isRegularFile) == true else { continue }
            found.append(url)
        }
        return found.sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
    }
}

public enum Store {
    public static var isOverridden: Bool { ProcessInfo.processInfo.environment["APP_STORE"] != nil }

    public static var url: URL {
        if let path = ProcessInfo.processInfo.environment["APP_STORE"], !path.isEmpty {
            return URL(fileURLWithPath: path)
        }
        let directory = URL.applicationSupportDirectory.appending(path: "Clipbook", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory.appending(path: "clips.json")
    }

    public static func load() -> [SavedClip] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([SavedClip].self, from: data)) ?? []
    }

    public static func save(_ clips: [SavedClip]) throws {
        let data = try JSONEncoder().encode(clips)
        try data.write(to: url, options: .atomic)
    }
}
