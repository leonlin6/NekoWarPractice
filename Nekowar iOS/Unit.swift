import UIKit
import SpriteKit

enum Team {
    case player
    case enemy
}

struct UnitKind: Hashable {
    let id: String

    static let cat = UnitKind(knownID: "cat")
    static let tank = UnitKind(knownID: "tank")
    static let ninja = UnitKind(knownID: "ninja")
    static let wizard = UnitKind(knownID: "wizard")
    static let giant = UnitKind(knownID: "giant")
    static let enemyGrunt = UnitKind(knownID: "enemyGrunt")
    static let enemyBrute = UnitKind(knownID: "enemyBrute")

    static var playerKinds: [UnitKind] {
        UnitDefinitionCatalog.playerDefinitions.map { UnitKind(knownID: $0.id) }
    }

    init?(definitionID: String) {
        guard let definition = UnitDefinitionCatalog.definition(id: definitionID) else { return nil }
        id = definition.id
    }

    private init(knownID: String) { id = knownID }

    private var definition: UnitDefinition {
        UnitDefinitionCatalog.definition(id: id)
            ?? UnitDefinitionCatalog.definitions[0]
    }

    var visualPreset: UnitVisualPreset { definition.visualPreset }
    var visualKind: UnitKind {
        switch visualPreset {
        case .cat: return .cat
        case .tank: return .tank
        case .ninja: return .ninja
        case .wizard: return .wizard
        case .giant: return .giant
        case .enemyGrunt: return .enemyGrunt
        case .enemyBrute: return .enemyBrute
        }
    }
    var displayName: String { definition.displayName }
    var buttonImageName: String { definition.buttonImageName }
    var isPlayerSummon: Bool { definition.isPlayer }
    var maxHP: Int { definition.maxHP }
    var attack: Int { definition.attack }
    var attackInterval: TimeInterval { definition.attackInterval }
    var moveSpeed: CGFloat { CGFloat(definition.moveSpeed) }
    var range: CGFloat { CGFloat(definition.range) }
    var cost: Int { definition.cost }
    var cooldown: TimeInterval { definition.cooldown }
    var attackEffectFrameCount: Int { definition.attackEffectFrameCount }
    var attackEffectFrameDuration: TimeInterval { definition.attackEffectFrameDuration }

    var attackEffectOffsetX: CGFloat {
        switch visualPreset {
        case .cat: return 24
        case .tank: return 30
        case .ninja: return 42
        case .wizard: return 46
        // Mouth is about 40 pt from center; a 132 pt flame centered at 96 pt
        // places its near edge at 30 pt, overlapping the mouth by about 10 pt.
        case .giant: return 96
        case .enemyGrunt: return 24
        case .enemyBrute: return 70
        }
    }

    var attackEffectSize: CGSize {
        switch visualPreset {
        case .cat: return CGSize(width: 84, height: 84)
        case .tank: return CGSize(width: 108, height: 108)
        case .ninja: return CGSize(width: 86, height: 86)
        case .wizard: return CGSize(width: 112, height: 112)
        case .giant: return CGSize(width: 132, height: 132)
        case .enemyBrute: return CGSize(width: 132, height: 132)
        default: return CGSize(width: 42, height: 42)
        }
    }

    /// Whether this unit's attack hits every enemy inside a radius rather than a single target.
    var isAreaAttacker: Bool { visualPreset == .giant }

    /// AOE radius, derived from the attack animation's own effect footprint
    /// (`attackEffectSize`) so the hit area always matches what's shown on screen.
    var attackAreaRadius: CGFloat {
        max(attackEffectSize.width, attackEffectSize.height) / 2
    }
}

final class HealthBar: SKNode {
    private let bg: SKShapeNode
    private let bar: SKShapeNode
    private let width: CGFloat
    private let height: CGFloat

    init(width: CGFloat = 28, height: CGFloat = 4, color: SKColor = .systemGreen) {
        self.width = width
        self.height = height
        self.bg = SKShapeNode(rectOf: CGSize(width: width, height: height), cornerRadius: height/2)
        self.bar = SKShapeNode(rectOf: CGSize(width: width, height: height), cornerRadius: height/2)
        super.init()
        bg.fillColor = .black.withAlphaComponent(0.15)
        bg.strokeColor = .clear
        bar.fillColor = color
        bar.strokeColor = .clear
        bar.position = CGPoint(x: -(width/2) + (width/2), y: 0)
        bar.zPosition = 1
        addChild(bg)
        addChild(bar)
        setProgress(1)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setProgress(_ p: CGFloat) {
        let clamped = max(0, min(1, p))
        bar.xScale = clamped
        bar.position.x = -(width/2) + (width * clamped)/2
        if clamped > 0.5 { bar.fillColor = .systemGreen }
        else if clamped > 0.25 { bar.fillColor = .systemOrange }
        else { bar.fillColor = .systemRed }
    }
}

final class Unit: SKNode {
    private enum VisualState {
        case idle
        case walking
        case attacking
        case dead
    }

    let team: Team
    let kind: UnitKind

    let maxHP: Int
    private(set) var hp: Int
    let attack: Int
    let attackInterval: TimeInterval
    let moveSpeed: CGFloat
    let range: CGFloat

    private(set) var isDead: Bool = false
    private var lastAttackTime: TimeInterval = 0
    private var visualState: VisualState = .idle
    private var facingDirection: CGFloat = 1
    let body: SKNode
    private let moveBody: SKNode
    private let attackBody: SKNode
    private let moveSprite: SKSpriteNode?
    private let attackSprite: SKSpriteNode?
    private let attackEffectNode: SKNode
    private let attackEffectFrames: [SKNode]
    let healthBar: HealthBar

    private static let catWalkTextureNames = (1...6).map { "cat_walk_\($0)" }
    private static let catAttackTextureNames = (1...4).map { "cat_attack_\($0)" }
    private static let catWalkTextures = makeTextures(named: catWalkTextureNames)
    private static let catAttackTextures = makeTextures(named: catAttackTextureNames)
    private static let catWalkDisplaySize = CGSize(width: 54, height: 54)
    private static let catWalkDisplayOffset = CGPoint.zero
    private static let tankWaitTextures = makeTextures(named: (1...5).map { "tank_wait_\($0)" })
    private static let tankWalkTextures = makeTextures(named: (1...3).map { "tank_walk_\($0)" })
    private static let tankAttackTextures = makeTextures(named: (1...3).map { "tank_attack_\($0)" })
    private static let tankHitTextures = makeTextures(named: (1...5).map { "tank_hit_\($0)" })
    private static let tankDeathTexture = makeTextures(named: ["tank_hit_5"]).first
    private static let ninjaWalkTextureNames = [1, 3, 5].map { "ninja_walk_\($0)" }
    private static let ninjaAttackTextureNames = (1...5).map { "ninja_attack_\($0)" }
    private static let ninjaHitTextureNames = (1...5).map { "ninja_hit_\($0)" }
    private static let ninjaWalkTextures = makeTextures(named: ninjaWalkTextureNames)
    private static let ninjaAttackTextures = makeTextures(named: ninjaAttackTextureNames)
    private static let ninjaHitTextures = makeTextures(named: ninjaHitTextureNames)
    private static let ninjaDeathTexture = makeTextures(named: ["ninja_hit_5"]).first
    private static let wizardIdleTextures = makeTextures(named: (1...5).map { "wizard_idle_\($0)" })
    private static let wizardWalkTextures = makeTextures(named: (1...4).map { "wizard_walk_\($0)" })
    private static let wizardAttackTextures = makeTextures(named: (1...5).map { "wizard_attack_\($0)" })
    private static let wizardHitTextures = makeTextures(named: (1...5).map { "wizard_hit_\($0)" })
    private static let wizardDeathTexture = makeTextures(named: ["wizard_hit_5"]).first
    private static let giantWaitTextures = makeTextures(named: (1...3).map { "giant_wait_\($0)" })
    private static let giantWalkTextures = makeTextures(named: (1...3).map { "giant_walk_\($0)" })
    private static let giantAttackTextures = makeTextures(named: (1...3).map { "giant_attack_\($0)" })
    private static let giantHitTextures = makeTextures(named: (1...3).map { "giant_hit_\($0)" })
    private static let giantDeathTexture = makeTextures(named: ["giant_hit_3"]).first
    private static let enemyBruteWaitTextures = makeTextures(named: (1...5).map { "enemy_brute_wait_\($0)" })
    private static let enemyBruteWalkTextures = makeTextures(named: (1...5).map { "enemy_brute_walk_\($0)" })
    private static let enemyBruteAttackTextures = makeTextures(named: (1...5).map { "enemy_brute_attack_\($0)" })
    private static let enemyBruteHitTextures = makeTextures(named: (1...5).map { "enemy_brute_hit_\($0)" })
    private static let enemyBruteDeathTexture = makeTextures(named: ["enemy_brute_hit_5"]).first
    private static let soulParticleTexture = makeSoulParticleTexture()
    static var showsCombatDebugBounds = false

    init(
        team: Team,
        kind: UnitKind,
        enemyConfiguration: EnemyUnitConfiguration? = nil
    ) {
        self.team = team
        self.kind = kind
        if team == .enemy, let enemyConfiguration {
            let resolvedMaxHP = max(1, enemyConfiguration.maxHP ?? kind.maxHP)
            self.maxHP = resolvedMaxHP
            self.hp = resolvedMaxHP
            self.attack = max(0, enemyConfiguration.attack ?? kind.attack)
            self.attackInterval = max(0, enemyConfiguration.attackInterval ?? kind.attackInterval)
            self.moveSpeed = max(0, CGFloat(enemyConfiguration.moveSpeed ?? Double(kind.moveSpeed)))
            self.range = max(0, CGFloat(enemyConfiguration.range ?? Double(kind.range)))
        } else {
            self.maxHP = kind.maxHP
            self.hp = kind.maxHP
            self.attack = kind.attack
            self.attackInterval = kind.attackInterval
            self.moveSpeed = kind.moveSpeed
            self.range = kind.range
        }

        // Visuals
        self.body = SKNode()
        self.moveBody = SKNode()
        self.attackBody = SKNode()
        self.attackEffectNode = SKNode()
        if team == .player {
            Unit.buildPlayerMove(kind: kind.visualKind, into: moveBody)
            Unit.buildPlayerAttack(kind: kind.visualKind, into: attackBody)
        } else {
            Unit.buildEnemyMove(kind: kind.visualKind, into: moveBody)
            Unit.buildEnemyAttack(kind: kind.visualKind, into: attackBody)
        }
        self.moveSprite = Unit.firstSprite(in: moveBody)
        self.attackSprite = Unit.firstSprite(in: attackBody)
        attackBody.isHidden = true
        self.attackEffectFrames = Unit.buildAttackEffectFrames(for: kind.visualKind)
        self.healthBar = HealthBar(width: kind.healthBarWidth, height: kind.healthBarHeight)
        super.init()
        moveSprite?.anchorPoint = kind.spriteAnchorPoint
        attackSprite?.anchorPoint = kind.spriteAnchorPoint
        body.addChild(moveBody)
        body.addChild(attackBody)
        attackEffectNode.position = CGPoint(x: kind.visualKind.attackEffectOffsetX, y: 0)
        attackEffectNode.zPosition = 10
        attackEffectNode.isHidden = true
        for frame in attackEffectFrames {
            frame.isHidden = true
            attackEffectNode.addChild(frame)
        }
        body.addChild(attackEffectNode)
        body.setScale(kind.visualScale)
        addChild(body)
        if Unit.showsCombatDebugBounds {
            let hitRange = SKShapeNode(rectOf: kind.combatSize)
            hitRange.strokeColor = team == .player ? .systemBlue : .systemRed
            hitRange.fillColor = hitRange.strokeColor.withAlphaComponent(0.10)
            hitRange.lineWidth = 2
            hitRange.zPosition = 100
            addChild(hitRange)
        }
        healthBar.position = CGPoint(x: 0, y: kind.healthBarOffsetY)
        addChild(healthBar)
        playIdle()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    // MARK: - Visual Builders (placeholder art)
    private static func buildPlayerMove(kind: UnitKind, into parent: SKNode) {
        if kind == .cat, addAssetSprite(named: "cat_walk_1", size: kind.artSize, into: parent) { return }
        if kind == .tank, addAssetSprite(named: "tank_wait_1", size: kind.artSize, into: parent) { return }
        if kind == .ninja, addAssetSprite(named: "ninja_walk_1", size: kind.artSize, into: parent) { return }
        if kind == .wizard, addAssetSprite(named: "wizard_walk_1", size: kind.artSize, into: parent) { return }
        if kind == .giant, addAssetSprite(named: "giant_wait_1", size: kind.artSize, into: parent) { return }
        if addAssetSprite(named: kind.moveAssetName, size: kind.artSize, into: parent) { return }
        buildCatMove(into: parent, color: kind.playerColor)
        addKindBadge(kind: kind, to: parent)
    }

    private static func buildPlayerAttack(kind: UnitKind, into parent: SKNode) {
        if kind == .cat, addAssetSprite(named: "cat_attack_1", size: kind.attackArtSize, into: parent) { return }
        if kind == .tank, addAssetSprite(named: "tank_attack_1", size: kind.attackArtSize, into: parent) { return }
        if kind == .ninja, addAssetSprite(named: "ninja_attack_1", size: kind.attackArtSize, into: parent) { return }
        if kind == .wizard, addAssetSprite(named: "wizard_attack_1", size: kind.attackArtSize, into: parent) { return }
        if kind == .giant, addAssetSprite(named: "giant_attack_1", size: kind.attackArtSize, into: parent) { return }
        if addAssetSprite(named: kind.attackAssetName, size: kind.attackArtSize, into: parent) { return }
        buildCatAttack(into: parent, color: kind.playerColor)
        addKindBadge(kind: kind, to: parent)
    }

    private static func buildEnemyMove(kind: UnitKind, into parent: SKNode) {
        if addAssetSprite(named: kind.moveAssetName, size: kind.artSize, into: parent) { return }
        buildDogMove(into: parent, color: .systemRed)
    }

    private static func buildEnemyAttack(kind: UnitKind, into parent: SKNode) {
        if addAssetSprite(named: kind.attackAssetName, size: kind.artSize, into: parent) { return }
        buildDogAttack(into: parent, color: .systemRed)
    }

    @discardableResult
    private static func addAssetSprite(named assetName: String, size: CGSize, into parent: SKNode) -> Bool {
        guard let image = UIImage(named: assetName) else { return false }
        let sprite = SKSpriteNode(texture: SKTexture(image: image))
        sprite.size = size
        sprite.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        sprite.position = .zero
        sprite.zPosition = 0
        parent.addChild(sprite)
        return true
    }

    private static func makeTextures(named names: [String]) -> [SKTexture] {
        let textures = names.compactMap { name -> SKTexture? in
            guard let image = UIImage(named: name) else { return nil }
            let texture = SKTexture(image: image)
            texture.filteringMode = .linear
            return texture
        }
        return textures
    }

    private static func makeSoulParticleTexture() -> SKTexture {
        let size = CGSize(width: 14, height: 14)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { context in
            let cgContext = context.cgContext
            let colors = [
                UIColor.white.withAlphaComponent(0).cgColor,
                UIColor.white.withAlphaComponent(0.95).cgColor
            ] as CFArray
            guard let gradient = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: colors,
                locations: [0, 1]
            ) else { return }
            cgContext.drawRadialGradient(
                gradient,
                startCenter: CGPoint(x: size.width / 2, y: size.height / 2),
                startRadius: size.width / 2,
                endCenter: CGPoint(x: size.width / 2, y: size.height / 2),
                endRadius: 0,
                options: []
            )
        }
        let texture = SKTexture(image: image)
        texture.filteringMode = .linear
        return texture
    }

    private static func firstSprite(in node: SKNode) -> SKSpriteNode? {
        if let sprite = node as? SKSpriteNode { return sprite }
        for child in node.children {
            if let sprite = firstSprite(in: child) { return sprite }
        }
        return nil
    }

    private static func addKindBadge(kind: UnitKind, to parent: SKNode) {
        let badge = SKLabelNode(fontNamed: "Avenir-Heavy")
        badge.text = kind.badgeText
        badge.fontSize = 8
        badge.fontColor = .black
        badge.position = CGPoint(x: 0, y: -18)
        parent.addChild(badge)
    }

    private static func buildCatMove(into parent: SKNode, color: SKColor) {
        let body = SKShapeNode(rectOf: CGSize(width: 24, height: 18), cornerRadius: 6)
        body.fillColor = color
        body.strokeColor = .black
        body.lineWidth = 2
        let earL = SKShapeNode(path: {
            let p = UIBezierPath()
            p.move(to: .zero)
            p.addLine(to: CGPoint(x: -6, y: 10))
            p.addLine(to: CGPoint(x: 0, y: 8))
            p.close()
            return p.cgPath
        }())
        earL.fillColor = color
        earL.strokeColor = .black
        earL.lineWidth = 2
        earL.position = CGPoint(x: -6, y: 8)
        let earR = earL.copy() as! SKShapeNode
        earR.position.x = 6
        let eyeL = SKShapeNode(circleOfRadius: 1.5)
        eyeL.fillColor = .black
        eyeL.position = CGPoint(x: -4, y: 2)
        let eyeR = SKShapeNode(circleOfRadius: 1.5)
        eyeR.fillColor = .black
        eyeR.position = CGPoint(x: 4, y: 2)
        parent.addChild(body)
        parent.addChild(earL)
        parent.addChild(earR)
        parent.addChild(eyeL)
        parent.addChild(eyeR)
    }

    private static func buildCatAttack(into parent: SKNode, color: SKColor) {
        buildCatMove(into: parent, color: color)

        let paw = SKShapeNode(rectOf: CGSize(width: 10, height: 5), cornerRadius: 2)
        paw.fillColor = color
        paw.strokeColor = .black
        paw.lineWidth = 2
        paw.position = CGPoint(x: 15, y: -4)
        parent.addChild(paw)

        let slash = SKShapeNode(rectOf: CGSize(width: 3, height: 18), cornerRadius: 1)
        slash.fillColor = .systemYellow
        slash.strokeColor = .clear
        slash.zRotation = -.pi / 5
        slash.position = CGPoint(x: 22, y: 0)
        parent.addChild(slash)
    }

    private static func buildDogMove(into parent: SKNode, color: SKColor) {
        let body = SKShapeNode(rectOf: CGSize(width: 26, height: 20), cornerRadius: 6)
        body.fillColor = color
        body.strokeColor = .black
        body.lineWidth = 2
        let ear = SKShapeNode(rectOf: CGSize(width: 6, height: 10), cornerRadius: 2)
        ear.fillColor = color.darker(by: 0.1)
        ear.strokeColor = .black
        ear.lineWidth = 2
        ear.position = CGPoint(x: 8, y: 6)
        let eye = SKShapeNode(circleOfRadius: 1.5)
        eye.fillColor = .black
        eye.position = CGPoint(x: -4, y: 2)
        parent.addChild(body)
        parent.addChild(ear)
        parent.addChild(eye)
    }

    private static func buildDogAttack(into parent: SKNode, color: SKColor) {
        buildDogMove(into: parent, color: color)

        let jaw = SKShapeNode(rectOf: CGSize(width: 12, height: 7), cornerRadius: 3)
        jaw.fillColor = color.darker(by: 0.08)
        jaw.strokeColor = .clear
        jaw.position = CGPoint(x: -16, y: -3)
        parent.addChild(jaw)

        let hitMark = SKShapeNode(rectOf: CGSize(width: 4, height: 16), cornerRadius: 1)
        hitMark.fillColor = .systemYellow
        hitMark.strokeColor = .clear
        hitMark.zRotation = .pi / 4
        hitMark.position = CGPoint(x: -25, y: 2)
        parent.addChild(hitMark)
    }

    private static func buildAttackEffectFrames(for kind: UnitKind) -> [SKNode] {
        if kind == .cat {
            return (1...5).compactMap { index in
                makeAssetEffectFrame(named: "cat_attack_effect_\(index)", size: kind.attackEffectSize)
            }
        }
        if kind == .enemyBrute {
            return (1...5).compactMap { index in
                makeAssetEffectFrame(named: "enemy_brute_attack_effect_\(index)", size: kind.attackEffectSize)
            }
        }
        if kind == .tank {
            return (1...3).compactMap { index in
                makeAssetEffectFrame(named: "tank_attack_effect_\(index)", size: kind.attackEffectSize)
            }
        }
        if kind == .ninja {
            return (1...2).compactMap { index in
                makeAssetEffectFrame(named: "ninja_attack_effect_\(index)", size: kind.attackEffectSize)
            }
        }
        if kind == .wizard {
            return (1...5).compactMap { index in
                makeAssetEffectFrame(named: "wizard_attack_effect_\(index)", size: kind.attackEffectSize)
            }
        }
        if kind == .giant {
            return (1...3).compactMap { index in
                makeAssetEffectFrame(named: "giant_attack_effect_\(index)", size: kind.attackEffectSize)
            }
        }
        return (0..<kind.attackEffectFrameCount).map { index in
            makeAttackEffectFrame(kind: kind, index: index, total: kind.attackEffectFrameCount)
        }
    }

    private static func makeAssetEffectFrame(named assetName: String, size: CGSize) -> SKNode? {
        guard let image = UIImage(named: assetName) else { return nil }
        let texture = SKTexture(image: image)
        texture.filteringMode = .linear
        let sprite = SKSpriteNode(texture: texture)
        sprite.size = size
        sprite.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        sprite.position = .zero
        return sprite
    }

    private static func makeAttackEffectFrame(kind: UnitKind, index: Int, total: Int) -> SKNode {
        let frame = SKNode()
        let t = CGFloat(index + 1) / CGFloat(total)

        switch kind.visualPreset {
        case .cat:
            for i in 0..<3 {
                let claw = SKShapeNode(path: {
                    let p = UIBezierPath()
                    p.move(to: CGPoint(x: -2, y: -11 - 2 * t))
                    p.addCurve(to: CGPoint(x: 8 + 13 * t, y: 11 + 3 * t),
                               controlPoint1: CGPoint(x: 3 + 5 * t, y: -7),
                               controlPoint2: CGPoint(x: 2 + 11 * t, y: 7))
                    return p.cgPath
                }())
                claw.strokeColor = SKColor(red: 1.0, green: 0.86, blue: 0.08, alpha: 1 - 0.12 * t)
                claw.lineWidth = 3.5 - 0.4 * t
                claw.lineCap = .round
                claw.glowWidth = 1.5
                claw.zRotation = -.pi / 9
                claw.position = CGPoint(x: 4 * t + CGFloat(i) * 3, y: CGFloat(i - 1) * 8)
                frame.addChild(claw)
            }

            let spark = SKShapeNode(circleOfRadius: 3 + 4 * t)
            spark.fillColor = SKColor.white.withAlphaComponent(0.45)
            spark.strokeColor = .clear
            spark.position = CGPoint(x: 18 * t, y: 0)
            frame.addChild(spark)

        case .tank:
            let blast = SKShapeNode(circleOfRadius: 8 + 12 * t)
            blast.fillColor = SKColor.systemOrange.withAlphaComponent(0.18)
            blast.strokeColor = SKColor.systemOrange.withAlphaComponent(0.8)
            blast.lineWidth = 2
            blast.xScale = 1.15
            frame.addChild(blast)

        case .ninja:
            for i in 0..<3 {
                let slash = SKShapeNode(rectOf: CGSize(width: 3, height: 18 + 5 * t), cornerRadius: 1.5)
                slash.fillColor = .systemPurple
                slash.strokeColor = .clear
                slash.alpha = 0.35 + 0.15 * CGFloat(i)
                slash.zRotation = -.pi / CGFloat(4 + i)
                slash.position = CGPoint(x: CGFloat(i) * 5 + 5 * t, y: CGFloat(i - 1) * 5)
                frame.addChild(slash)
            }

        case .wizard:
            let bolt = SKShapeNode(path: {
                let p = UIBezierPath()
                p.move(to: CGPoint(x: 20 + 2 * t, y: 44))
                p.addLine(to: CGPoint(x: 7, y: 19))
                p.addLine(to: CGPoint(x: 22 + 7 * t, y: 19))
                p.addLine(to: CGPoint(x: 5 + 10 * t, y: -12))
                p.addLine(to: CGPoint(x: 30 + 10 * t, y: 11))
                p.addLine(to: CGPoint(x: 16 + 14 * t, y: 11))
                p.close()
                return p.cgPath
            }())
            bolt.fillColor = SKColor(red: 1.0, green: 0.92, blue: 0.16, alpha: 0.95)
            bolt.strokeColor = .black
            bolt.lineWidth = 2
            bolt.alpha = 1 - 0.1 * t
            bolt.position = CGPoint(x: 4 * t, y: -4)
            frame.addChild(bolt)

            let impact = SKShapeNode(circleOfRadius: 8 + 11 * t)
            impact.fillColor = SKColor(red: 0.55, green: 0.95, blue: 1.0, alpha: 0.18)
            impact.strokeColor = SKColor(red: 0.28, green: 0.80, blue: 1.0, alpha: 0.85)
            impact.lineWidth = 2
            impact.xScale = 1.5
            impact.position = CGPoint(x: 26 + 8 * t, y: -11)
            frame.addChild(impact)

            let flash = SKShapeNode(circleOfRadius: 4 + 5 * t)
            flash.fillColor = .white
            flash.strokeColor = .clear
            flash.position = impact.position
            frame.addChild(flash)

        case .giant:
            for i in 0..<3 {
                let rippleT = min(1, t + CGFloat(i) * 0.14)
                let shockwave = SKShapeNode(ellipseOf: CGSize(width: 22 + 42 * rippleT, height: 7 + 9 * rippleT))
                shockwave.fillColor = SKColor(red: 0.62, green: 0.34, blue: 0.14, alpha: 0.10)
                shockwave.strokeColor = SKColor(red: 0.46, green: 0.25, blue: 0.10, alpha: 0.95 - 0.18 * CGFloat(i))
                shockwave.lineWidth = 3 - 0.4 * CGFloat(i)
                shockwave.position = CGPoint(x: 9 + 15 * rippleT + CGFloat(i) * 8, y: -12 + CGFloat(i) * 2)
                frame.addChild(shockwave)
            }

            let dust = SKShapeNode(path: {
                let p = UIBezierPath()
                p.move(to: CGPoint(x: 1, y: -17))
                p.addLine(to: CGPoint(x: 9 + 9 * t, y: -7))
                p.addLine(to: CGPoint(x: 15 + 14 * t, y: -17))
                p.addLine(to: CGPoint(x: 25 + 18 * t, y: -8))
                p.addLine(to: CGPoint(x: 36 + 20 * t, y: -17))
                return p.cgPath
            }())
            dust.strokeColor = SKColor(red: 0.44, green: 0.28, blue: 0.12, alpha: 0.9)
            dust.lineWidth = 2
            dust.lineCap = .round
            frame.addChild(dust)

        case .enemyGrunt:
            let bite = SKShapeNode(path: {
                let p = UIBezierPath()
                p.move(to: CGPoint(x: -4, y: -8))
                p.addLine(to: CGPoint(x: 10 + 8 * t, y: 0))
                p.addLine(to: CGPoint(x: -4, y: 8))
                p.close()
                return p.cgPath
            }())
            bite.fillColor = SKColor.systemRed.withAlphaComponent(0.55)
            bite.strokeColor = .clear
            frame.addChild(bite)

        case .enemyBrute:
            let impact = SKShapeNode(circleOfRadius: 7 + 10 * t)
            impact.fillColor = SKColor.systemRed.withAlphaComponent(0.16)
            impact.strokeColor = .systemRed
            impact.lineWidth = 3
            impact.position = CGPoint(x: 5 * t, y: -2)
            frame.addChild(impact)
        }

        return frame
    }

    // MARK: - State & Animations
    func playIdle() {
        setVisualState(.idle)
        stopTextureAnimations()
        if kind.visualPreset == .cat {
            setMoveTexture(Unit.catWalkTextures.first)
        } else if kind.visualPreset == .tank {
            playTankWaitAnimation()
        } else if kind.visualPreset == .ninja {
            setMoveTexture(Unit.ninjaWalkTextures.first)
        } else if kind.visualPreset == .wizard {
            setMoveTexture(Unit.wizardIdleTextures.first ?? Unit.wizardWalkTextures.first)
        } else if kind.visualPreset == .giant {
            playGiantWaitAnimation()
        } else if kind.visualPreset == .enemyBrute {
            playEnemyBruteWaitAnimation()
        }
        body.removeAllActions()
    }

    func playWalk(direction: CGFloat) {
        guard visualState != .walking || facingDirection != direction else { return }
        setVisualState(.walking)
        facingDirection = direction
        body.removeAllActions()
        let facingScale = visualFacingScale(for: direction)
        body.xScale = kind.visualPreset == .giant ? -facingScale : facingScale
        if kind.visualPreset == .cat {
            playCatWalkAnimation()
        } else if kind.visualPreset == .tank {
            playTankWalkAnimation()
        } else if kind.visualPreset == .ninja {
            playNinjaWalkAnimation()
        } else if kind.visualPreset == .wizard {
            playWizardWalkAnimation()
        } else if kind.visualPreset == .giant {
            playGiantWalkAnimation()
        } else if kind.visualPreset == .enemyBrute {
            playEnemyBruteWalkAnimation()
        }
    }

    func playAttackStance(direction: CGFloat) {
        guard visualState != .attacking || facingDirection != direction else { return }
        if kind.visualPreset == .cat || kind.visualPreset == .tank || kind.visualPreset == .ninja || kind.visualPreset == .wizard || kind.visualPreset == .giant || kind.visualPreset == .enemyBrute {
            visualState = .attacking
            moveBody.isHidden = false
            attackBody.isHidden = true
        } else {
            setVisualState(.attacking)
        }
        facingDirection = direction
        body.removeAllActions()
        let facingScale = visualFacingScale(for: direction)
        body.xScale = facingScale
        if kind.visualPreset == .cat {
            moveSprite?.removeAction(forKey: "catWalk")
            setMoveTexture(Unit.catAttackTextures.first)
        } else if kind.visualPreset == .tank {
            moveSprite?.removeAction(forKey: "tankWait")
            moveSprite?.removeAction(forKey: "tankWalk")
            setMoveTexture(Unit.tankAttackTextures.first)
        } else if kind.visualPreset == .ninja {
            moveSprite?.removeAction(forKey: "ninjaWalk")
            setMoveTexture(Unit.ninjaAttackTextures.first)
        } else if kind.visualPreset == .wizard {
            moveSprite?.removeAction(forKey: "wizardWalk")
            setMoveTexture(Unit.wizardAttackTextures.first)
        } else if kind.visualPreset == .giant {
            moveSprite?.removeAction(forKey: "giantWait")
            moveSprite?.removeAction(forKey: "giantWalk")
            setMoveTexture(Unit.giantAttackTextures.first)
        } else if kind.visualPreset == .enemyBrute {
            moveSprite?.removeAction(forKey: "enemyBruteWait")
            moveSprite?.removeAction(forKey: "enemyBruteWalk")
            moveSprite?.removeAction(forKey: "enemyBruteHit")
            setMoveTexture(Unit.enemyBruteAttackTextures.first)
        }
    }

    func playAttack(targetPosition: CGPoint? = nil) {
        if kind.visualPreset == .giant {
            body.xScale = visualFacingScale(for: facingDirection)
        }
        if kind.visualPreset == .giant {
            attackEffectNode.position = CGPoint(x: kind.attackEffectOffsetX, y: 0)
        } else if let targetPosition, let parent {
            let localTargetPosition = body.convert(targetPosition, from: parent)
            attackEffectNode.position = localTargetPosition
        } else {
            attackEffectNode.position = CGPoint(x: kind.attackEffectOffsetX, y: 0)
        }

        if kind.visualPreset == .cat, playCatAttackAnimation() {
            playAttackEffect()
            return
        }
        if kind.visualPreset == .tank, playTankAttackAnimation() {
            playAttackEffect()
            return
        }
        if kind.visualPreset == .ninja, playNinjaAttackAnimation() {
            playAttackEffect()
            return
        }
        if kind.visualPreset == .wizard, playWizardAttackAnimation() {
            playAttackEffect()
            return
        }
        if kind.visualPreset == .giant, playGiantAttackAnimation() {
            playGiantAttackEffect()
            return
        }
        if kind.visualPreset == .enemyBrute, playEnemyBruteAttackAnimation() {
            playAttackEffect()
            return
        }

        attackBody.removeAction(forKey: "attackScale")
        attackBody.setScale(1)
        playAttackEffect()
    }

    private func playTankWaitAnimation() {
        guard let moveSprite else { return }
        let textures = Unit.tankWaitTextures
        guard textures.count >= 2 else {
            setMoveTexture(textures.first)
            return
        }

        moveSprite.removeAction(forKey: "tankWalk")
        moveSprite.removeAction(forKey: "tankAttack")
        moveSprite.removeAction(forKey: "tankHit")
        setMoveTexture(textures[0])
        moveSprite.run(
            SKAction.repeatForever(fixedSizeAnimation(textures: textures, timePerFrame: 0.16)),
            withKey: "tankWait"
        )
    }

    private func playTankWalkAnimation() {
        guard let moveSprite else { return }
        let textures = Unit.tankWalkTextures
        guard textures.count >= 2 else {
            setMoveTexture(textures.first)
            return
        }

        moveSprite.removeAction(forKey: "tankWait")
        moveSprite.removeAction(forKey: "tankAttack")
        moveSprite.removeAction(forKey: "tankHit")
        if moveSprite.action(forKey: "tankWalk") == nil {
            setMoveTexture(textures[0])
            moveSprite.run(
                SKAction.repeatForever(fixedSizeAnimation(textures: textures, timePerFrame: 0.11)),
                withKey: "tankWalk"
            )
        }
    }

    @discardableResult
    private func playTankAttackAnimation() -> Bool {
        guard let moveSprite else { return false }
        let textures = Unit.tankAttackTextures
        guard textures.count >= 2 else {
            setMoveTexture(textures.first)
            return false
        }

        moveSprite.removeAction(forKey: "tankAttack")
        moveSprite.run(
            SKAction.sequence([
                fixedSizeAnimation(textures: textures, timePerFrame: 0.09),
                SKAction.run { [weak self] in
                    self?.setMoveTexture(textures[0])
                }
            ]),
            withKey: "tankAttack"
        )
        return true
    }

    private func playTankHitAnimation() {
        guard let moveSprite else { return }
        let textures = Unit.tankHitTextures
        guard !textures.isEmpty else { return }

        moveSprite.removeAction(forKey: "tankWait")
        moveSprite.removeAction(forKey: "tankWalk")
        moveSprite.removeAction(forKey: "tankAttack")
        moveSprite.removeAction(forKey: "tankHit")
        moveSprite.run(
            SKAction.sequence([
                fixedSizeAnimation(textures: textures, timePerFrame: 0.08),
                SKAction.run { [weak self] in
                    guard let self else { return }
                    switch self.visualState {
                    case .attacking:
                        self.setMoveTexture(Unit.tankAttackTextures.first)
                    case .dead:
                        self.setMoveTexture(Unit.tankDeathTexture)
                    case .walking:
                        self.playTankWalkAnimation()
                    case .idle:
                        self.playTankWaitAnimation()
                    }
                }
            ]),
            withKey: "tankHit"
        )
    }

    private func playCatWalkAnimation() {
        guard let moveSprite else { return }
        let textures = Unit.catWalkTextures
        guard textures.count >= 2 else {
            setMoveTexture(textures.first)
            return
        }

        moveSprite.removeAction(forKey: "catAttack")
        if moveSprite.action(forKey: "catWalk") == nil {
            setMoveTexture(textures[0], size: Unit.catWalkDisplaySize, position: Unit.catWalkDisplayOffset)
            moveSprite.run(
                SKAction.repeatForever(
                    fixedSizeAnimation(
                        textures: textures,
                        timePerFrame: 0.075,
                        size: Unit.catWalkDisplaySize,
                        position: Unit.catWalkDisplayOffset
                    )
                ),
                withKey: "catWalk"
            )
        }
    }

    private func playNinjaWalkAnimation() {
        guard let moveSprite else { return }
        let textures = Unit.ninjaWalkTextures
        guard textures.count >= 2 else {
            setMoveTexture(textures.first)
            return
        }

        moveSprite.removeAction(forKey: "ninjaAttack")
        if moveSprite.action(forKey: "ninjaWalk") == nil {
            setMoveTexture(textures[0])
            moveSprite.run(SKAction.repeatForever(fixedSizeAnimation(textures: textures, timePerFrame: 0.105)), withKey: "ninjaWalk")
        }
    }

    private func playWizardWalkAnimation() {
        guard let moveSprite else { return }
        let textures = Unit.wizardWalkTextures
        guard textures.count >= 2 else {
            setMoveTexture(textures.first)
            return
        }

        moveSprite.removeAction(forKey: "wizardAttack")
        moveSprite.removeAction(forKey: "wizardHit")
        if moveSprite.action(forKey: "wizardWalk") == nil {
            setMoveTexture(textures[0])
            moveSprite.run(
                SKAction.repeatForever(fixedSizeAnimation(textures: textures, timePerFrame: 0.10)),
                withKey: "wizardWalk"
            )
        }
    }

    @discardableResult
    private func playNinjaAttackAnimation() -> Bool {
        guard let moveSprite else { return false }
        let textures = Unit.ninjaAttackTextures
        guard textures.count >= 2 else {
            setMoveTexture(textures.first)
            return false
        }

        moveSprite.removeAction(forKey: "ninjaAttack")
        let reset = SKAction.run { [weak self] in
            self?.setMoveTexture(textures[0])
        }
        moveSprite.run(SKAction.sequence([fixedSizeAnimation(textures: textures, timePerFrame: 0.075), reset]), withKey: "ninjaAttack")
        return true
    }

    private func playNinjaHitAnimation() {
        guard let moveSprite else { return }
        let textures = Unit.ninjaHitTextures
        guard !textures.isEmpty else { return }

        moveSprite.removeAction(forKey: "ninjaWalk")
        moveSprite.removeAction(forKey: "ninjaAttack")
        moveSprite.removeAction(forKey: "ninjaHit")

        let reset = SKAction.run { [weak self] in
            guard let self else { return }
            switch self.visualState {
            case .attacking:
                self.setMoveTexture(Unit.ninjaAttackTextures.first ?? Unit.ninjaWalkTextures.first)
            case .dead:
                self.setMoveTexture(Unit.ninjaDeathTexture)
            default:
                self.setMoveTexture(Unit.ninjaWalkTextures.first)
            }
        }
        moveSprite.run(SKAction.sequence([fixedSizeAnimation(textures: textures, timePerFrame: 0.06), reset]), withKey: "ninjaHit")
    }

    @discardableResult
    private func playWizardAttackAnimation() -> Bool {
        guard let moveSprite else { return false }
        let textures = Unit.wizardAttackTextures
        guard textures.count >= 2 else {
            setMoveTexture(textures.first)
            return false
        }

        moveSprite.removeAction(forKey: "wizardAttack")
        moveSprite.run(
            SKAction.sequence([
                fixedSizeAnimation(textures: textures, timePerFrame: 0.09),
                SKAction.run { [weak self] in
                    self?.setMoveTexture(textures[0])
                }
            ]),
            withKey: "wizardAttack"
        )
        return true
    }

    private func playWizardHitAnimation() {
        guard let moveSprite else { return }
        let textures = Unit.wizardHitTextures
        guard !textures.isEmpty else { return }

        moveSprite.removeAction(forKey: "wizardWalk")
        moveSprite.removeAction(forKey: "wizardAttack")
        moveSprite.removeAction(forKey: "wizardHit")
        moveSprite.run(
            SKAction.sequence([
                fixedSizeAnimation(textures: textures, timePerFrame: 0.06),
                SKAction.run { [weak self] in
                    guard let self else { return }
                    switch self.visualState {
                    case .attacking:
                        self.setMoveTexture(Unit.wizardAttackTextures.first)
                    case .dead:
                        self.setMoveTexture(Unit.wizardDeathTexture)
                    default:
                        self.setMoveTexture(Unit.wizardWalkTextures.first)
                    }
                }
            ]),
            withKey: "wizardHit"
        )
    }

    private func playGiantWaitAnimation() {
        guard let moveSprite else { return }
        let textures = Unit.giantWaitTextures
        guard textures.count >= 2 else {
            setMoveTexture(textures.first)
            return
        }

        moveSprite.removeAction(forKey: "giantWalk")
        moveSprite.removeAction(forKey: "giantAttack")
        moveSprite.removeAction(forKey: "giantHit")
        body.xScale = -visualFacingScale(for: facingDirection)
        setMoveTexture(textures[0])
        moveSprite.run(
            SKAction.repeatForever(fixedSizeAnimation(textures: textures, timePerFrame: 0.16)),
            withKey: "giantWait"
        )
    }

    private func playGiantWalkAnimation() {
        guard let moveSprite else { return }
        body.xScale = -visualFacingScale(for: facingDirection)
        let textures = Unit.giantWalkTextures
        guard textures.count >= 2 else {
            setMoveTexture(textures.first)
            return
        }

        moveSprite.removeAction(forKey: "giantWait")
        moveSprite.removeAction(forKey: "giantAttack")
        moveSprite.removeAction(forKey: "giantHit")
        if moveSprite.action(forKey: "giantWalk") == nil {
            setMoveTexture(textures[0])
            moveSprite.run(
                SKAction.repeatForever(fixedSizeAnimation(textures: textures, timePerFrame: 0.11)),
                withKey: "giantWalk"
            )
        }
    }

    @discardableResult
    private func playGiantAttackAnimation() -> Bool {
        guard let moveSprite else { return false }
        body.xScale = visualFacingScale(for: facingDirection)
        let attackTextures = Unit.giantAttackTextures
        guard attackTextures.count >= 2 else {
            setMoveTexture(attackTextures.first)
            return false
        }

        moveSprite.removeAction(forKey: "giantWait")
        moveSprite.removeAction(forKey: "giantWalk")
        moveSprite.removeAction(forKey: "giantAttack")
        let fourFrameAttackTextures = [
            attackTextures[0],
            attackTextures[1],
            attackTextures[2],
            attackTextures[2]
        ]
        moveSprite.run(
            SKAction.sequence([
                fixedSizeAnimation(textures: fourFrameAttackTextures, timePerFrame: 0.09),
                SKAction.run { [weak self] in
                    guard let self, !self.isDead else { return }
                    self.playGiantWaitAnimation()
                }
            ]),
            withKey: "giantAttack"
        )
        return true
    }

    private func playGiantHitAnimation() {
        guard let moveSprite else { return }
        body.xScale = visualFacingScale(for: facingDirection)
        let textures = Unit.giantHitTextures
        guard !textures.isEmpty else { return }

        moveSprite.removeAction(forKey: "giantWait")
        moveSprite.removeAction(forKey: "giantWalk")
        moveSprite.removeAction(forKey: "giantAttack")
        moveSprite.removeAction(forKey: "giantHit")
        moveSprite.run(
            SKAction.sequence([
                fixedSizeAnimation(textures: textures, timePerFrame: 0.08),
                SKAction.run { [weak self] in
                    guard let self else { return }
                    switch self.visualState {
                    case .attacking:
                        self.setMoveTexture(Unit.giantAttackTextures.first)
                    case .dead:
                        self.setMoveTexture(Unit.giantDeathTexture)
                    case .walking:
                        self.playGiantWalkAnimation()
                    case .idle:
                        self.playGiantWaitAnimation()
                    }
                }
            ]),
            withKey: "giantHit"
        )
    }

    private func playEnemyBruteWaitAnimation() {
        guard let moveSprite else { return }
        let textures = Unit.enemyBruteWaitTextures
        guard textures.count >= 2 else {
            setMoveTexture(textures.first)
            return
        }

        moveSprite.removeAction(forKey: "enemyBruteWalk")
        moveSprite.removeAction(forKey: "enemyBruteAttack")
        moveSprite.removeAction(forKey: "enemyBruteHit")
        setMoveTexture(textures[0])
        moveSprite.run(
            SKAction.repeatForever(fixedSizeAnimation(textures: textures, timePerFrame: 0.16)),
            withKey: "enemyBruteWait"
        )
    }

    private func playEnemyBruteWalkAnimation() {
        guard let moveSprite else { return }
        let textures = Unit.enemyBruteWalkTextures
        guard textures.count >= 2 else {
            setMoveTexture(textures.first)
            return
        }

        moveSprite.removeAction(forKey: "enemyBruteWait")
        moveSprite.removeAction(forKey: "enemyBruteAttack")
        moveSprite.removeAction(forKey: "enemyBruteHit")
        if moveSprite.action(forKey: "enemyBruteWalk") == nil {
            setMoveTexture(textures[0])
            moveSprite.run(
                SKAction.repeatForever(fixedSizeAnimation(textures: textures, timePerFrame: 0.10)),
                withKey: "enemyBruteWalk"
            )
        }
    }

    @discardableResult
    private func playEnemyBruteAttackAnimation() -> Bool {
        guard let moveSprite else { return false }
        let textures = Unit.enemyBruteAttackTextures
        guard textures.count >= 2 else {
            setMoveTexture(textures.first)
            return false
        }

        moveSprite.removeAction(forKey: "enemyBruteWait")
        moveSprite.removeAction(forKey: "enemyBruteWalk")
        moveSprite.removeAction(forKey: "enemyBruteAttack")
        moveSprite.removeAction(forKey: "enemyBruteHit")
        moveSprite.run(
            SKAction.sequence([
                fixedSizeAnimation(textures: textures, timePerFrame: 0.085),
                SKAction.run { [weak self] in
                    self?.setMoveTexture(textures[0])
                }
            ]),
            withKey: "enemyBruteAttack"
        )
        return true
    }

    private func playEnemyBruteHitAnimation() {
        guard let moveSprite else { return }
        let textures = Unit.enemyBruteHitTextures
        guard !textures.isEmpty else { return }

        moveSprite.removeAction(forKey: "enemyBruteWait")
        moveSprite.removeAction(forKey: "enemyBruteWalk")
        moveSprite.removeAction(forKey: "enemyBruteAttack")
        moveSprite.removeAction(forKey: "enemyBruteHit")
        moveSprite.run(
            SKAction.sequence([
                fixedSizeAnimation(textures: textures, timePerFrame: 0.08),
                SKAction.run { [weak self] in
                    guard let self else { return }
                    switch self.visualState {
                    case .attacking:
                        self.setMoveTexture(Unit.enemyBruteAttackTextures.first)
                    case .dead:
                        self.setMoveTexture(Unit.enemyBruteDeathTexture)
                    case .walking:
                        self.playEnemyBruteWalkAnimation()
                    case .idle:
                        self.playEnemyBruteWaitAnimation()
                    }
                }
            ]),
            withKey: "enemyBruteHit"
        )
    }

    @discardableResult
    private func playCatAttackAnimation() -> Bool {
        guard let moveSprite else { return false }
        let textures = Unit.catAttackTextures
        guard textures.count >= 2 else {
            setMoveTexture(textures.first)
            return false
        }

        moveSprite.removeAction(forKey: "catAttack")
        moveSprite.removeAction(forKey: "catWalk")
        let reset = SKAction.run { [weak self] in
            self?.setMoveTexture(textures[0])
        }
        moveSprite.run(SKAction.sequence([fixedSizeAnimation(textures: textures, timePerFrame: 0.065), reset]), withKey: "catAttack")
        return true
    }

    private func setMoveTexture(_ texture: SKTexture?, size: CGSize? = nil, position: CGPoint = .zero) {
        guard let moveSprite else { return }
        moveSprite.texture = texture
        moveSprite.size = size ?? kind.artSize
        moveSprite.anchorPoint = kind.spriteAnchorPoint
        moveSprite.position = position
        moveSprite.setScale(1)
    }

    private func visualFacingScale(for direction: CGFloat) -> CGFloat {
        let defaultScale: CGFloat = direction >= 0 ? 1 : -1
        let facingMultiplier: CGFloat = kind.visualPreset == .tank || kind.visualPreset == .ninja || kind.visualPreset == .wizard || kind.visualPreset == .enemyBrute ? -1 : 1
        return defaultScale * facingMultiplier * kind.visualScale
    }

    private func fixedSizeAnimation(
        textures: [SKTexture],
        timePerFrame: TimeInterval,
        size: CGSize? = nil,
        position: CGPoint = .zero
    ) -> SKAction {
        let frames = textures.flatMap { texture in
            [
                SKAction.run { [weak self] in
                    self?.setMoveTexture(texture, size: size, position: position)
                },
                SKAction.wait(forDuration: timePerFrame)
            ]
        }
        return SKAction.sequence(frames)
    }

    private func stopTextureAnimations() {
        moveSprite?.removeAction(forKey: "catWalk")
        moveSprite?.removeAction(forKey: "catAttack")
        moveSprite?.removeAction(forKey: "tankWait")
        moveSprite?.removeAction(forKey: "tankWalk")
        moveSprite?.removeAction(forKey: "tankAttack")
        moveSprite?.removeAction(forKey: "tankHit")
        moveSprite?.removeAction(forKey: "ninjaWalk")
        moveSprite?.removeAction(forKey: "ninjaAttack")
        moveSprite?.removeAction(forKey: "ninjaHit")
        moveSprite?.removeAction(forKey: "wizardWalk")
        moveSprite?.removeAction(forKey: "wizardAttack")
        moveSprite?.removeAction(forKey: "wizardHit")
        moveSprite?.removeAction(forKey: "giantWait")
        moveSprite?.removeAction(forKey: "giantWalk")
        moveSprite?.removeAction(forKey: "giantAttack")
        moveSprite?.removeAction(forKey: "giantHit")
        moveSprite?.removeAction(forKey: "enemyBruteWait")
        moveSprite?.removeAction(forKey: "enemyBruteWalk")
        moveSprite?.removeAction(forKey: "enemyBruteAttack")
        moveSprite?.removeAction(forKey: "enemyBruteHit")
        attackSprite?.removeAction(forKey: "catAttack")
        attackSprite?.removeAction(forKey: "ninjaAttack")
    }

    private func playAttackEffect() {
        guard let worldParent = parent else { return }

        let fixedWorldPosition = worldParent.convert(
            attackEffectNode.position,
            from: body
        )
        let worldEffectNode = SKNode()
        worldEffectNode.position = fixedWorldPosition
        worldEffectNode.xScale = body.xScale
        worldEffectNode.yScale = body.yScale
        worldEffectNode.zRotation = body.zRotation
        worldEffectNode.zPosition = zPosition + attackEffectNode.zPosition

        let worldEffectFrames = attackEffectFrames.compactMap {
            $0.copy() as? SKNode
        }
        guard !worldEffectFrames.isEmpty else { return }
        for frame in worldEffectFrames {
            frame.isHidden = true
            worldEffectNode.addChild(frame)
        }
        worldParent.addChild(worldEffectNode)

        var actions: [SKAction] = []
        for frame in worldEffectFrames {
            actions.append(SKAction.run { [weak frame] in
                guard let frame else { return }
                worldEffectFrames.forEach { $0.isHidden = true }
                frame.isHidden = false
            })
            actions.append(SKAction.wait(forDuration: kind.attackEffectFrameDuration))
        }
        actions.append(SKAction.removeFromParent())
        worldEffectNode.run(SKAction.sequence(actions))
    }

    private func playGiantAttackEffect() {
        guard attackEffectFrames.count >= 3 else {
            playAttackEffect()
            return
        }

        attackEffectNode.removeAllActions()
        attackEffectNode.isHidden = false
        attackEffectFrames.forEach { $0.isHidden = true }

        let frameIndexes = [0, 1, 2, 2]
        var actions: [SKAction] = []
        for frameIndex in frameIndexes {
            actions.append(SKAction.run { [weak self] in
                guard let self else { return }
                self.attackEffectFrames.forEach { $0.isHidden = true }
                self.attackEffectFrames[frameIndex].isHidden = false
            })
            actions.append(SKAction.wait(forDuration: 0.09))
        }
        actions.append(SKAction.run { [weak self] in
            self?.attackEffectFrames.forEach { $0.isHidden = true }
            self?.attackEffectNode.isHidden = true
        })
        attackEffectNode.run(SKAction.sequence(actions))
    }

    private func setVisualState(_ state: VisualState) {
        visualState = state
        moveBody.isHidden = state == .attacking
        attackBody.isHidden = state != .attacking
    }

    func playHitFlash() {
        let flash = SKAction.sequence([
            SKAction.colorize(with: .white, colorBlendFactor: 0.7, duration: 0.05),
            SKAction.colorize(withColorBlendFactor: 0.0, duration: 0.15)
        ])
        body.run(flash)
    }

    func takeDamage(_ amount: Int) {
        guard !isDead else { return }
        hp = max(0, hp - amount)
        healthBar.setProgress(CGFloat(hp) / CGFloat(maxHP))
        if kind.visualPreset == .tank, hp > 0 {
            playTankHitAnimation()
        } else if kind.visualPreset == .ninja, hp > 0 {
            playNinjaHitAnimation()
        } else if kind.visualPreset == .wizard, hp > 0 {
            playWizardHitAnimation()
        } else if kind.visualPreset == .giant, hp > 0 {
            playGiantHitAnimation()
        } else if kind.visualPreset == .enemyBrute, hp > 0 {
            playEnemyBruteHitAnimation()
        }
        playHitFlash()
        if hp == 0 { die() }
    }

    var imageHalfWidth: CGFloat {
        kind.artSize.width * kind.visualScale / 2
    }

    var placementScaleMultiplier: CGFloat {
        kind.sizeMultiplier
    }

    func attackDistance(to other: Unit, facing direction: CGFloat) -> CGFloat {
        // Both teams measure the empty horizontal gap between the two rendered images.
        let frontEdgeX = position.x + direction * imageHalfWidth
        let targetNearEdgeX = other.position.x - direction * other.imageHalfWidth
        return max(0, (targetNearEdgeX - frontEdgeX) * direction)
    }

    func receivingAttackPoint(from _: CGPoint) -> CGPoint {
        CGPoint(x: position.x, y: position.y + kind.visualCenterOffsetY)
    }

    func die() {
        guard !isDead else { return }
        isDead = true
        healthBar.removeFromParent()
        setVisualState(.dead)
        body.removeAllActions()
        stopTextureAnimations()
        attackEffectNode.removeAllActions()
        attackEffectNode.isHidden = true
        attackEffectFrames.forEach { $0.isHidden = true }

        if kind.visualPreset == .tank {
            setMoveTexture(Unit.tankDeathTexture)
        } else if kind.visualPreset == .ninja {
            setMoveTexture(Unit.ninjaDeathTexture)
        } else if kind.visualPreset == .wizard {
            setMoveTexture(Unit.wizardDeathTexture)
        } else if kind.visualPreset == .giant {
            body.xScale = visualFacingScale(for: facingDirection)
            setMoveTexture(Unit.giantDeathTexture)
        } else if kind.visualPreset == .enemyBrute {
            setMoveTexture(Unit.enemyBruteDeathTexture)
        }

        let death = SKAction.sequence([
            SKAction.wait(forDuration: 2.0),
            SKAction.run { [weak self] in
                self?.releaseSoulParticles()
            },
            SKAction.fadeOut(withDuration: 1.1),
            SKAction.removeFromParent()
        ])
        run(death)
    }

    private func releaseSoulParticles() {
        guard let parent else { return }

        let emitter = SKEmitterNode()
        emitter.particleTexture = Unit.soulParticleTexture
        emitter.position = CGPoint(x: position.x, y: position.y + kind.visualCenterOffsetY)
        emitter.zPosition = zPosition + 2
        emitter.particleBirthRate = 55
        emitter.numParticlesToEmit = 75
        emitter.particleLifetime = 1.65
        emitter.particleLifetimeRange = 0.45
        emitter.emissionAngle = .pi / 2
        emitter.emissionAngleRange = .pi * 0.75
        emitter.particleSpeed = 42
        emitter.particleSpeedRange = 28
        emitter.yAcceleration = 18
        emitter.xAcceleration = 0
        emitter.particlePositionRange = CGVector(dx: kind.artSize.width * 0.75, dy: kind.artSize.height * 0.45)
        emitter.particleScale = 0.42
        emitter.particleScaleRange = 0.28
        emitter.particleScaleSpeed = -0.18
        emitter.particleAlpha = 0.92
        emitter.particleAlphaRange = 0.08
        emitter.particleAlphaSpeed = -0.62
        emitter.particleRotationRange = .pi * 2
        emitter.particleRotationSpeed = 1.4
        emitter.particleColor = .white
        emitter.particleColorBlendFactor = 1
        emitter.particleBlendMode = .add
        parent.addChild(emitter)

        emitter.run(SKAction.sequence([
            SKAction.wait(forDuration: 2.3),
            SKAction.removeFromParent()
        ]))
    }

    // MARK: - Tank animation bridge
    func tank_moveBodyNode() -> SKNode {
        moveBody
    }

    func tank_attackBodyNode() -> SKNode {
        attackBody
    }

    func tank_setStateIdle() {
        visualState = .idle
    }

    func tank_setStateWalking() {
        visualState = .walking
    }

    func tank_setStateAttacking() {
        visualState = .attacking
    }

    func tank_showMoveBody() {
        moveBody.isHidden = false
        attackBody.isHidden = true
    }

    func tank_showAttackBody() {
        moveBody.isHidden = true
        attackBody.isHidden = false
    }

    func tank_addEffectNode(_ effect: SKNode, localStart: CGPoint) {
        effect.position = localStart
        body.addChild(effect)
    }

    func canAttack(at time: TimeInterval) -> Bool {
        return (time - lastAttackTime) >= attackInterval
    }

    func didAttack(at time: TimeInterval, targetPosition: CGPoint? = nil) {
        lastAttackTime = time
        playAttack(targetPosition: targetPosition)
    }
}

private extension SKColor {
    func darker(by p: CGFloat) -> SKColor {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        getRed(&r, green: &g, blue: &b, alpha: &a)
        return SKColor(red: max(0, r - p), green: max(0, g - p), blue: max(0, b - p), alpha: a)
    }
}

private extension UnitKind {
    var moveAssetName: String {
        switch visualPreset {
        case .cat: return "unit_cat_move"
        case .tank: return "unit_tank_move"
        case .ninja: return "unit_ninja_move"
        case .wizard: return "unit_wizard_move"
        case .giant: return "unit_giant_move"
        case .enemyGrunt: return "unit_enemy_grunt_move"
        case .enemyBrute: return "enemy_brute_wait_1"
        }
    }

    var attackAssetName: String {
        switch visualPreset {
        case .cat: return "unit_cat_attack"
        case .tank: return "unit_tank_attack"
        case .ninja: return "unit_ninja_attack"
        case .wizard: return "unit_wizard_attack"
        case .giant: return "unit_giant_attack"
        case .enemyGrunt: return "unit_enemy_grunt_attack"
        case .enemyBrute: return "enemy_brute_attack_1"
        }
    }

    var artSize: CGSize {
        switch visualPreset {
        case .cat: return CGSize(width: 58, height: 58)
        case .ninja: return CGSize(width: 76, height: 76)
        case .wizard: return CGSize(width: 80, height: 80)
        case .tank: return CGSize(width: 88, height: 88)
        case .giant: return CGSize(width: 132, height: 132)
        case .enemyBrute: return CGSize(width: 132, height: 112)
        default: return CGSize(width: 42, height: 38)
        }
    }

    var attackArtSize: CGSize {
        switch visualPreset {
        case .cat: return CGSize(width: 42, height: 42)
        default: return artSize
        }
    }

    // Per-unit-definition size override (e.g. same enemyBrute art reused at different
    // scales across levels). Defaults to 1 so every other preset is unaffected.
    var sizeMultiplier: CGFloat {
        CGFloat(definition.visualScale ?? 1.0)
    }

    var visualScale: CGFloat {
        switch visualPreset {
        case .enemyBrute: return 2.35 * sizeMultiplier
        default: return 1
        }
    }

    /// Estimated foot position measured upward from the bottom edge of the
    /// source art. Unit.position.y is the shared lane/ground baseline.
    /// Keep these values centralized so each unit can be visually tuned later.
    var footAnchorY: CGFloat {
        switch visualPreset {
        case .cat: return 0.13        // About 33 px on the 256 px walk frames.
        case .tank: return 0.035      // About 9 px; wait/walk frames vary by pose.
        case .ninja: return 0.12      // About 31 px on the 256 px walk frames.
        case .wizard: return 0.07     // About 18 px on the 256 px walk frames.
        case .giant: return 0.06      // About 14 px on the 236 px source canvas.
        case .enemyGrunt: return 0.10 // Procedural fallback; no current PNG asset.
        case .enemyBrute: return 0.02 // About 5 px on the 265 px wait frames.
        }
    }

    var spriteAnchorPoint: CGPoint {
        CGPoint(x: 0.5, y: footAnchorY)
    }

    var renderedArtHeight: CGFloat {
        artSize.height * visualScale
    }

    var visualCenterOffsetY: CGFloat {
        renderedArtHeight * (0.5 - footAnchorY)
    }

    var visualTopOffsetY: CGFloat {
        renderedArtHeight * (1 - footAnchorY)
    }

    var combatWidth: CGFloat {
        switch visualPreset {
        case .cat: return 33
        case .tank: return 31
        case .ninja: return 57
        case .wizard: return 53
        case .giant: return 117
        case .enemyBrute: return 265 * sizeMultiplier
        case .enemyGrunt: return artSize.width * visualScale
        }
    }

    var combatHeight: CGFloat {
        switch visualPreset {
        case .cat: return 37
        case .tank: return 84
        case .ninja: return 57
        case .wizard: return 69
        case .giant: return 124
        case .enemyBrute: return 256 * sizeMultiplier
        case .enemyGrunt: return artSize.height * visualScale
        }
    }

    var combatSize: CGSize {
        CGSize(width: combatWidth, height: combatHeight)
    }

    var healthBarWidth: CGFloat {
        switch visualPreset {
        case .enemyBrute: return 96 * sizeMultiplier
        default: return 28
        }
    }

    var healthBarHeight: CGFloat {
        switch visualPreset {
        case .enemyBrute: return 7
        default: return 4
        }
    }

    var healthBarOffsetY: CGFloat {
        let padding: CGFloat = visualPreset == .enemyBrute
            ? 8 * sizeMultiplier
            : 5
        return visualTopOffsetY + padding
    }

    var playerColor: SKColor {
        switch visualPreset {
        case .cat: return .white
        case .tank: return .systemGray4
        case .ninja: return .systemPurple
        case .wizard: return .systemTeal
        case .giant: return .systemBrown
        case .enemyGrunt, .enemyBrute: return .white
        }
    }

    var badgeText: String {
        switch visualPreset {
        case .cat: return "C"
        case .tank: return "T"
        case .ninja: return "N"
        case .wizard: return "W"
        case .giant: return "G"
        case .enemyGrunt, .enemyBrute: return ""
        }
    }
}
