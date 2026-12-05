import AppKit
import ClipbookKit
import Foundation

@MainActor
enum SelfTest {
    static var requested: Bool { CommandLine.arguments.contains("--selftest") }
    static var exitCode: Int32 = 0

    static func runIfRequested(model: AppModel) {
        guard requested else { return }
        setvbuf(stdout, nil, _IOLBF, 0)
        guard Store.isOverridden else {
            print("SELFTEST refused: set APP_STORE to a test path")
            finish(code: 1)
            return
        }
        let folder = URL(fileURLWithPath: "/tmp/Clipbook-self-videos", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let videoURL = folder.appending(path: "Test Video.mov")
        let renamedVideoURL = folder.appending(path: "Renamed Test Video.mov")
        try? FileManager.default.removeItem(at: renamedVideoURL)
        _ = FileManager.default.createFile(atPath: videoURL.path, contents: Data())
        model.setLibraryFolder(folder, persist: false)
        check("library scan finds video", model.videos.contains { $0.url.resolvingSymlinksInPath() == videoURL.resolvingSymlinksInPath() })
        let video = VideoFile(url: videoURL)
        model.selectedVideoPath = video.id
        check("empty name is rejected", model.addClip(video: video, name: " ", start: 2, end: 5, duration: 10) != nil)
        check("reversed range is rejected", model.addClip(video: video, name: "Test", start: 5, end: 2, duration: 10) != nil)
        check("range past duration is rejected", model.addClip(video: video, name: "Test", start: 2, end: 12, duration: 10) != nil)
        check("valid clip is saved", model.addClip(video: video, name: "Useful Moment", start: 2, end: 5, duration: 10) == nil)
        check("clip persists on disk", Store.load().count == 1)
        model.selectedClipID = nil
        model.selectFirstClipIfNeeded()
        check("first clip is selected when opening Clips", model.selectedClipID == model.sortedClips.first?.id)
        if let clip = model.clips.first {
            model.toggleDone(clip)
            check("Done status persists on disk", Store.load().first?.isDone == true)
            model.toggleDone(clip)
            check("Done can return to In Progress", Store.load().first?.isDone == false)
            model.renameClip(clip, to: "Renamed Moment")
        }
        check("clip name can be changed and persists", model.clips.first?.name == "Renamed Moment"
              && Store.load().first?.name == "Renamed Moment")
        check("video is selected before rename", model.selectedVideoPath == video.id)
        check("video file can be renamed", model.renameVideo(video, to: "Renamed Test Video") == nil
              && FileManager.default.fileExists(atPath: renamedVideoURL.path))
        check("selected video follows rename", model.selectedVideoPath == renamedVideoURL.path)
        check("saved clips follow renamed video", model.clips.first?.videoPath == renamedVideoURL.path
              && Store.load().first?.videoPath == renamedVideoURL.path)
        print("SELFTEST complete")
        finish(code: exitCode)
    }

    private static func check(_ name: String, _ ok: Bool) {
        if !ok { exitCode = 1 }
        print("\(ok ? "PASS" : "FAIL") \(name)")
    }

    private static func finish(code: Int32) {
        exitCode = code
        NSApp.terminate(nil)
    }
}
