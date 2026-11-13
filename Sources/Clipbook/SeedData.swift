import ClipbookKit
import Foundation

@MainActor
enum SeedData {
    static func insertIfRequested(into model: AppModel) {
        guard ProcessInfo.processInfo.environment["APP_SEED"] == "1", Store.isOverridden else { return }
        guard model.clips.isEmpty else { return }
        let folder = URL(fileURLWithPath: "/tmp/Clipbook-sample-videos", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let names = ["Designing a Better Workflow.mp4", "SwiftUI Conference Session.mp4", "Coffee Brewing Tutorial.mp4"]
        for name in names {
            let url = folder.appending(path: name)
            if !FileManager.default.fileExists(atPath: url.path) { _ = FileManager.default.createFile(atPath: url.path, contents: Data()) }
        }
        model.setLibraryFolder(folder, persist: false)
        let paths = names.map { folder.appending(path: $0).path }
        model.clips = [
            SavedClip(videoPath: paths[0], name: "The key idea for organizing projects", start: 1, end: 3),
            SavedClip(videoPath: paths[1], name: "A useful pattern for managing state", start: 4, end: 6, isDone: true),
            SavedClip(videoPath: paths[2], name: "Dialing in the grind size", start: 7, end: 9),
        ]
        try? Store.save(model.clips)
    }
}
