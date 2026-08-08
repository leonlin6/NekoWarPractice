import AVFoundation

final class GameOverSoundPlayer {
    static let shared = GameOverSoundPlayer()

    private let engine = AVAudioEngine()
    private let playerNode = AVAudioPlayerNode()
    private let gainNode = AVAudioUnitEQ(numberOfBands: 0)
    private var audioFile: AVAudioFile?
    private let gainInDecibels: Float = 24

    private init() {
        engine.attach(playerNode)
        engine.attach(gainNode)
        engine.connect(playerNode, to: gainNode, format: nil)
        engine.connect(gainNode, to: engine.mainMixerNode, format: nil)
        gainNode.globalGain = gainInDecibels
    }

    func play() {
        stop()
        guard let url = Bundle.main.url(
            forResource: "LETITGOSOUND",
            withExtension: "m4a"
        ) else {
            print("Missing Game Over sound: LETITGOSOUND.m4a")
            return
        }

        do {
            let file = try AVAudioFile(forReading: url)
            audioFile = file
            engine.prepare()
            if !engine.isRunning {
                try engine.start()
            }
            playerNode.scheduleFile(file, at: nil)
            playerNode.play()
        } catch {
            print("Unable to play Game Over sound: \(error)")
        }
    }

    func stop() {
        playerNode.stop()
        audioFile = nil
    }
}
