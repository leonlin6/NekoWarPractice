import SpriteKit
import UIKit

final class LevelSelectScene: SKScene {
    private let unlockedFromLevelID: Int?
    private var safeAreaInsets: UIEdgeInsets = .zero
    private var levelNodes: [Int: SKNode] = [:]
    private var levelPositions: [Int: CGPoint] = [:]
    private var isOpeningLevel = false
    private var hasPlayedUnlockAnimation = false

    init(size: CGSize, unlockedFromLevelID: Int? = nil) {
        self.unlockedFromLevelID = unlockedFromLevelID
        super.init(size: size)
    }

    required init?(coder aDecoder: NSCoder) {
        unlockedFromLevelID = nil
        super.init(coder: aDecoder)
    }

    override func didMove(to view: SKView) {
        BackgroundMusicPlayer.shared.startTitleMusic()
        safeAreaInsets = view.safeAreaInsets
        size = view.bounds.size
        rebuildScene()
        playUnlockAnimationIfNeeded()
    }

    func resizeViewport(to viewportSize: CGSize, safeAreaInsets: UIEdgeInsets) {
        guard viewportSize != .zero else { return }
        guard size != viewportSize || self.safeAreaInsets != safeAreaInsets else { return }
        self.safeAreaInsets = safeAreaInsets
        size = viewportSize
        rebuildScene()
        playUnlockAnimationIfNeeded()
    }

    private func rebuildScene() {
        removeAllChildren()
        levelNodes.removeAll()
        levelPositions.removeAll()
        backgroundColor = SKColor(red: 0.40, green: 0.73, blue: 0.90, alpha: 1)
        addBackground()
        addHeader()
        calculateLevelPositions()
        addPathDots()
        addLevelNodes()
    }

    private func addBackground() {
        let imageName = LevelCatalog.levels.first?.mapBackgroundImageName ?? "level_select_background"
        if let image = UIImage(named: imageName) {
            let node = SKSpriteNode(texture: SKTexture(image: image))
            node.size = size
            node.position = CGPoint(x: size.width / 2, y: size.height / 2)
            node.zPosition = -100
            addChild(node)
            return
        }

        let ground = SKShapeNode(rectOf: CGSize(width: size.width, height: size.height * 0.72))
        ground.fillColor = SKColor(red: 0.48, green: 0.76, blue: 0.35, alpha: 1)
        ground.strokeColor = .clear
        ground.position = CGPoint(x: size.width / 2, y: size.height * 0.36)
        ground.zPosition = -90
        addChild(ground)

        for index in 0..<9 {
            let hill = SKShapeNode(circleOfRadius: size.height * 0.20)
            hill.fillColor = index.isMultiple(of: 2)
                ? SKColor(red: 0.38, green: 0.68, blue: 0.28, alpha: 1)
                : SKColor(red: 0.55, green: 0.81, blue: 0.38, alpha: 1)
            hill.strokeColor = .clear
            hill.position = CGPoint(x: CGFloat(index) * size.width / 8, y: size.height * 0.21)
            hill.zPosition = -89
            addChild(hill)
        }
    }

    private func addHeader() {
        let title = SKLabelNode(fontNamed: "HiraginoSans-W6")
        title.text = "ステージ選択"
        title.fontSize = min(max(size.height * 0.075, 30), 46)
        title.fontColor = .white
        title.position = CGPoint(
            x: size.width / 2 + (safeAreaInsets.left - safeAreaInsets.right) / 2,
            y: size.height - safeAreaInsets.top - title.fontSize - 4
        )
        title.zPosition = 30
        addChild(title)

        let shadow = SKLabelNode(fontNamed: "HiraginoSans-W6")
        shadow.text = title.text
        shadow.fontSize = title.fontSize
        shadow.fontColor = SKColor.black.withAlphaComponent(0.45)
        shadow.position = CGPoint(x: title.position.x + 3, y: title.position.y - 3)
        shadow.zPosition = 29
        addChild(shadow)

        let guideButton = SKShapeNode(rectOf: CGSize(width: 132, height: 44), cornerRadius: 14)
        guideButton.name = "unit_guide_button"
        guideButton.fillColor = SKColor.black.withAlphaComponent(0.68)
        guideButton.strokeColor = .white
        guideButton.lineWidth = 2
        guideButton.position = CGPoint(
            x: size.width - safeAreaInsets.right - 80,
            y: size.height - safeAreaInsets.top - 34
        )
        guideButton.zPosition = 31
        addChild(guideButton)

        let guideLabel = SKLabelNode(fontNamed: "HiraginoSans-W6")
        guideLabel.text = "ユニット紹介"
        guideLabel.fontSize = 16
        guideLabel.fontColor = .white
        guideLabel.verticalAlignmentMode = .center
        guideButton.addChild(guideLabel)
    }

    private func calculateLevelPositions() {
        let safeLeft = safeAreaInsets.left + 58
        let safeRight = size.width - safeAreaInsets.right - 58
        let usableWidth = max(safeRight - safeLeft, 1)
        let fractions: [CGFloat] = [0, 0.25, 0.50, 0.75, 1]
        let lowY = max(safeAreaInsets.bottom + 105, size.height * 0.34)
        let highY = min(size.height - safeAreaInsets.top - 120, size.height * 0.62)

        for (index, level) in LevelCatalog.levels.prefix(5).enumerated() {
            levelPositions[level.id] = CGPoint(
                x: safeLeft + usableWidth * fractions[index],
                y: index.isMultiple(of: 2) ? lowY : highY
            )
        }
    }

    private func addPathDots() {
        let levels = Array(LevelCatalog.levels.prefix(5))
        guard levels.count > 1 else { return }
        for index in 0..<(levels.count - 1) {
            guard let start = levelPositions[levels[index].id],
                  let end = levelPositions[levels[index + 1].id] else { continue }
            let unlocked = LevelProgressStore.shared.isUnlocked(levels[index + 1].id)
            let dotColor = unlocked
                ? SKColor(red: 1.0, green: 0.87, blue: 0.24, alpha: 0.95)
                : SKColor.white.withAlphaComponent(0.38)
            for step in 1...7 {
                let t = CGFloat(step) / 8
                let point = pointOnCurve(from: start, to: end, progress: t)
                let dot = SKShapeNode(circleOfRadius: unlocked ? 5 : 4)
                dot.fillColor = dotColor
                dot.strokeColor = unlocked ? .black.withAlphaComponent(0.28) : .clear
                dot.lineWidth = 1
                dot.position = point
                dot.zPosition = 2
                addChild(dot)
            }
        }
    }

    private func addLevelNodes() {
        for level in LevelCatalog.levels.prefix(5) {
            guard let position = levelPositions[level.id] else { continue }
            let unlocked = LevelProgressStore.shared.isUnlocked(level.id)
            let root = SKNode()
            root.name = "level_\(level.id)"
            root.position = position
            root.zPosition = 10

            let shadow = SKShapeNode(circleOfRadius: 43)
            shadow.fillColor = SKColor.black.withAlphaComponent(0.35)
            shadow.strokeColor = .clear
            shadow.position = CGPoint(x: 3, y: -6)
            root.addChild(shadow)

            let badge = SKShapeNode(circleOfRadius: 42)
            badge.fillColor = unlocked
                ? SKColor(red: 1.0, green: 0.72, blue: 0.10, alpha: 1)
                : SKColor(white: 0.36, alpha: 1)
            badge.strokeColor = .black
            badge.lineWidth = 4
            root.addChild(badge)

            if unlocked, let image = UIImage(named: level.iconName) {
                let icon = SKSpriteNode(texture: SKTexture(image: image))
                icon.size = CGSize(width: 68, height: 68)
                icon.zPosition = 1
                badge.addChild(icon)
            } else {
                let number = SKLabelNode(fontNamed: "Avenir-Heavy")
                number.text = unlocked ? "\(level.id)" : "🔒"
                number.fontSize = unlocked ? 34 : 27
                number.fontColor = .white
                number.verticalAlignmentMode = .center
                number.position.y = unlocked ? 1 : 0
                number.zPosition = 1
                badge.addChild(number)
            }

            let label = SKLabelNode(fontNamed: "HiraginoSans-W6")
            label.text = unlocked ? level.title : "？？？"
            label.fontSize = 16
            label.fontColor = .white
            label.position = CGPoint(x: 0, y: -67)
            label.zPosition = 3
            root.addChild(label)

            let labelBackdrop = SKShapeNode(rectOf: CGSize(width: 112, height: 28), cornerRadius: 10)
            labelBackdrop.fillColor = SKColor.black.withAlphaComponent(0.58)
            labelBackdrop.strokeColor = .clear
            labelBackdrop.position = CGPoint(x: 0, y: -60)
            labelBackdrop.zPosition = 2
            root.addChild(labelBackdrop)

            addChild(root)
            levelNodes[level.id] = root
        }
    }

    private func playUnlockAnimationIfNeeded() {
        guard !hasPlayedUnlockAnimation,
              let fromID = unlockedFromLevelID,
              let next = LevelCatalog.nextLevel(after: fromID),
              LevelProgressStore.shared.isUnlocked(next.id),
              let start = levelPositions[fromID],
              let end = levelPositions[next.id] else { return }
        hasPlayedUnlockAnimation = true

        let path = curvePath(from: start, to: end)
        for index in 0..<6 {
            let bean = SKShapeNode(ellipseOf: CGSize(width: 13, height: 9))
            bean.fillColor = SKColor(red: 1.0, green: 0.91, blue: 0.24, alpha: 1)
            bean.strokeColor = .black.withAlphaComponent(0.45)
            bean.lineWidth = 1.5
            bean.position = start
            bean.zPosition = 20
            bean.alpha = 0
            addChild(bean)
            bean.run(.sequence([
                .wait(forDuration: Double(index) * 0.11),
                .fadeIn(withDuration: 0.08),
                .follow(path, asOffset: false, orientToPath: true, duration: 1.0),
                .fadeOut(withDuration: 0.16),
                .removeFromParent()
            ]))
        }

        run(.sequence([
            .wait(forDuration: 1.58),
            .run { [weak self] in self?.showUnlockedMessage(for: next) }
        ]))
    }

    private func showUnlockedMessage(for level: LevelConfiguration) {
        levelNodes[level.id]?.run(.sequence([
            .scale(to: 1.18, duration: 0.16),
            .scale(to: 0.94, duration: 0.11),
            .scale(to: 1.0, duration: 0.10)
        ]))

        let message = SKLabelNode(fontNamed: "HiraginoSans-W6")
        message.text = "ステージ \(level.id) 解放！"
        message.fontSize = 25
        message.fontColor = .white
        message.position = CGPoint(x: size.width / 2, y: safeAreaInsets.bottom + 28)
        message.zPosition = 40
        addChild(message)
        message.run(.sequence([
            .fadeIn(withDuration: 0.18),
            .wait(forDuration: 1.3),
            .fadeOut(withDuration: 0.35),
            .removeFromParent()
        ]))
    }

    private func curvePath(from start: CGPoint, to end: CGPoint) -> CGPath {
        let path = CGMutablePath()
        path.move(to: start)
        path.addQuadCurve(to: end, control: curveControlPoint(from: start, to: end))
        return path
    }

    private func pointOnCurve(from start: CGPoint, to end: CGPoint, progress: CGFloat) -> CGPoint {
        let control = curveControlPoint(from: start, to: end)
        let inverse = 1 - progress
        return CGPoint(
            x: inverse * inverse * start.x + 2 * inverse * progress * control.x + progress * progress * end.x,
            y: inverse * inverse * start.y + 2 * inverse * progress * control.y + progress * progress * end.y
        )
    }

    private func curveControlPoint(from start: CGPoint, to end: CGPoint) -> CGPoint {
        CGPoint(x: (start.x + end.x) / 2, y: max(start.y, end.y) + size.height * 0.09)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, !isOpeningLevel else { return }
        let location = touch.location(in: self)
        if nodes(at: location).contains(where: { nodeOrAncestor($0, hasName: "unit_guide_button") }) {
            isOpeningLevel = true
            let guide = UnitGuideScene(size: size)
            guide.scaleMode = scaleMode
            view?.presentScene(guide, transition: .push(with: .left, duration: 0.38))
            return
        }
        guard let touched = nodes(at: location).first(where: { node in
            var current: SKNode? = node
            while let candidate = current {
                if candidate.name?.hasPrefix("level_") == true { return true }
                current = candidate.parent
            }
            return false
        }) else { return }

        var current: SKNode? = touched
        while current?.name?.hasPrefix("level_") != true { current = current?.parent }
        guard let name = current?.name,
              let id = Int(name.replacingOccurrences(of: "level_", with: "")),
              LevelProgressStore.shared.isUnlocked(id),
              let level = LevelCatalog.level(id: id) else { return }

        isOpeningLevel = true
        current?.run(.sequence([.scale(to: 0.90, duration: 0.06), .scale(to: 1.0, duration: 0.08)]))
        run(.sequence([
            .wait(forDuration: 0.12),
            .run { [weak self] in
                guard let self else { return }
                let game = GameScene(size: self.size)
                game.levelConfiguration = level
                game.scaleMode = self.scaleMode
                self.view?.presentScene(game, transition: .doorsOpenHorizontal(withDuration: 0.45))
            }
        ]))
    }

    private func nodeOrAncestor(_ node: SKNode, hasName name: String) -> Bool {
        var current: SKNode? = node
        while let candidate = current {
            if candidate.name == name { return true }
            current = candidate.parent
        }
        return false
    }
}
