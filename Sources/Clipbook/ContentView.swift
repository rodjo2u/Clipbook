import AVFoundation
import AVKit
import ClipbookKit
import SwiftUI

struct ContentView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openSettings) private var openSettings
    @State private var columnVisibility: NavigationSplitViewVisibility = .all

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            if model.sidebar == .clips { ClipListView() }
            else { VideoListView() }
        } detail: {
            if model.sidebar == .clips {
                if let clip = model.selectedClip {
                    ClipReviewView(clip: clip, listHidden: columnVisibility == .detailOnly).id(clip.id)
                }
                else { ContentUnavailableView("Select a Clip", systemImage: "bookmark", description: Text("Choose a saved clip to review it.")) }
            } else {
                if let video = model.selectedVideo {
                    VideoDetailView(video: video, listHidden: columnVisibility == .detailOnly).id(video.id)
                }
                else { ContentUnavailableView("Select a Video", systemImage: "play.rectangle", description: Text("Choose a video from the library to play it.")) }
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .navigation) {
                ForEach(SidebarItem.allCases) { page in
                    Button {
                        if model.sidebar == page {
                            columnVisibility = columnVisibility == .detailOnly ? .all : .detailOnly
                        } else {
                            model.sidebar = page
                            columnVisibility = .all
                        }
                    } label: {
                        Label(page.title, systemImage: model.sidebar == page ? page.symbol + ".fill" : page.symbol)
                    }
                    .labelStyle(.iconOnly)
                    .help(model.sidebar == page && columnVisibility != .detailOnly
                          ? "Hide \(page.title) list to expand the video"
                          : "Show \(page.title) list")
                }
            }
        }
        .toolbar(removing: .sidebarToggle)
        .task {
            SeedData.insertIfRequested(into: model)
            SelfTest.runIfRequested(model: model)
            Snapshot.runIfRequested(model: model, openSettings: openSettings)
        }
    }
}

private struct VideoListView: View {
    @Environment(AppModel.self) private var model

    private var visibleVideos: [VideoFile] {
        let clipsByVideo = Dictionary(grouping: model.clips, by: \.videoPath)
        return model.videos.filter { video in
            let titles = [video.name, video.filename] + (clipsByVideo[video.id] ?? []).map(\.name)
            return TitleSearch.matches(model.videoSearch, titles: titles)
        }
    }

    var body: some View {
        @Bindable var model = model
        VStack(spacing: 0) {
            LibrarySearchField(text: $model.videoSearch, placeholder: "Search Videos")
                .padding(.horizontal, Space.md)
                .padding(.vertical, Space.sm)
            if let folder = model.libraryFolder {
                HStack(spacing: Space.sm) {
                    Image(systemName: "folder").foregroundStyle(.secondary)
                    Text(folder.lastPathComponent).lineLimit(1).help(folder.path)
                    Spacer()
                    Text("\(visibleVideos.count)").foregroundStyle(.secondary)
                }
                .font(.subheadline)
                .padding(.horizontal, Space.md)
                .padding(.vertical, Space.sm)
            }
            List(visibleVideos, selection: $model.selectedVideoPath) { video in
                Label(video.filename, systemImage: "play.rectangle")
                    .lineLimit(1)
                    .help(video.url.path)
                    .tag(video.id)
            }
            .overlay {
                if model.videos.isEmpty {
                    VStack(spacing: Space.md) {
                        ContentUnavailableView(
                            model.libraryFolder == nil ? "Choose a Library Folder" : "No Videos Found",
                            systemImage: model.libraryFolder == nil ? "folder.badge.plus" : "play.rectangle",
                            description: Text(model.libraryError ?? (model.libraryFolder == nil
                                ? "Choose the folder containing the videos you want to review."
                                : "Add videos to this folder, then refresh the library."))
                        )
                        Button("Choose Library Folder…") { model.chooseLibraryFolder() }
                    }
                } else if visibleVideos.isEmpty {
                    ContentUnavailableView("No Matching Videos", systemImage: "magnifyingglass",
                                           description: Text("Try a different search phrase."))
                }
            }
        }
        .navigationTitle("Videos")
        .navigationSplitViewColumnWidth(min: 260, ideal: 320)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Choose Library Folder…", systemImage: "folder") { model.chooseLibraryFolder() }
                    .help("Choose the folder containing your videos")
            }
            ToolbarItem(placement: .primaryAction) {
                Button("Refresh Library", systemImage: "arrow.clockwise") { model.refreshLibrary() }
                    .disabled(model.libraryFolder == nil)
                    .help("Scan the library folder for videos")
            }
        }
    }
}

private struct ClipListView: View {
    @Environment(AppModel.self) private var model

    private var visibleClips: [SavedClip] {
        model.sortedClips.filter { clip in
            TitleSearch.matches(model.clipSearch, titles: [clip.name, clip.videoName])
        }
    }

    var body: some View {
        @Bindable var model = model
        VStack(spacing: 0) {
            LibrarySearchField(text: $model.clipSearch, placeholder: "Search Clips")
                .padding(.horizontal, Space.md)
                .padding(.vertical, Space.sm)
            List(visibleClips, selection: $model.selectedClipID) { clip in
                HStack(spacing: Space.sm) {
                    VStack(alignment: .leading, spacing: Space.xs) {
                        Text(clip.name).lineLimit(1).help(clip.name)
                        Text("\(clip.videoName) · \(Timecode.format(clip.start))–\(Timecode.format(clip.end))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .help(clip.videoPath)
                    }
                    Spacer(minLength: Space.xs)
                    Button(clip.isDone ? "Done" : "In Progress", systemImage: clip.isDone ? "checkmark.circle.fill" : "circle") {
                        model.toggleDone(clip)
                    }
                    .buttonStyle(.borderless)
                    .help(clip.isDone ? "Mark In Progress" : "Mark Done")
                }
                .tag(clip.id)
                .contextMenu {
                    Button(clip.isDone ? "Mark In Progress" : "Mark Done") { model.toggleDone(clip) }
                }
            }
            .overlay {
                if model.clips.isEmpty {
                    ContentUnavailableView("No Clips Yet", systemImage: "bookmark", description: Text("Play a video and save an interesting range."))
                } else if visibleClips.isEmpty {
                    ContentUnavailableView("No Matching Clips", systemImage: "magnifyingglass",
                                           description: Text("Try a different search phrase."))
                }
            }
        }
        .navigationTitle("Clips")
        .navigationSplitViewColumnWidth(min: 260, ideal: 340)
    }
}

private struct VideoDetailView: View {
    @Environment(AppModel.self) private var model
    let video: VideoFile
    let listHidden: Bool
    @State private var player = AVPlayer()
    @State private var playbackSpeed: Float = 1
    @State private var duration: Double?
    @State private var videoLoadError: String?
    @State private var clipName = ""
    @State private var startText = "00:00"
    @State private var endText = "00:00"
    @State private var editorError: String?

    private var videoClips: [SavedClip] {
        model.clips.filter { $0.videoPath == video.url.path }.sorted { $0.start < $1.start }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.xxl) {
                VStack(alignment: .leading, spacing: Space.xs) {
                    Text(video.name).font(.title2.weight(.semibold)).lineLimit(2)
                    Text(video.filename).font(.subheadline).foregroundStyle(.secondary)
                }
                .gridProbe("title", area: "videoDetail")
                VStack(alignment: .leading, spacing: Space.sm) {
                    NativeVideoPlayer(player: player)
                        .aspectRatio(16 / 9, contentMode: .fit)
                        .frame(maxWidth: listHidden ? 960 : nil, alignment: .leading)
                        .accessibilityLabel("Video player for \(video.name)")
                    PlaybackSpeedControl(player: player, speed: $playbackSpeed)
                }
                .gridProbe("player", area: "videoDetail")
                if let videoLoadError {
                    Text(videoLoadError).foregroundStyle(.red)
                }
                clipEditor.gridProbe("editor", area: "videoDetail")
                VStack(alignment: .leading, spacing: Space.md) {
                    Text("Saved Clips").font(.headline)
                    if videoClips.isEmpty {
                        Text("No clips saved from this video yet.").foregroundStyle(.secondary)
                    } else {
                        ForEach(videoClips) { clip in
                            HStack(spacing: Space.md) {
                                Button {
                                    player.seek(to: CMTime(seconds: clip.start, preferredTimescale: 600))
                                    player.play()
                                } label: {
                                    Label(clip.name, systemImage: "play.fill")
                                }
                                .buttonStyle(.plain)
                                Spacer()
                                Text("\(Timecode.format(clip.start))–\(Timecode.format(clip.end))")
                                    .monospacedDigit()
                                    .foregroundStyle(.secondary)
                                Button(clip.isDone ? "Done" : "In Progress", systemImage: clip.isDone ? "checkmark.circle.fill" : "circle") {
                                    model.toggleDone(clip)
                                }
                                .buttonStyle(.borderless)
                                .help(clip.isDone ? "Mark In Progress" : "Mark Done")
                            }
                        }
                    }
                }
                .gridProbe("savedClips", area: "videoDetail")
                if let saveError = model.saveError { Text(saveError).foregroundStyle(.red) }
            }
            .padding(Space.margin)
            .frame(maxWidth: .infinity, alignment: .leading)
            .gridArea("videoDetail")
        }
        .navigationTitle(video.name)
        .task(id: video.id) {
            player.replaceCurrentItem(with: AVPlayerItem(url: video.url))
            do {
                let loaded = try await AVURLAsset(url: video.url).load(.duration).seconds
                if loaded.isFinite && loaded > 0 {
                    duration = loaded
                    videoLoadError = nil
                    if let jump = model.videoJump, jump.videoPath == video.id {
                        await player.seek(to: CMTime(seconds: min(jump.time, loaded), preferredTimescale: 600))
                        model.videoJump = nil
                    }
                } else {
                    duration = nil
                    videoLoadError = "Unable to read this video. Check the file and format."
                }
            } catch {
                duration = nil
                videoLoadError = "Unable to read this video. Check the file and format."
            }
        }
        .onDisappear { player.pause() }
    }

    private var clipEditor: some View {
        VStack(alignment: .leading, spacing: Space.md) {
            Text("New Clip").font(.headline)
            TextField("Clip Name", text: $clipName)
                .accessibilityLabel("Clip Name")
            HStack(spacing: Space.md) {
                LabeledContent("Start") {
                    TimecodeField(text: $startText, maximum: duration, accessibilityLabel: "Start time")
                        .frame(width: 88)
                }
                Button("Set Start") { startText = Timecode.format(player.currentTime().seconds) }
                    .help("Use the current playback time as Start")
                LabeledContent("End") {
                    TimecodeField(text: $endText, maximum: duration, accessibilityLabel: "End time")
                        .frame(width: 88)
                }
                Button("Set End") { endText = Timecode.format(player.currentTime().seconds) }
                    .help("Use the current playback time as End")
                Spacer()
                Button("Save Clip") { saveClip() }.buttonStyle(.borderedProminent)
            }
            if let editorError { Text(editorError).foregroundStyle(.red).font(.subheadline) }
        }
    }

    private func saveClip() {
        guard let start = Timecode.parse(startText), let end = Timecode.parse(endText) else {
            editorError = "Enter times as mm:ss or hh:mm:ss."
            return
        }
        editorError = model.addClip(video: video, name: clipName, start: start, end: end, duration: duration)
        if editorError == nil {
            clipName = ""
            startText = "00:00"
            endText = "00:00"
        }
    }
}

private struct ClipReviewView: View {
    @Environment(AppModel.self) private var model
    let clip: SavedClip
    let listHidden: Bool
    @State private var player = AVPlayer()
    @State private var playbackSpeed: Float = 1
    @State private var playbackError: String?
    @State private var navigationError: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.xxl) {
                VStack(alignment: .leading, spacing: Space.xs) {
                    Text(clip.name).font(.title2.weight(.semibold))
                    Text(clip.videoName).foregroundStyle(.secondary)
                }
                .gridProbe("title", area: "clipDetail")
                if FileManager.default.fileExists(atPath: clip.videoPath) {
                    VStack(alignment: .leading, spacing: Space.sm) {
                        NativeVideoPlayer(player: player)
                            .aspectRatio(16 / 9, contentMode: .fit)
                            .frame(maxWidth: listHidden ? 960 : nil, alignment: .leading)
                        PlaybackSpeedControl(player: player, speed: $playbackSpeed)
                    }
                    .gridProbe("player", area: "clipDetail")
                    HStack(spacing: Space.sm) {
                        Button("Play Clip", systemImage: "play.fill") {
                            player.seek(to: .zero)
                            player.play()
                        }
                        Button("Go to Video", systemImage: "arrow.right") {
                            navigationError = model.goToVideo(clip)
                        }
                        Spacer(minLength: Space.xs)
                        VStack(alignment: .trailing, spacing: Space.xs) {
                            Text("Start").font(.caption).foregroundStyle(.secondary)
                            Text(Timecode.format(clip.start)).monospacedDigit()
                        }
                        VStack(alignment: .trailing, spacing: Space.xs) {
                            Text("End").font(.caption).foregroundStyle(.secondary)
                            Text(Timecode.format(clip.end)).monospacedDigit()
                        }
                    }
                    .gridProbe("range", area: "clipDetail")
                    if let playbackError {
                        Text(playbackError).foregroundStyle(.red)
                    }
                    if let navigationError {
                        Text(navigationError).foregroundStyle(.red)
                    }
                } else {
                    ContentUnavailableView("Video Unavailable", systemImage: "video.slash", description: Text("The source video could not be found at its saved location."))
                        .gridProbe("unavailable", area: "clipDetail")
                }
                Button(clip.isDone ? "Mark In Progress" : "Mark Done", systemImage: clip.isDone ? "circle" : "checkmark.circle") {
                    model.toggleDone(clip)
                }
                .gridProbe("status", area: "clipDetail")
                if let saveError = model.saveError { Text(saveError).foregroundStyle(.red) }
            }
            .padding(Space.margin)
            .frame(maxWidth: .infinity, alignment: .leading)
            .gridArea("clipDetail")
        }
        .navigationTitle(clip.name)
        .task(id: clip.id) {
            guard FileManager.default.fileExists(atPath: clip.videoPath) else { return }
            do {
                player.replaceCurrentItem(with: try await ClipPlayback.makeItem(for: clip))
                await player.seek(to: .zero)
                playbackError = nil
            } catch {
                playbackError = "Unable to play this clip. Check the source video and saved times."
            }
        }
        .onDisappear { player.pause() }
    }
}

private struct PlaybackSpeedControl: View {
    let player: AVPlayer
    @Binding var speed: Float

    var body: some View {
        Picker("Speed", selection: $speed) {
            ForEach([Float(0.25), 0.5, 0.75, 1, 1.25, 1.5, 2], id: \.self) { rate in
                Text(String(format: "%g×", rate)).tag(rate)
            }
        }
        .pickerStyle(.menu)
        .frame(width: 120)
        .help("Playback speed")
        .onAppear { player.defaultRate = speed }
        .onChange(of: speed) { _, newSpeed in
            let wasPlaying = player.timeControlStatus != .paused
            player.defaultRate = newSpeed
            if wasPlaying { player.rate = newSpeed }
        }
    }
}

/// AVPlayerView supplies the native Mac transport and scrubbing controls.
/// This bridge avoids a macOS 26 runtime crash in SwiftUI's VideoPlayer.
private struct NativeVideoPlayer: NSViewRepresentable {
    let player: AVPlayer

    func makeNSView(context: Context) -> AVPlayerView {
        let view = AVPlayerView()
        view.controlsStyle = .inline
        view.player = player
        return view
    }

    func updateNSView(_ view: AVPlayerView, context: Context) {
        if view.player !== player { view.player = player }
    }
}
