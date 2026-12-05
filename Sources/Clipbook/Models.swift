import AppKit
import ClipbookKit
import Foundation

struct VideoFile: Identifiable, Hashable {
    let url: URL
    var id: String { url.path }
    var name: String { url.deletingPathExtension().lastPathComponent }
    var filename: String { url.lastPathComponent }
}

enum SidebarItem: String, CaseIterable, Identifiable {
    case videos, clips
    var id: String { rawValue }
    var title: String { self == .videos ? "Videos" : "Clips" }
    var symbol: String { self == .videos ? "play.rectangle" : "bookmark" }
}

struct VideoJump: Equatable {
    let videoPath: String
    let time: Double
}

@Observable
final class AppModel {
    var sidebar: SidebarItem? = .videos
    var selectedVideoPath: String?
    var selectedClipID: UUID?
    var videoJump: VideoJump?
    var videoSearch = ""
    var clipSearch = ""
    var videos: [VideoFile] = []
    var clips: [SavedClip] = []
    var libraryFolder: URL?
    var libraryError: String?
    var saveError: String?
    var settingsTab: SettingsTab = SettingsTab(rawValue: UserDefaults.standard.string(forKey: "settings.tab") ?? "") ?? .general {
        didSet { if !Store.isOverridden { UserDefaults.standard.set(settingsTab.rawValue, forKey: "settings.tab") } }
    }

    private var scopedFolder: URL?

    init() {
        clips = Store.load()
        if let path = ProcessInfo.processInfo.environment["APP_LIBRARY"], !path.isEmpty {
            setLibraryFolder(URL(fileURLWithPath: path), persist: false)
        } else if !Store.isOverridden {
            restoreLibraryFolder()
        }
    }

    var selectedVideo: VideoFile? { videos.first { $0.id == selectedVideoPath } }
    var selectedClip: SavedClip? { clips.first { $0.id == selectedClipID } }
    var sortedClips: [SavedClip] { clips.sorted { $0.createdAt > $1.createdAt } }

    func selectFirstClipIfNeeded() {
        guard selectedClip == nil else { return }
        selectedClipID = sortedClips.first?.id
    }

    func renameVideo(_ video: VideoFile, to name: String) -> String? {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else { return "Give the video a name." }
        guard !cleanName.contains("/") && !cleanName.contains(":") else {
            return "Use a video name without / or :."
        }

        let fileExtension = video.url.pathExtension
        let nameWithExtension = cleanName.lowercased().hasSuffix(".\(fileExtension.lowercased())")
            ? cleanName
            : "\(cleanName).\(fileExtension)"
        let newURL = video.url.deletingLastPathComponent().appendingPathComponent(nameWithExtension)
        guard newURL.standardizedFileURL != video.url.standardizedFileURL else { return nil }
        guard !FileManager.default.fileExists(atPath: newURL.path) else {
            return "A video with that name already exists in this folder."
        }
        let wasSelected = selectedVideoPath == video.id

        do {
            try FileManager.default.moveItem(at: video.url, to: newURL)
        } catch {
            return "Unable to rename video: \(error.localizedDescription)"
        }

        let updatedClips = clips.map { clip -> SavedClip in
            var updated = clip
            if updated.videoPath == video.id { updated.videoPath = newURL.path }
            return updated
        }
        if updatedClips != clips {
            do {
                try Store.save(updatedClips)
            } catch let saveError {
                do {
                    try FileManager.default.moveItem(at: newURL, to: video.url)
                } catch let rollbackError {
                    clips = updatedClips
                    if wasSelected { selectedVideoPath = newURL.path }
                    if videoJump?.videoPath == video.id {
                        videoJump = VideoJump(videoPath: newURL.path, time: videoJump?.time ?? 0)
                    }
                    refreshLibrary()
                    if wasSelected { selectedVideoPath = newURL.path }
                    return "The rename succeeded, but clip paths could not be saved or rolled back: \(saveError.localizedDescription) \(rollbackError.localizedDescription)"
                }
                return "Unable to save the renamed video path for its clips. The rename was rolled back: \(saveError.localizedDescription)"
            }
            clips = updatedClips
        }

        if wasSelected { selectedVideoPath = newURL.path }
        if let videoJump, videoJump.videoPath == video.id {
            self.videoJump = VideoJump(videoPath: newURL.path, time: videoJump.time)
        }
        refreshLibrary()
        if wasSelected { selectedVideoPath = newURL.path }
        return nil
    }

    func chooseLibraryFolder() {
        let panel = NSOpenPanel()
        panel.title = "Choose Library Folder"
        panel.message = "Choose the folder containing the videos you want to review."
        panel.prompt = "Choose Folder"
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.begin { [weak self] response in
            guard response == .OK, let url = panel.url else { return }
            Task { @MainActor in self?.setLibraryFolder(url, persist: true) }
        }
    }

    func setLibraryFolder(_ url: URL, persist: Bool) {
        if let scopedFolder { scopedFolder.stopAccessingSecurityScopedResource() }
        scopedFolder = url.startAccessingSecurityScopedResource() ? url : nil
        libraryFolder = url
        libraryError = nil
        if persist && !Store.isOverridden {
            UserDefaults.standard.set(url.path, forKey: "library.path")
            if let bookmark = try? url.bookmarkData(options: [.withSecurityScope], includingResourceValuesForKeys: nil, relativeTo: nil) {
                UserDefaults.standard.set(bookmark, forKey: "library.bookmark")
            }
        }
        refreshLibrary()
    }

    func refreshLibrary() {
        guard let folder = libraryFolder else { videos = []; return }
        guard FileManager.default.fileExists(atPath: folder.path) else {
            videos = []
            libraryError = "The library folder is unavailable. Choose the folder again."
            return
        }
        guard FileManager.default.isReadableFile(atPath: folder.path) else {
            videos = []
            libraryError = "Unable to read the library folder. Choose it again."
            return
        }
        videos = LibraryScanner.scan(folder).map(VideoFile.init(url:))
        libraryError = nil
        if selectedVideoPath == nil || !videos.contains(where: { $0.id == selectedVideoPath }) {
            selectedVideoPath = videos.first?.id
        }
    }

    @discardableResult
    func addClip(video: VideoFile, name: String, start: Double, end: Double, duration: Double?) -> String? {
        if let error = ClipValidation.message(name: name, start: start, end: end, duration: duration) { return error }
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        clips.append(SavedClip(videoPath: video.url.path, name: cleanName, start: start, end: end))
        saveClips()
        return nil
    }

    func toggleDone(_ clip: SavedClip) {
        guard let index = clips.firstIndex(where: { $0.id == clip.id }) else { return }
        clips[index].isDone.toggle()
        saveClips()
    }

    func deleteClip(_ clip: SavedClip) {
        guard let index = clips.firstIndex(where: { $0.id == clip.id }) else { return }
        clips.remove(at: index)
        if selectedClipID == clip.id { selectedClipID = nil }
        saveClips()
    }

    func renameClip(_ clip: SavedClip, to name: String) {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty,
              let index = clips.firstIndex(where: { $0.id == clip.id }),
              clips[index].name != cleanName else { return }
        clips[index].name = cleanName
        saveClips()
    }

    /// Returns a message when the clip's source is outside the current library.
    func goToVideo(_ clip: SavedClip) -> String? {
        if !videos.contains(where: { $0.id == clip.videoPath }) { refreshLibrary() }
        guard videos.contains(where: { $0.id == clip.videoPath }) else {
            return "This video is not in the current library folder. Choose its folder to open it here."
        }
        videoJump = VideoJump(videoPath: clip.videoPath, time: clip.start)
        selectedVideoPath = clip.videoPath
        sidebar = .videos
        return nil
    }

    private func saveClips() {
        do { try Store.save(clips); saveError = nil }
        catch { saveError = "Unable to save clips: \(error.localizedDescription)" }
    }

    private func restoreLibraryFolder() {
        if let data = UserDefaults.standard.data(forKey: "library.bookmark") {
            var stale = false
            if let url = try? URL(resolvingBookmarkData: data, options: [.withSecurityScope], relativeTo: nil, bookmarkDataIsStale: &stale) {
                setLibraryFolder(url, persist: stale)
                return
            }
        }
        if let path = UserDefaults.standard.string(forKey: "library.path") {
            setLibraryFolder(URL(fileURLWithPath: path), persist: false)
        }
    }
}
