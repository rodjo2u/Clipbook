import AVFoundation
import Foundation

/// Creates an in-memory timeline for a saved range. The composition refers
/// to the source file; it never exports or copies video data.
public enum ClipPlayback {
    @MainActor
    public static func makeItem(for clip: SavedClip) async throws -> AVPlayerItem {
        let asset = AVURLAsset(url: URL(fileURLWithPath: clip.videoPath),
                               options: [AVURLAssetPreferPreciseDurationAndTimingKey: true])
        let sourceDuration = try await asset.load(.duration).seconds
        guard ClipValidation.message(name: clip.name, start: clip.start, end: clip.end,
                                     duration: sourceDuration) == nil else {
            throw ClipPlaybackError.invalidRange
        }

        let range = CMTimeRange(
            start: CMTime(seconds: clip.start, preferredTimescale: 600),
            end: CMTime(seconds: clip.end, preferredTimescale: 600)
        )
        let composition = AVMutableComposition()
        try await composition.insertTimeRange(range, of: asset, at: .zero)

        // Composition insertion does not copy track display properties.
        // Preserve portrait and rotated videos' orientation.
        if let sourceVideo = try await asset.loadTracks(withMediaType: .video).first {
            let transform = try await sourceVideo.load(.preferredTransform)
            for track in composition.tracks(withMediaType: .video) {
                track.preferredTransform = transform
            }
        }
        return AVPlayerItem(asset: composition)
    }
}

public enum ClipPlaybackError: Error {
    case invalidRange
}
