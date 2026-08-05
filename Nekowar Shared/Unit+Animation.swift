#if false // Disabled to resolve redeclaration and SKNode texture issues. Will re-enable after integrating with Unit's actual implementation.
import SpriteKit

// MARK: - Unit Animation Extension
extension Unit {
    // Publicly adjustable defaults
    static var animationAtlasName: String? = "Unit" // set to nil to load standalone PNGs
    static var walkFrameCount: Int = 8
    static var attackFrameCount: Int = 8
    static var walkTimePerFrame: Double = 0.10
    static var attackTimePerFrame: Double = 0.08
    static var walkBaseName: String = "walk_"
    static var attackBaseName: String = "attack_"

    private struct AnimationStorage {
        static var walkFrames: [SKTexture] = []
        static var attackFrames: [SKTexture] = []
        static var didLoad = false
    }

    private enum AnimState: Equatable { case idle, walk, attack }

    private var currentAnimState: AnimState {
        get { userData?["anim_state"] as? AnimState ?? .idle }
        set {
            if userData == nil { userData = NSMutableDictionary() }
            userData?["anim_state"] = newValue
        }
    }

    private func ensureAnimationsLoaded() {
        guard !AnimationStorage.didLoad else { return }
        let atlasName = Unit.animationAtlasName
        let hasAtlas: Bool = {
            guard let name = atlasName, !name.isEmpty else { return false }
            let atlas = SKTextureAtlas(named: name)
            return !atlas.textureNames.isEmpty
        }()

        func loadFrames(base: String, count: Int) -> [SKTexture] {
            if hasAtlas, let name = atlasName {
                let atlas = SKTextureAtlas(named: name)
                let frames = (1...max(0, count)).compactMap { atlas.textureNamed("\(base)\($0)") }
                frames.forEach { $0.filteringMode = .nearest }
                return frames
            } else {
                let frames = (1...max(0, count)).compactMap { SKTexture(imageNamed: "\(base)\($0)") }
                frames.forEach { $0.filteringMode = .nearest }
                return frames
            }
        }

        AnimationStorage.walkFrames = loadFrames(base: Unit.walkBaseName, count: Unit.walkFrameCount)
        AnimationStorage.attackFrames = loadFrames(base: Unit.attackBaseName, count: Unit.attackFrameCount)
        AnimationStorage.didLoad = true
    }

    // MARK: - Public API used by GameScene
    func playWalk(direction: CGFloat) {
        ensureAnimationsLoaded()
        // Flip based on direction (SpriteKit default right-facing = +x). Here: player uses -1 to move left.
        xScale = abs(xScale) * (direction < 0 ? -1 : 1)

        if currentAnimState == .walk { return }
        removeAction(forKey: "attack")
        removeAction(forKey: "walk")

        if let first = AnimationStorage.walkFrames.first { texture = first }
        currentAnimState = .walk

        if AnimationStorage.walkFrames.count >= 2 {
            let anim = SKAction.repeatForever(.animate(with: AnimationStorage.walkFrames,
                                                       timePerFrame: Unit.walkTimePerFrame,
                                                       resize: false,
                                                       restore: false))
            run(anim, withKey: "walk")
        } else {
            // No frames available; stay on current texture
        }
    }

    func playAttackStance(direction: CGFloat) {
        ensureAnimationsLoaded()
        xScale = abs(xScale) * (direction < 0 ? -1 : 1)

        if currentAnimState == .attack { return }
        removeAction(forKey: "walk")
        removeAction(forKey: "attack")

        if let first = AnimationStorage.attackFrames.first { texture = first }
        currentAnimState = .attack

        if AnimationStorage.attackFrames.count >= 2 {
            let once = SKAction.animate(with: AnimationStorage.attackFrames,
                                        timePerFrame: Unit.attackTimePerFrame,
                                        resize: false,
                                        restore: false)
            let hold = SKAction.wait(forDuration: 0.15)
            let loop = SKAction.repeatForever(SKAction.sequence([once, hold]))
            run(loop, withKey: "attack")
        } else {
            // No frames available; hold the stance
        }
    }
}
#endif
