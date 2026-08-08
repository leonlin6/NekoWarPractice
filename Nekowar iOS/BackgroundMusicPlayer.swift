import AVFoundation

final class BackgroundMusicPlayer: NSObject, AVAudioPlayerDelegate {
    static let shared = BackgroundMusicPlayer()

    private enum PlaybackMode {
        case stopped
        case title
        case game
    }

    private let titleTrack = "TitleTheme"
    private let openingTrack = "Snd120"
    private let randomTracks = ["Snd117", "Snd118", "Snd119"]
    private var shuffledTracks: [String] = []
    private var lastRandomTrack: String?
    private var player: AVAudioPlayer?
    private var playbackMode: PlaybackMode = .stopped

    private override init() {
        super.init()
    }

    func startTitleMusic() {
        GameOverSoundPlayer.shared.stop()
        if playbackMode == .title, player?.isPlaying == true {
            return
        }

        stop()
        playbackMode = .title
        activateAudioSession()
        play(track: titleTrack, fileExtension: "mp3", numberOfLoops: -1)
    }

    func startGamePlaylist() {
        GameOverSoundPlayer.shared.stop()
        stop()
        playbackMode = .game
        shuffledTracks.removeAll()
        lastRandomTrack = nil
        activateAudioSession()
        play(track: openingTrack)
    }

    func stop(deactivateAudioSession: Bool = true) {
        playbackMode = .stopped
        player?.delegate = nil
        player?.stop()
        player = nil
        shuffledTracks.removeAll()
        if deactivateAudioSession {
            try? AVAudioSession.sharedInstance().setActive(
                false,
                options: .notifyOthersOnDeactivation
            )
        }
    }

    private func activateAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient, mode: .default)
            try session.setActive(true)
        } catch {
            print("Unable to activate the music audio session: \(error)")
        }
    }

    private func playNextRandomTrack() {
        guard playbackMode == .game else { return }

        if shuffledTracks.isEmpty {
            shuffledTracks = randomTracks.shuffled()
            if let lastRandomTrack,
               shuffledTracks.count > 1,
               shuffledTracks.last == lastRandomTrack {
                shuffledTracks.swapAt(0, shuffledTracks.count - 1)
            }
        }

        guard let nextTrack = shuffledTracks.popLast() else { return }
        lastRandomTrack = nextTrack
        play(track: nextTrack)
    }

    private func play(
        track: String,
        fileExtension: String = "m4a",
        numberOfLoops: Int = 0
    ) {
        guard playbackMode != .stopped else { return }
        guard let url = Bundle.main.url(
            forResource: track,
            withExtension: fileExtension,
            subdirectory: "Audio/Music"
        ) ?? Bundle.main.url(forResource: track, withExtension: fileExtension) else {
            print("Missing background music track: \(track).\(fileExtension)")
            handlePlaybackFailure()
            return
        }

        do {
            let nextPlayer = try AVAudioPlayer(contentsOf: url)
            nextPlayer.delegate = self
            nextPlayer.numberOfLoops = numberOfLoops
            nextPlayer.volume = 0.75
            nextPlayer.prepareToPlay()
            player = nextPlayer

            if !nextPlayer.play() {
                print("Unable to start background music track: \(track).\(fileExtension)")
                handlePlaybackFailure()
            }
        } catch {
            print("Unable to load background music track \(track).\(fileExtension): \(error)")
            handlePlaybackFailure()
        }
    }

    private func handlePlaybackFailure() {
        if playbackMode == .game {
            playNextRandomTrack()
        } else {
            stop()
        }
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        guard player === self.player else { return }
        if playbackMode == .game {
            playNextRandomTrack()
        }
    }

    func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        guard player === self.player, playbackMode != .stopped else { return }
        if let error {
            print("Background music decoding failed: \(error)")
        }
        handlePlaybackFailure()
    }
}
