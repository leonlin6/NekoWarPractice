import SpriteKit

// MARK: - Generic spritesheet slicer
struct SpriteSheet {
    let texture: SKTexture
    let rows: Int
    let columns: Int
    let frameSize: CGSize

    init(imageNamed: String, rows: Int, columns: Int, frameSize: CGSize) {
        let tex = SKTexture(imageNamed: imageNamed)
        tex.filteringMode = .nearest
        self.texture = tex
        self.rows = rows
        self.columns = columns
        self.frameSize = frameSize
    }

    func frame(row: Int, col: Int) -> SKTexture {
        let texSize = texture.size()
        let w = frameSize.width / texSize.width
        let h = frameSize.height / texSize.height
        let x = CGFloat(col) * w
        let y = 1.0 - h - CGFloat(row) * h // convert from top-left row index to SpriteKit UV
        let rect = CGRect(x: x, y: y, width: w, height: h)
        let sub = SKTexture(rect: rect, in: texture)
        sub.filteringMode = .nearest
        return sub
    }

    func framesInRow(_ row: Int, count: Int) -> [SKTexture] {
        let c = min(count, columns)
        return (0..<c).map { frame(row: row, col: $0) }
    }
}

// MARK: - TANK Animation Integration
extension Unit {

    // Defaults (adjust later if needed)
    private var tankSheetName: String { "TANK_sheet" }
    private var tankRows: Int { 5 } // WAIT, WALK, ATTACK, ATTACK_EFFECT, HIT
    private var tankColumns: Int { 8 }
    private var tankFrameSize: CGSize { CGSize(width: 256, height: 256) }

    private var tankWaitCount: Int { 8 }
    private var tankWalkCount: Int { 8 }
    private var tankAttackCount: Int { 8 }
    private var tankEffectCount: Int { 8 }
    private var tankHitCount: Int { 8 }

    private var tankWaitFPS: Double { 0.12 }
    private var tankWalkFPS: Double { 0.10 }
    private var tankAttackFPS: Double { 0.10 }
    private var tankEffectFPS: Double { 0.08 }
    private var tankHitFPS: Double { 0.08 }

    // Create/find sprites under bodies
    fileprivate func ensureTankSpritesBuilt() {
        let moveContainer = tank_moveBodyNode()
        let attackContainer = tank_attackBodyNode()
        
        if moveContainer.childNode(withName: "tankMoveSprite") == nil {
            let s = SKSpriteNode()
            s.name = "tankMoveSprite"
            s.zPosition = 10
            s.size = tankFrameSize
            moveContainer.addChild(s)
        }
        if attackContainer.childNode(withName: "tankAttackSprite") == nil {
            let s = SKSpriteNode()
            s.name = "tankAttackSprite"
            s.zPosition = 10
            s.size = tankFrameSize
            attackContainer.addChild(s)
        }
    }

    fileprivate func tankMoveSprite() -> SKSpriteNode? {
        tank_moveBodyNode().childNode(withName: "tankMoveSprite") as? SKSpriteNode
    }

    fileprivate func tankAttackSprite() -> SKSpriteNode? {
        tank_attackBodyNode().childNode(withName: "tankAttackSprite") as? SKSpriteNode
    }

    // Cache frames
    private struct TankFramesCache {
        static var didLoad = false
        static var wait: [SKTexture] = []
        static var walk: [SKTexture] = []
        static var attack: [SKTexture] = []
        static var effect: [SKTexture] = []
        static var hit: [SKTexture] = []
    }

    fileprivate func ensureTankFramesLoaded() {
        guard !TankFramesCache.didLoad else { return }
        let sheet = SpriteSheet(imageNamed: tankSheetName, rows: tankRows, columns: tankColumns, frameSize: tankFrameSize)
        TankFramesCache.wait   = sheet.framesInRow(0, count: tankWaitCount)
        TankFramesCache.walk   = sheet.framesInRow(1, count: tankWalkCount)
        TankFramesCache.attack = sheet.framesInRow(2, count: tankAttackCount)
        TankFramesCache.effect = sheet.framesInRow(3, count: tankEffectCount)
        TankFramesCache.hit    = sheet.framesInRow(4, count: tankHitCount)
        TankFramesCache.didLoad = true
    }

    // Public TANK controls (call these from Unit's existing state methods)
    func tankPlayWait(direction: CGFloat) {
        ensureTankSpritesBuilt()
        ensureTankFramesLoaded()
        tank_setStateIdle()
        tank_showMoveBody()

        guard let sprite = tankMoveSprite() else { return }
        sprite.removeAllActions()
        sprite.xScale = abs(sprite.xScale) * (direction < 0 ? -1 : 1)

        let frames = TankFramesCache.wait
        if let first = frames.first { sprite.texture = first }
        if frames.count >= 2 {
            let anim = SKAction.repeatForever(SKAction.animate(with: frames, timePerFrame: tankWaitFPS))
            sprite.run(anim, withKey: "tank_wait")
        }
    }

    func tankPlayWalk(direction: CGFloat) {
        ensureTankSpritesBuilt()
        ensureTankFramesLoaded()
        tank_setStateWalking()
        tank_showMoveBody()

        guard let sprite = tankMoveSprite() else { return }
        sprite.removeAllActions()
        sprite.xScale = abs(sprite.xScale) * (direction < 0 ? -1 : 1)

        let frames = TankFramesCache.walk
        if let first = frames.first { sprite.texture = first }
        if frames.count >= 2 {
            let anim = SKAction.repeatForever(SKAction.animate(with: frames, timePerFrame: tankWalkFPS))
            sprite.run(anim, withKey: "tank_walk")
        }
    }

    func tankPlayAttackStance(direction: CGFloat) {
        ensureTankSpritesBuilt()
        ensureTankFramesLoaded()
        tank_setStateAttacking()
        tank_showAttackBody()

        guard let sprite = tankAttackSprite() else { return }
        sprite.removeAllActions()
        sprite.xScale = abs(sprite.xScale) * (direction < 0 ? -1 : 1)

        let frames = TankFramesCache.attack
        if let first = frames.first { sprite.texture = first }
        if frames.count >= 2 {
            let once = SKAction.animate(with: frames, timePerFrame: tankAttackFPS)
            let hold = SKAction.wait(forDuration: 0.15)
            sprite.run(SKAction.repeatForever(SKAction.sequence([once, hold])), withKey: "tank_attack_stance")
        }
    }

    func tankPlayAttack(direction: CGFloat, targetPosition: CGPoint?) {
        ensureTankSpritesBuilt()
        ensureTankFramesLoaded()
        tank_setStateAttacking()
        tank_showAttackBody()

        guard let sprite = tankAttackSprite() else { return }
        sprite.removeAllActions()
        sprite.xScale = abs(sprite.xScale) * (direction < 0 ? -1 : 1)

        let frames = TankFramesCache.attack
        if let first = frames.first { sprite.texture = first }
        if frames.count >= 2 {
            let play = SKAction.animate(with: frames, timePerFrame: tankAttackFPS)
            let fire = SKAction.run { [weak self] in
                self?.tankPlayAttackEffect(direction: direction, targetPosition: targetPosition)
            }
            let backToStance = SKAction.run { [weak self] in
                self?.tankPlayAttackStance(direction: direction)
            }
            sprite.run(SKAction.sequence([play, fire, backToStance]), withKey: "tank_attack_once")
        } else {
            tankPlayAttackEffect(direction: direction, targetPosition: targetPosition)
            tankPlayAttackStance(direction: direction)
        }
    }

    private func tankPlayAttackEffect(direction: CGFloat, targetPosition: CGPoint?) {
        ensureTankFramesLoaded()
        let effect = SKSpriteNode()
        effect.zPosition = 20
        effect.size = tankFrameSize
        let localStart = CGPoint(x: 40 * direction, y: 16)
        tank_addEffectNode(effect, localStart: localStart)

        let frames = TankFramesCache.effect
        let mid = max(1, frames.count / 2)
        let flyFrames = Array(frames.prefix(mid))
        let boomFrames = Array(frames.suffix(from: mid))

        if let first = frames.first { effect.texture = first }

        let destinationX: CGFloat
        if let targetPosition { destinationX = targetPosition.x } else { destinationX = effect.position.x + direction * 220 }
        let move = SKAction.moveTo(x: destinationX, duration: max(0.2, Double(max(1, flyFrames.count)) * tankEffectFPS))

        let fly: SKAction = flyFrames.count >= 2 ? SKAction.animate(with: flyFrames, timePerFrame: tankEffectFPS) : SKAction.wait(forDuration: 0.05)
        let explode: SKAction = boomFrames.count >= 2 ? SKAction.animate(with: boomFrames, timePerFrame: tankEffectFPS) : SKAction.wait(forDuration: 0.05)

        effect.run(SKAction.sequence([
            SKAction.group([fly, move]),
            explode,
            .removeFromParent()
        ]))
    }

    func tankPlayHit(direction: CGFloat) {
        ensureTankSpritesBuilt()
        ensureTankFramesLoaded()
        tank_showMoveBody()

        guard let sprite = tankMoveSprite() else { return }
        sprite.removeAllActions()
        sprite.xScale = abs(sprite.xScale) * (direction < 0 ? -1 : 1)

        let frames = TankFramesCache.hit
        if let first = frames.first { sprite.texture = first }
        if frames.count >= 2 {
            let once = SKAction.animate(with: frames, timePerFrame: tankHitFPS)
            sprite.run(once, withKey: "tank_hit_once")
        }
        playHitFlash()
    }
}
