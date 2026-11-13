import ClipbookKit
import AVFoundation
import Darwin
import Foundation

var failures = 0
@MainActor
func check(_ name: String, _ passes: Bool) {
    print("\(passes ? "PASS" : "FAIL") \(name)")
    if !passes { failures += 1 }
}

check("timecode formats minutes", Timecode.format(83) == "01:23")
check("timecode formats hours", Timecode.format(3723) == "01:02:03")
check("timecode parses minutes", Timecode.parse("01:23") == 83)
check("timecode parses hours", Timecode.parse("1:02:03") == 3723)
check("timecode rejects invalid seconds", Timecode.parse("1:99") == nil)
check("timecode rejects text", Timecode.parse("abc") == nil)
check("up arrow advances one second", Timecode.stepped("00:59", by: 1) == "01:00")
check("down arrow goes back one second", Timecode.stepped("01:00", by: -1) == "00:59")
check("down arrow stops at zero", Timecode.stepped("00:00", by: -1) == "00:00")
check("up arrow stops at video duration", Timecode.stepped("00:05", by: 1, maximum: 5.9) == "00:05")
check("hour timestamps advance", Timecode.stepped("01:02:03", by: 1) == "01:02:04")
check("arrows leave partial text unchanged", Timecode.stepped("1", by: 1) == "1")
check("empty search includes titles", TitleSearch.matches("  ", titles: ["Any Video"]))
check("search matches a whole phrase", TitleSearch.matches("better workflow", titles: ["A Better Workflow"]))
check("search matches clip title", TitleSearch.matches("useful idea", titles: ["Lesson", "A Useful Idea"]))
check("search matches video title", TitleSearch.matches("lesson", titles: ["Useful Idea", "Lesson"]))
check("search ignores outer spaces", TitleSearch.matches("  lesson  ", titles: ["Lesson"]))
check("search rejects separated words", !TitleSearch.matches("workflow better", titles: ["A Better Workflow"]))

let folder = FileManager.default.temporaryDirectory.appending(path: "ClipbookChecks-\(UUID().uuidString)", directoryHint: .isDirectory)
let nested = folder.appending(path: "Nested", directoryHint: .isDirectory)
try FileManager.default.createDirectory(at: nested, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: folder) }
let video = nested.appending(path: "Lesson.mp4")
let ignored = folder.appending(path: "Notes.txt")
_ = FileManager.default.createFile(atPath: video.path, contents: Data())
_ = FileManager.default.createFile(atPath: ignored.path, contents: Data())
let found = LibraryScanner.scan(folder)
check("recursive library scan finds video", found.map { $0.resolvingSymlinksInPath() } == [video.resolvingSymlinksInPath()])
check("clip validation rejects empty name", ClipValidation.message(name: " ", start: 2, end: 5, duration: 10) != nil)
check("clip validation rejects reversed range", ClipValidation.message(name: "Lesson", start: 5, end: 2, duration: 10) != nil)
check("clip validation rejects range past duration", ClipValidation.message(name: "Lesson", start: 2, end: 12, duration: 10) != nil)
check("clip validation accepts valid range", ClipValidation.message(name: "Lesson", start: 2, end: 5, duration: 10) == nil)

let clip = SavedClip(videoPath: video.path, name: "Useful idea", start: 2, end: 5)
let storePath = folder.appending(path: "clips.json").path
_ = setenv("APP_STORE", storePath, 1)
try Store.save([clip])
let loaded = Store.load()
check("clip persists on disk", loaded == [clip])
var done = clip
done.isDone = true
try Store.save([done])
check("Done status persists on disk", Store.load().first?.isDone == true)

if let videoPath = ProcessInfo.processInfo.environment["CLIPBOOK_CHECK_VIDEO"] {
    let source = URL(fileURLWithPath: videoPath)
    let sourceDuration = try await AVURLAsset(url: source).load(.duration).seconds
    check("sample source is longer than clip", sourceDuration > 3)
    let range = SavedClip(videoPath: videoPath, name: "Playback range", start: 1, end: 3)
    let item = try await ClipPlayback.makeItem(for: range)
    let clipDuration = try await item.asset.load(.duration).seconds
    check("virtual clip timeline starts at zero and lasts two seconds", abs(clipDuration - 2) < 0.1)
    check("virtual clip leaves source file in place", FileManager.default.fileExists(atPath: videoPath))
}

print(failures == 0 ? "CORE CHECKS PASS" : "CORE CHECKS FAIL: \(failures)")
if failures > 0 { exit(1) }
