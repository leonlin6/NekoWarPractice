import SpriteKit
import UIKit

final class BaseNode: SKNode {
    private enum ArtAssets {
        static let playerBase = "base_player"
        static let enemyBase = "base_enemy"
    }

    private static let imageScale: CGFloat = 1.6
    private static let imageVerticalOffset: CGFloat = -15
    private static let combatHorizontalInset: CGFloat = 12

    let team: Team
    private(set) var hp: Int
    let maxHP: Int
    let combatHalfWidth: CGFloat
    private let body: SKNode
    private let healthBar = HealthBar(width: 80, height: 6)
    private let hitShakeActionKey = "baseHitShake"
    private let hitShakeCooldownKey = "baseHitShakeCooldown"

    init(team: Team, size: CGSize) {
        let assetName = team == .player ? ArtAssets.playerBase : ArtAssets.enemyBase
        let usesImageAsset = UIImage(named: assetName) != nil
        self.team = team
        self.maxHP = 500
        self.hp = 500
        let renderedHalfWidth: CGFloat = usesImageAsset
            ? size.width * 1.8 * BaseNode.imageScale / 2
            : size.width * 1.65 / 2 + 2
        self.combatHalfWidth = max(
            renderedHalfWidth - BaseNode.combatHorizontalInset,
            0
        )
        self.body = BaseNode.makeBody(team: team, size: size)
        super.init()
        addChild(body)
        let originalImageHeight = size.height * 1.12
        let imageHeight = originalImageHeight * BaseNode.imageScale
        let imageCenterY = (imageHeight - originalImageHeight) / 2
            + BaseNode.imageVerticalOffset
        let healthBarY = usesImageAsset
            ? imageCenterY + imageHeight / 2 + 12
            : size.height / 2 + 12
        healthBar.position = CGPoint(x: 0, y: healthBarY)
        addChild(healthBar)
        updateBar()
        name = (team == .player) ? "playerBase" : "enemyBase"
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private static func makeBody(team: Team, size: CGSize) -> SKNode {
        let assetName = team == .player ? ArtAssets.playerBase : ArtAssets.enemyBase
        if let image = UIImage(named: assetName) {
            let root = SKNode()
            let sprite = SKSpriteNode(texture: SKTexture(image: image))
            let originalHeight = size.height * 1.12
            sprite.size = CGSize(
                width: size.width * 1.8 * imageScale,
                height: originalHeight * imageScale
            )
            sprite.position.y = (sprite.size.height - originalHeight) / 2 + imageVerticalOffset
            // Mirror the left/enemy tower horizontally so the two sides
            // present in opposite directions without turning upside down.
            sprite.xScale = team == .enemy ? -1 : 1
            root.addChild(sprite)
            return root
        }

        let root = SKNode()
        let bodyColor = team == .player ? SKColor.white : SKColor(red: 0.98, green: 0.36, blue: 0.32, alpha: 1)
        let roofColor = team == .player ? SKColor(red: 0.92, green: 0.95, blue: 1.0, alpha: 1) : SKColor(red: 0.70, green: 0.14, blue: 0.14, alpha: 1)

        let tower = SKShapeNode(rectOf: CGSize(width: size.width * 1.35, height: size.height), cornerRadius: 8)
        tower.fillColor = bodyColor
        tower.strokeColor = .black
        tower.lineWidth = 4
        root.addChild(tower)

        let roof = SKShapeNode(rectOf: CGSize(width: size.width * 1.65, height: 18), cornerRadius: 4)
        roof.fillColor = roofColor
        roof.strokeColor = .black
        roof.lineWidth = 4
        roof.position = CGPoint(x: 0, y: size.height / 2 - 8)
        root.addChild(roof)

        let face = SKNode()
        face.position = CGPoint(x: 0, y: 10)
        let eyeLeft = SKShapeNode(circleOfRadius: 3)
        eyeLeft.fillColor = .black
        eyeLeft.strokeColor = .clear
        eyeLeft.position = CGPoint(x: -10, y: 4)
        let eyeRight = eyeLeft.copy() as! SKShapeNode
        eyeRight.position.x = 10
        let mouth = SKShapeNode(rectOf: CGSize(width: 16, height: 4), cornerRadius: 2)
        mouth.fillColor = .black
        mouth.strokeColor = .clear
        mouth.position = CGPoint(x: 0, y: -8)
        face.addChild(eyeLeft)
        face.addChild(eyeRight)
        face.addChild(mouth)
        root.addChild(face)

        let cannon = SKShapeNode(rectOf: CGSize(width: 28, height: 14), cornerRadius: 5)
        cannon.fillColor = .white
        cannon.strokeColor = .black
        cannon.lineWidth = 3
        cannon.position = CGPoint(x: team == .player ? -20 : 20, y: 38)
        root.addChild(cannon)

        return root
    }

    func takeDamage(_ amount: Int) {
        hp = max(0, hp - amount)
        updateBar()
        playHitShakeIfReady()
    }

    private func playHitShakeIfReady() {
        guard action(forKey: hitShakeCooldownKey) == nil else { return }

        body.position = .zero
        body.zRotation = 0

        let keyframes: [(x: CGFloat, y: CGFloat, angle: CGFloat)] = [
            (-16, 3, 0.065),
            (15, -3, -0.060),
            (-13, 2, 0.050),
            (11, -2, -0.042),
            (-8, 1, 0.030),
            (6, -1, -0.020),
            (0, 0, 0)
        ]
        let shake = SKAction.sequence(keyframes.map { frame in
            SKAction.group([
                SKAction.move(to: CGPoint(x: frame.x, y: frame.y), duration: 0.045),
                SKAction.rotate(toAngle: frame.angle, duration: 0.045, shortestUnitArc: true)
            ])
        })
        shake.timingMode = .easeInEaseOut
        body.run(shake, withKey: hitShakeActionKey)

        let shakeCooldown = max(UnitKind.enemyBrute.attackInterval - 0.1, 0)
        let cooldown = SKAction.sequence([
            SKAction.wait(forDuration: shakeCooldown),
            SKAction.run { }
        ])
        run(cooldown, withKey: hitShakeCooldownKey)
    }

    private func updateBar() {
        healthBar.setProgress(CGFloat(hp) / CGFloat(maxHP))
    }
}
