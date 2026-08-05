import SpriteKit
import UIKit

final class UnitGuideScene: SKScene {
    private enum DetailPage {
        case profile
        case abilities
    }

    private var safeAreaInsets: UIEdgeInsets = .zero
    private var selectedUnitID: String?
    private var detailPage: DetailPage = .profile
    private var detailNode: SKNode?
    private var isReturning = false

    private var playerDefinitions: [UnitDefinition] {
        UnitDefinitionCatalog.playerDefinitions
    }

    private var unlockedUnitIDs: Set<String> {
        let ids = LevelCatalog.levels
            .filter { LevelProgressStore.shared.isUnlocked($0.id) }
            .flatMap(\.playerUnits)
            .compactMap { UnitKind(configurationName: $0)?.id }
        return Set(ids)
    }

    override func didMove(to view: SKView) {
        BackgroundMusicPlayer.shared.startTitleMusic()
        safeAreaInsets = view.safeAreaInsets
        size = view.bounds.size
        selectedUnitID = playerDefinitions.first(where: { unlockedUnitIDs.contains($0.id) })?.id
            ?? playerDefinitions.first?.id
        rebuildScene()
    }

    func resizeViewport(to viewportSize: CGSize, safeAreaInsets: UIEdgeInsets) {
        guard viewportSize != .zero else { return }
        guard size != viewportSize || self.safeAreaInsets != safeAreaInsets else { return }
        self.safeAreaInsets = safeAreaInsets
        size = viewportSize
        rebuildScene()
    }

    private func rebuildScene() {
        removeAllChildren()
        backgroundColor = SKColor(red: 0.16, green: 0.25, blue: 0.34, alpha: 1)
        addBackground()
        addHeader()
        addPortraitPanel()
        updateDetailPanel()
    }

    private func addBackground() {
        if let image = UIImage(named: "unit_guide_background") {
            let background = SKSpriteNode(texture: SKTexture(image: image))
            background.size = size
            background.position = CGPoint(x: size.width / 2, y: size.height / 2)
            background.zPosition = -100
            addChild(background)
        }
    }

    private func addHeader() {
        let backButton = SKShapeNode(rectOf: CGSize(width: 104, height: 42), cornerRadius: 13)
        backButton.name = "guide_back"
        backButton.fillColor = SKColor.black.withAlphaComponent(0.70)
        backButton.strokeColor = .white
        backButton.lineWidth = 2
        backButton.position = CGPoint(
            x: safeAreaInsets.left + 65,
            y: size.height - safeAreaInsets.top - 34
        )
        backButton.zPosition = 30
        addChild(backButton)

        let backLabel = SKLabelNode(fontNamed: "HiraginoSans-W6")
        backLabel.text = "‹ もどる"
        backLabel.fontSize = 17
        backLabel.fontColor = .white
        backLabel.verticalAlignmentMode = .center
        backButton.addChild(backLabel)

        let title = SKLabelNode(fontNamed: "HiraginoSans-W6")
        title.text = "ユニット紹介"
        title.fontSize = min(max(size.height * 0.066, 26), 38)
        title.fontColor = .white
        title.position = CGPoint(
            x: size.width / 2 + (safeAreaInsets.left - safeAreaInsets.right) / 2,
            y: size.height - safeAreaInsets.top - title.fontSize - 3
        )
        title.zPosition = 30
        addChild(title)
    }

    private func addPortraitPanel() {
        let panelLeft = safeAreaInsets.left + 18
        let panelBottom = safeAreaInsets.bottom + 18
        let panelTop = size.height - safeAreaInsets.top - 66
        let panelWidth = min(max(size.width * 0.31, 220), 310)
        let panelHeight = max(panelTop - panelBottom, 1)

        let panel = SKShapeNode(rectOf: CGSize(width: panelWidth, height: panelHeight), cornerRadius: 20)
        panel.fillColor = SKColor.black.withAlphaComponent(0.45)
        panel.strokeColor = SKColor.white.withAlphaComponent(0.35)
        panel.lineWidth = 2
        panel.position = CGPoint(x: panelLeft + panelWidth / 2, y: panelBottom + panelHeight / 2)
        panel.zPosition = 5
        addChild(panel)

        let columns = 2
        let rows = max(1, Int(ceil(Double(playerDefinitions.count) / Double(columns))))
        let cellWidth = panelWidth / CGFloat(columns)
        let cellHeight = panelHeight / CGFloat(rows)
        let portraitRadius = min(37, max(25, min(cellWidth * 0.30, cellHeight * 0.30)))

        for (index, definition) in playerDefinitions.enumerated() {
            let column = index % columns
            let row = index / columns
            let root = SKNode()
            root.name = "guide_unit_\(definition.id)"
            root.position = CGPoint(
                x: -panelWidth / 2 + cellWidth * (CGFloat(column) + 0.5),
                y: panelHeight / 2 - cellHeight * (CGFloat(row) + 0.5)
            )

            let isUnlocked = unlockedUnitIDs.contains(definition.id)
            let isSelected = definition.id == selectedUnitID
            let portrait = SKShapeNode(circleOfRadius: portraitRadius)
            portrait.fillColor = isUnlocked
                ? SKColor(red: 0.96, green: 0.79, blue: 0.24, alpha: 1)
                : SKColor(white: 0.28, alpha: 1)
            portrait.strokeColor = isSelected ? .systemCyan : .white
            portrait.lineWidth = isSelected ? 5 : 2
            root.addChild(portrait)

            if isUnlocked, let image = UIImage(named: definition.buttonImageName) {
                let icon = SKSpriteNode(texture: SKTexture(image: image))
                let source = image.size
                let maxSide = portraitRadius * 1.55
                let scale = min(maxSide / max(source.width, 1), maxSide / max(source.height, 1))
                icon.size = CGSize(width: source.width * scale, height: source.height * scale)
                icon.zPosition = 1
                portrait.addChild(icon)
            } else {
                let question = SKLabelNode(fontNamed: "Avenir-Heavy")
                question.text = "?"
                question.fontSize = portraitRadius * 1.15
                question.fontColor = .white
                question.verticalAlignmentMode = .center
                question.zPosition = 1
                portrait.addChild(question)
            }

            let name = SKLabelNode(fontNamed: "HiraginoSans-W6")
            name.text = isUnlocked ? definition.displayName : "？？？"
            name.fontSize = min(14, cellHeight * 0.16)
            name.fontColor = .white
            name.position = CGPoint(x: 0, y: -portraitRadius - 18)
            root.addChild(name)
            panel.addChild(root)
        }
    }

    private func updateDetailPanel() {
        detailNode?.removeFromParent()
        guard let selectedUnitID,
              let definition = playerDefinitions.first(where: { $0.id == selectedUnitID }) else { return }

        let left = safeAreaInsets.left + min(max(size.width * 0.31, 220), 310) + 36
        let right = size.width - safeAreaInsets.right - 18
        let bottom = safeAreaInsets.bottom + 18
        let top = size.height - safeAreaInsets.top - 66
        let panelSize = CGSize(width: max(right - left, 1), height: max(top - bottom, 1))
        let root = SKNode()
        root.position = CGPoint(x: left + panelSize.width / 2, y: bottom + panelSize.height / 2)
        root.zPosition = 6
        addChild(root)
        detailNode = root

        let panel = SKShapeNode(rectOf: panelSize, cornerRadius: 20)
        panel.fillColor = SKColor(red: 0.96, green: 0.94, blue: 0.84, alpha: 0.96)
        panel.strokeColor = SKColor.black.withAlphaComponent(0.75)
        panel.lineWidth = 3
        root.addChild(panel)

        addPageSwitch(to: root, panelSize: panelSize)

        let unlocked = unlockedUnitIDs.contains(definition.id)
        guard unlocked else {
            let question = SKLabelNode(fontNamed: "Avenir-Heavy")
            question.text = "?"
            question.fontSize = min(panelSize.height * 0.40, 150)
            question.fontColor = SKColor(white: 0.28, alpha: 1)
            question.verticalAlignmentMode = .center
            question.position.y = 22
            root.addChild(question)

            let locked = SKLabelNode(fontNamed: "HiraginoSans-W6")
            locked.text = "ステージを進めると解放されます"
            locked.fontSize = 19
            locked.fontColor = .darkGray
            locked.position.y = -panelSize.height * 0.30
            root.addChild(locked)
            return
        }

        switch detailPage {
        case .profile:
            addProfilePage(for: definition, to: root, panelSize: panelSize)
        case .abilities:
            addAbilitiesPage(for: definition, to: root, panelSize: panelSize)
        }
    }

    private func addPageSwitch(to root: SKNode, panelSize: CGSize) {
        let switchSize = CGSize(width: min(244, panelSize.width * 0.48), height: 38)
        let switchRoot = SKNode()
        switchRoot.position = CGPoint(x: panelSize.width / 2 - switchSize.width / 2 - 18, y: panelSize.height / 2 - 30)
        switchRoot.zPosition = 20
        root.addChild(switchRoot)

        let background = SKShapeNode(rectOf: switchSize, cornerRadius: 12)
        background.fillColor = SKColor.black.withAlphaComponent(0.16)
        background.strokeColor = SKColor.black.withAlphaComponent(0.45)
        background.lineWidth = 2
        switchRoot.addChild(background)

        let segmentWidth = switchSize.width / 2
        addSwitchSegment(
            name: "guide_tab_profile",
            title: "キャラ紹介",
            selected: detailPage == .profile,
            x: -segmentWidth / 2,
            width: segmentWidth,
            to: switchRoot
        )
        addSwitchSegment(
            name: "guide_tab_abilities",
            title: "能力紹介",
            selected: detailPage == .abilities,
            x: segmentWidth / 2,
            width: segmentWidth,
            to: switchRoot
        )
    }

    private func addSwitchSegment(
        name: String,
        title: String,
        selected: Bool,
        x: CGFloat,
        width: CGFloat,
        to parent: SKNode
    ) {
        let segment = SKShapeNode(rectOf: CGSize(width: width - 3, height: 34), cornerRadius: 10)
        segment.name = name
        segment.fillColor = selected
            ? SKColor(red: 0.16, green: 0.55, blue: 0.74, alpha: 1)
            : .clear
        segment.strokeColor = .clear
        segment.position.x = x
        parent.addChild(segment)

        let label = SKLabelNode(fontNamed: "HiraginoSans-W6")
        label.text = title
        label.fontSize = 15
        label.fontColor = selected ? .white : .darkGray
        label.verticalAlignmentMode = .center
        segment.addChild(label)
    }

    private func addProfilePage(for definition: UnitDefinition, to root: SKNode, panelSize: CGSize) {
        let contentLeft = -panelSize.width / 2 + 28
        let title = SKLabelNode(fontNamed: "HiraginoSans-W6")
        title.text = definition.displayName
        title.fontSize = min(max(panelSize.height * 0.095, 25), 38)
        title.fontColor = .black
        title.horizontalAlignmentMode = .left
        title.position = CGPoint(x: contentLeft, y: panelSize.height / 2 - 94)
        root.addChild(title)

        let portraitRadius = min(62, panelSize.height * 0.20)
        let portrait = SKShapeNode(circleOfRadius: portraitRadius)
        portrait.fillColor = SKColor(red: 0.96, green: 0.79, blue: 0.24, alpha: 1)
        portrait.strokeColor = .black
        portrait.lineWidth = 3
        portrait.position = CGPoint(
            x: contentLeft + portraitRadius,
            y: -panelSize.height * 0.08
        )
        root.addChild(portrait)

        if let image = UIImage(named: definition.buttonImageName) {
            let icon = SKSpriteNode(texture: SKTexture(image: image))
            let source = image.size
            let maxSide = portraitRadius * 1.65
            let scale = min(maxSide / max(source.width, 1), maxSide / max(source.height, 1))
            icon.size = CGSize(width: source.width * scale, height: source.height * scale)
            portrait.addChild(icon)
        }

        let introduction = SKLabelNode(fontNamed: "HiraginoSans-W3")
        introduction.text = definition.introductionText
        introduction.fontSize = min(max(panelSize.height * 0.048, 15), 20)
        introduction.fontColor = SKColor(white: 0.18, alpha: 1)
        introduction.horizontalAlignmentMode = .left
        introduction.verticalAlignmentMode = .top
        introduction.numberOfLines = 0
        introduction.preferredMaxLayoutWidth = max(panelSize.width - portraitRadius * 2 - 88, 120)
        introduction.position = CGPoint(
            x: contentLeft + portraitRadius * 2 + 24,
            y: panelSize.height / 2 - 120
        )
        root.addChild(introduction)
    }

    private func addAbilitiesPage(for definition: UnitDefinition, to root: SKNode, panelSize: CGSize) {
        let contentLeft = -panelSize.width / 2 + 28
        let title = SKLabelNode(fontNamed: "HiraginoSans-W6")
        title.text = "\(definition.displayName)の能力"
        title.fontSize = min(max(panelSize.height * 0.075, 22), 32)
        title.fontColor = .black
        title.horizontalAlignmentMode = .left
        title.position = CGPoint(x: contentLeft, y: panelSize.height / 2 - 92)
        root.addChild(title)

        let stats: [(String, String)] = [
            ("HP", "\(definition.maxHP)"),
            ("攻撃力", "\(definition.attack)"),
            ("攻撃間隔", String(format: "%.2f 秒", definition.attackInterval)),
            ("移動速度", formatNumber(definition.moveSpeed)),
            ("攻撃距離", formatNumber(definition.range)),
            ("召喚費用", "\(definition.cost)"),
            ("クールタイム", String(format: "%.2f 秒", definition.cooldown))
        ]
        let statTop = panelSize.height * 0.12
        let rowHeight = min(36, panelSize.height * 0.105)
        let columns = 2
        let columnWidth = (panelSize.width - 56) / CGFloat(columns)
        for (index, stat) in stats.enumerated() {
            let column = index % columns
            let row = index / columns
            let x = contentLeft + CGFloat(column) * columnWidth
            let y = statTop - CGFloat(row) * rowHeight

            let key = SKLabelNode(fontNamed: "HiraginoSans-W6")
            key.text = stat.0
            key.fontSize = min(16, rowHeight * 0.46)
            key.fontColor = .darkGray
            key.horizontalAlignmentMode = .left
            key.position = CGPoint(x: x, y: y)
            root.addChild(key)

            let value = SKLabelNode(fontNamed: "Avenir-Heavy")
            value.text = stat.1
            value.fontSize = min(19, rowHeight * 0.56)
            value.fontColor = .black
            value.horizontalAlignmentMode = .right
            value.position = CGPoint(x: x + columnWidth - 16, y: y)
            root.addChild(value)
        }
    }

    private func formatNumber(_ value: Double) -> String {
        value.rounded() == value ? String(Int(value)) : String(format: "%.1f", value)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, !isReturning else { return }
        let touchedNodes = nodes(at: touch.location(in: self))
        if touchedNodes.contains(where: { nodeOrAncestor($0, hasName: "guide_back") }) {
            isReturning = true
            let scene = LevelSelectScene(size: size)
            scene.scaleMode = scaleMode
            view?.presentScene(scene, transition: .crossFade(withDuration: 0.35))
            return
        }
        if touchedNodes.contains(where: { nodeOrAncestor($0, hasName: "guide_tab_profile") }) {
            detailPage = .profile
            rebuildScene()
            return
        }
        if touchedNodes.contains(where: { nodeOrAncestor($0, hasName: "guide_tab_abilities") }) {
            detailPage = .abilities
            rebuildScene()
            return
        }

        for definition in playerDefinitions where touchedNodes.contains(where: {
            nodeOrAncestor($0, hasName: "guide_unit_\(definition.id)")
        }) {
            selectedUnitID = definition.id
            rebuildScene()
            return
        }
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
