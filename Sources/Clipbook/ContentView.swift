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
                    ClipReviewView(clip: clip).id(clip.id)
                }
                else { ContentUnavailableView("Select a Clip", systemImage: "bookmark", description: Text("Choose a saved clip to review it.")) }
            } else {
                if let video = model.selectedVideo {
                    VideoDetailView(video: video).id(video.id)
                }
                else { ContentUnavailableView("Select a Video", systemImage: "play.rectangle", description: Text("Choose a video from the library to play it.")) }
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .navigation) {
                Button("Choose Library Folder…", systemImage: "folder") { model.chooseLibraryFolder() }
                    .help("Choose the folder containing your videos")
                ForEach(SidebarItem.allCases) { page in
                    Button {
                        if model.sidebar == page {
                            columnVisibility = columnVisibility == .detailOnly ? .all : .detailOnly
                        } else {
                            model.sidebar = page
                            if page == .clips { model.selectFirstClipIfNeeded() }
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
    @State private var videoToRename: VideoFile?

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
                    .contextMenu {
                        Button("Rename Video…", systemImage: "pencil") {
                            videoToRename = video
                        }
                    }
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
        .sheet(item: $videoToRename) { video in
            RenameVideoSheet(video: video)
        }
    }
}

private struct RenameVideoSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let video: VideoFile
    @State private var name: String
    @State private var error: String?
    @FocusState private var isNameFocused: Bool

    init(video: VideoFile) {
        self.video = video
        _name = State(initialValue: video.name)
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Video name", text: $name)
                    .focused($isNameFocused)
                    .onSubmit(commit)
                LabeledContent("File extension", value: ".\(video.url.pathExtension)")
                if let error {
                    Text(error).foregroundStyle(.red)
                }
            }
            .formStyle(.grouped)
            .fitsContent()
            .frame(width: 420)
            .navigationTitle("Rename Video")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Rename", action: commit)
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .onAppear { isNameFocused = true }
        .onExitCommand { dismiss() }
    }

    private func commit() {
        if let error = model.renameVideo(video, to: name) {
            self.error = error
        } else {
            dismiss()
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
                ClipListRow(clip: clip)
                    .tag(clip.id)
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

private struct ClipListRow: View {
    @Environment(AppModel.self) private var model
    let clip: SavedClip
    @State private var renameRequested = false

    var body: some View {
        HStack(spacing: Space.sm) {
            VStack(alignment: .leading, spacing: Space.xs) {
                ClipNameEditor(clip: clip, renameRequested: $renameRequested)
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
        .contextMenu {
            Button("Rename Clip", systemImage: "pencil") { renameRequested = true }
            Divider()
            Button(clip.isDone ? "Mark In Progress" : "Mark Done") { model.toggleDone(clip) }
            Divider()
            Button("Delete Clip", systemImage: "trash", role: .destructive) {
                model.deleteClip(clip)
            }
        }
    }
}

private struct ClipNameEditor: View {
    @Environment(AppModel.self) private var model
    let clip: SavedClip
    @Binding var renameRequested: Bool
    @State private var isEditing = false
    @State private var draft = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        Group {
            if isEditing {
                TextField("Clip name", text: $draft)
                    .lineLimit(1)
                    .focused($isFocused)
                    .onSubmit(commit)
                    .onExitCommand(perform: cancel)
                    .onAppear { isFocused = true }
                    .onChange(of: isFocused) { wasFocused, isFocused in
                        if wasFocused && !isFocused && isEditing { commit() }
                    }
            } else {
                Text(clip.name)
                    .lineLimit(1)
                    .help("Double-click to rename \(clip.name)")
                    .contentShape(Rectangle())
                    .onTapGesture(count: 2) {
                        beginEditing()
                    }
            }
        }
        .onChange(of: renameRequested) { _, requested in
            guard requested else { return }
            beginEditing()
            renameRequested = false
        }
        .onChange(of: clip.name) { _, newName in
            if !isEditing { draft = newName }
        }
    }

    private func commit() {
        model.renameClip(clip, to: draft)
        isEditing = false
        isFocused = false
    }

    private func beginEditing() {
        draft = clip.name
        isEditing = true
    }

    private func cancel() {
        draft = clip.name
        isEditing = false
        isFocused = false
    }
}

private struct VideoDetailView: View {
    @Environment(AppModel.self) private var model
    let video: VideoFile
    @State private var player = AVPlayer()
    @State private var playbackSpeed: Float = 1
    @State private var duration: Double?
    @State private var videoLoadError: String?
    @FocusState private var isClipNameFocused: Bool
    @State private var clipName = ""
    @State private var startText = "00:00"
    @State private var endText = "00:00"
    @State private var editorError: String?

    private var videoClips: [SavedClip] {
        model.clips.filter { $0.videoPath == video.url.path }.sorted { $0.start < $1.start }
    }

    var body: some View {
        GeometryReader { geometry in
            let playbackBarHeight: CGFloat = 40
            let playerHeight = max(0, geometry.size.height - playbackBarHeight - Space.margin * 2)
            let playerWidth = max(0, geometry.size.width - Space.margin * 2)
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: Space.xxl) {
                        NativeVideoPlayer(player: player)
                            .frame(width: playerWidth, height: playerHeight)
                            .accessibilityLabel("Video player for \(video.name)")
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
                PlaybackControlRow(player: player, speed: $playbackSpeed, duration: duration)
                    .padding(.horizontal, Space.margin)
                    .padding(.vertical, Space.sm)
            }
            .playbackKeyboardControls(
                player: player,
                duration: duration,
                isEditingText: isClipNameFocused
            )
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
                .focused($isClipNameFocused)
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
    @State private var player = AVPlayer()
    @State private var playbackSpeed: Float = 1
    @State private var playbackError: String?
    @State private var navigationError: String?

    var body: some View {
        GeometryReader { geometry in
            let sourceAvailable = FileManager.default.fileExists(atPath: clip.videoPath)
            let actionBarHeight: CGFloat = 40
            let playbackBarHeight: CGFloat = sourceAvailable ? 40 : 0
            let playerHeight = max(0, geometry.size.height - actionBarHeight - playbackBarHeight - Space.margin * 2)
            let playerWidth = max(0, geometry.size.width - Space.margin * 2)
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: Space.xxl) {
                        if sourceAvailable {
                            NativeVideoPlayer(player: player)
                                .frame(width: playerWidth, height: playerHeight)
                                .gridProbe("player", area: "clipDetail")
                            HStack(spacing: Space.md) {
                                LabeledContent("Start", value: Timecode.format(clip.start))
                                LabeledContent("End", value: Timecode.format(clip.end))
                            }
                            .gridProbe("range", area: "clipDetail")
                            if let playbackError {
                                Text(playbackError).foregroundStyle(.red)
                            }
                        } else {
                            ContentUnavailableView("Video Unavailable", systemImage: "video.slash", description: Text("The source video could not be found at its saved location."))
                                .gridProbe("unavailable", area: "clipDetail")
                        }
                        if let navigationError {
                            Text(navigationError).foregroundStyle(.red)
                        }
                        if let saveError = model.saveError { Text(saveError).foregroundStyle(.red) }
                    }
                    .padding(Space.margin)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .gridArea("clipDetail")
                }
                HStack(spacing: Space.md) {
                    Button(clip.isDone ? "Mark In Progress" : "Mark as Done", systemImage: clip.isDone ? "arrow.uturn.backward.circle" : "checkmark.circle") {
                        model.toggleDone(clip)
                    }
                    .help(clip.isDone ? "Mark In Progress" : "Mark as Done")
                    .gridProbe("status", area: "clipActions", edge: nil)

                    Button("Go to Video", systemImage: "arrow.right") {
                        navigationError = model.goToVideo(clip)
                    }
                    Spacer()
                }
                .padding(.horizontal, Space.margin)
                .padding(.vertical, Space.sm)
                .gridArea("clipActions")

                if sourceAvailable {
                    PlaybackControlRow(
                        player: player,
                        speed: $playbackSpeed,
                        duration: clip.end - clip.start,
                        playButtonTitle: "Play Clip"
                    )
                    .padding(.horizontal, Space.margin)
                    .padding(.vertical, Space.sm)
                }
            }
            .playbackKeyboardControls(player: player, duration: clip.end - clip.start)
        }
        .navigationTitle(clip.name)
        .task(id: "\(clip.id.uuidString):\(clip.videoPath)") {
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

private struct PlaybackControlRow: View {
    let player: AVPlayer
    @Binding var speed: Float
    let duration: Double?
    var playButtonTitle = "Play"
    @State private var scrubPosition: Double?
    @State private var seekRequestID = 0

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.25)) { _ in
            let rawTime = player.currentTime().seconds
            let elapsed = rawTime.isFinite ? max(0, rawTime) : 0
            let total = duration.flatMap { $0.isFinite && $0 > 0 ? $0 : nil } ?? 0
            let displayedTime = min(scrubPosition ?? elapsed, total)
            let isPlaying = player.timeControlStatus != .paused

            HStack(spacing: Space.sm) {
                Button {
                    if isPlaying {
                        player.pause()
                    } else {
                        if total > 0 && displayedTime >= total {
                            player.seek(to: .zero)
                        }
                        player.play()
                    }
                } label: {
                    Label(isPlaying ? pauseTitle : playButtonTitle,
                          systemImage: isPlaying ? "pause.fill" : "play.fill")
                }
                .help(isPlaying ? pauseTitle : playButtonTitle)

                Slider(
                    value: Binding(
                        get: { displayedTime },
                        set: { scrubPosition = min(max($0, 0), total) }
                    ),
                    in: 0...max(total, 0.01),
                    onEditingChanged: { isEditing in
                        if isEditing {
                            seekRequestID += 1
                            scrubPosition = displayedTime
                        } else if let target = scrubPosition {
                            seekRequestID += 1
                            let requestID = seekRequestID
                            Task { @MainActor in
                                let finished = await player.seek(
                                    to: CMTime(seconds: target, preferredTimescale: 600),
                                    toleranceBefore: .zero,
                                    toleranceAfter: .zero
                                )
                                if finished && requestID == seekRequestID {
                                    scrubPosition = nil
                                }
                            }
                        }
                    }
                )
                .disabled(total == 0)
                .accessibilityLabel("Playback position")

                Text("\(Timecode.format(displayedTime)) / \(Timecode.format(total))")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 104, alignment: .trailing)

                PlaybackSpeedControl(player: player, speed: $speed)
            }
        }
    }

    private var pauseTitle: String {
        playButtonTitle == "Play Clip" ? "Pause Clip" : "Pause"
    }
}

private struct PlaybackKeyboardControls: ViewModifier {
    let player: AVPlayer
    let duration: Double?
    let isEditingText: Bool

    func body(content: Content) -> some View {
        content
            .focusable()
            .onKeyPress(.space) {
                guard !isEditingText else { return .ignored }
                if player.timeControlStatus == .paused {
                    player.play()
                } else {
                    player.pause()
                }
                return .handled
            }
            .onKeyPress(.leftArrow) {
                guard !isEditingText else { return .ignored }
                skip(by: -5)
                return .handled
            }
            .onKeyPress(.rightArrow) {
                guard !isEditingText else { return .ignored }
                skip(by: 5)
                return .handled
            }
    }

    private func skip(by seconds: Double) {
        guard player.currentItem != nil else { return }
        let current = player.currentTime().seconds
        let position = current.isFinite ? max(0, current) : 0
        let itemDuration = player.currentItem?.duration.seconds
        let limit = duration ?? itemDuration.flatMap { $0.isFinite && $0 >= 0 ? $0 : nil }
        let target = max(0, position + seconds)
        let boundedTarget = limit.map { min(target, $0) } ?? target
        player.seek(to: CMTime(seconds: boundedTarget, preferredTimescale: 600))
    }
}

private extension View {
    func playbackKeyboardControls(
        player: AVPlayer,
        duration: Double?,
        isEditingText: Bool = false
    ) -> some View {
        modifier(PlaybackKeyboardControls(player: player, duration: duration, isEditingText: isEditingText))
    }
}

/// AVPlayerView renders the video; PlaybackControlRow provides the shared
/// transport controls for both full videos and saved clips.
/// This bridge avoids a macOS 26 runtime crash in SwiftUI's VideoPlayer.
private struct NativeVideoPlayer: NSViewRepresentable {
    let player: AVPlayer

    func makeNSView(context: Context) -> AVPlayerView {
        let view = AVPlayerView()
        view.controlsStyle = .none
        view.player = player
        return view
    }

    func updateNSView(_ view: AVPlayerView, context: Context) {
        if view.player !== player { view.player = player }
    }
}
