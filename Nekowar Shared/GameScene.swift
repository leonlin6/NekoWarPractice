//
//  GameScene.swift
//  Nekowar Shared
//
//  Created by Leon on 2026/6/13.
//

import SpriteKit
import UIKit

final class StartScene: SKScene {
    private enum ArtAssets {
        static let background = "start_background"
    }

    private var safeAreaInsets: UIEdgeInsets = .zero
    private let backgroundNode = SKSpriteNode()
    private let startButtonShadow = SKShapeNode()
    private let startButton = SKShapeNode()
    private let startButtonHighlight = SKShapeNode()
    private let startButtonBottomAccent = SKShapeNode()
    private let startButtonLabelShadow = SKLabelNode(fontNamed: "HiraginoSans-W6")
    private let startButtonLabel = SKLabelNode(fontNamed: "HiraginoSans-W6")
    private var isStartingGame = false

    override func didMove(to view: SKView) {
        BackgroundMusicPlayer.shared.startTitleMusic()
        safeAreaInsets = view.safeAreaInsets
        size = view.bounds.size
        setup()
        layoutScene()
    }

    func resizeViewport(to viewportSize: CGSize, safeAreaInsets: UIEdgeInsets) {
        guard viewportSize != .zero else { return }
        self.safeAreaInsets = safeAreaInsets
        size = viewportSize
        layoutScene()
    }

    private func setup() {
        backgroundColor = .black
        setupBackground()
        setupStartButton()
    }

    private func setupBackground() {
        if let image = UIImage(named: ArtAssets.background) {
            backgroundNode.texture = SKTexture(image: image)
            backgroundNode.zPosition = -100
            addChild(backgroundNode)
            return
        }

        let sky = SKShapeNode(rectOf: size)
        sky.fillColor = SKColor(red: 0.82, green: 0.94, blue: 1.0, alpha: 1)
        sky.strokeColor = .clear
        sky.position = CGPoint(x: size.width / 2, y: size.height / 2)
        sky.zPosition = -100
        addChild(sky)

        let ground = SKShapeNode(rectOf: CGSize(width: size.width, height: 70))
        ground.fillColor = SKColor(red: 0.90, green: 0.77, blue: 0.48, alpha: 1)
        ground.strokeColor = .black
        ground.lineWidth = 4
        ground.position = CGPoint(x: size.width / 2, y: 35)
        ground.zPosition = -50
        addChild(ground)

        let mascot = makeMascot()
        mascot.position = CGPoint(x: size.width / 2, y: size.height * 0.50)
        mascot.zPosition = 5
        mascot.setScale(2.1)
        addChild(mascot)
    }

    private func setupStartButton() {
        startButtonShadow.fillColor = SKColor.black.withAlphaComponent(0.62)
        startButtonShadow.strokeColor = .clear
        startButtonShadow.zPosition = 9
        addChild(startButtonShadow)

        startButton.name = "startButton"
        startButton.fillColor = SKColor(red: 1.0, green: 0.67, blue: 0.04, alpha: 1)
        startButton.strokeColor = SKColor(red: 0.10, green: 0.07, blue: 0.02, alpha: 1)
        startButton.lineWidth = 5
        startButton.zPosition = 10
        addChild(startButton)

        startButtonHighlight.fillColor = SKColor(red: 1.0, green: 0.94, blue: 0.38, alpha: 0.72)
        startButtonHighlight.strokeColor = .clear
        startButtonHighlight.zPosition = 1
        startButton.addChild(startButtonHighlight)

        startButtonBottomAccent.fillColor = SKColor(red: 0.78, green: 0.35, blue: 0.01, alpha: 0.72)
        startButtonBottomAccent.strokeColor = .clear
        startButtonBottomAccent.zPosition = 1
        startButton.addChild(startButtonBottomAccent)

        startButtonLabelShadow.text = "ゲームスタート"
        startButtonLabelShadow.fontColor = SKColor.black.withAlphaComponent(0.75)
        startButtonLabelShadow.horizontalAlignmentMode = .center
        startButtonLabelShadow.verticalAlignmentMode = .center
        startButtonLabelShadow.zPosition = 2
        startButton.addChild(startButtonLabelShadow)

        startButtonLabel.text = "ゲームスタート"
        startButtonLabel.fontColor = .white
        startButtonLabel.horizontalAlignmentMode = .center
        startButtonLabel.verticalAlignmentMode = .center
        startButtonLabel.zPosition = 3
        startButton.addChild(startButtonLabel)
    }

    private func makeMascot() -> SKNode {
        let root = SKNode()
        let body = SKShapeNode(rectOf: CGSize(width: 44, height: 34), cornerRadius: 10)
        body.fillColor = .white
        body.strokeColor = .black
        body.lineWidth = 3
        root.addChild(body)

        for x in [-12.0, 12.0] {
            let ear = SKShapeNode(path: {
                let p = UIBezierPath()
                p.move(to: CGPoint(x: -7, y: 16))
                p.addLine(to: CGPoint(x: 0, y: 30))
                p.addLine(to: CGPoint(x: 7, y: 16))
                p.close()
                return p.cgPath
            }())
            ear.fillColor = .white
            ear.strokeColor = .black
            ear.lineWidth = 3
            ear.position.x = x
            root.addChild(ear)
        }

        for x in [-9.0, 9.0] {
            let eye = SKShapeNode(circleOfRadius: 2.5)
            eye.fillColor = .black
            eye.strokeColor = .clear
            eye.position = CGPoint(x: x, y: 4)
            root.addChild(eye)
        }

        let mouth = SKShapeNode(rectOf: CGSize(width: 14, height: 4), cornerRadius: 2)
        mouth.fillColor = .black
        mouth.strokeColor = .clear
        mouth.position = CGPoint(x: 0, y: -8)
        root.addChild(mouth)

        return root
    }

    private func layoutScene() {
        let centerX = size.width / 2 + (safeAreaInsets.left - safeAreaInsets.right) / 2
        if backgroundNode.texture != nil {
            backgroundNode.size = size
            backgroundNode.position = CGPoint(x: size.width / 2, y: size.height / 2)
        }

        let buttonSize = CGSize(
            width: min(max(size.width * 0.27, 210), 300),
            height: min(max(size.height * 0.12, 52), 68)
        )
        let buttonY = max(safeAreaInsets.bottom + buttonSize.height / 2 + 18, size.height * 0.25)
        let buttonPath = Self.roundedRectPath(size: buttonSize, cornerRadius: buttonSize.height * 0.18)
        startButton.path = buttonPath
        startButton.position = CGPoint(x: centerX, y: buttonY)
        startButtonShadow.path = buttonPath
        startButtonShadow.position = CGPoint(x: centerX + 5, y: buttonY - 6)

        startButtonHighlight.path = Self.roundedRectPath(
            size: CGSize(width: buttonSize.width - 14, height: buttonSize.height * 0.36),
            cornerRadius: buttonSize.height * 0.12
        )
        startButtonHighlight.position = CGPoint(x: 0, y: buttonSize.height * 0.20)
        startButtonBottomAccent.path = Self.roundedRectPath(
            size: CGSize(width: buttonSize.width - 16, height: 5),
            cornerRadius: 2.5
        )
        startButtonBottomAccent.position = CGPoint(x: 0, y: -buttonSize.height / 2 + 8)

        let fontSize = min(max(buttonSize.height * 0.38, 21), 28)
        startButtonLabel.fontSize = fontSize
        startButtonLabel.position = CGPoint(x: 0, y: -1)
        startButtonLabelShadow.fontSize = fontSize
        startButtonLabelShadow.position = CGPoint(x: 2, y: -3)
    }

    private static func roundedRectPath(size: CGSize, cornerRadius: CGFloat) -> CGPath {
        let rect = CGRect(
            x: -size.width / 2,
            y: -size.height / 2,
            width: size.width,
            height: size.height
        )
        return UIBezierPath(roundedRect: rect, cornerRadius: cornerRadius).cgPath
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, !isStartingGame else { return }
        guard startButton.contains(touch.location(in: self)) else { return }
        isStartingGame = true
        startButton.run(SKAction.sequence([
            SKAction.scale(to: 0.94, duration: 0.06),
            SKAction.scale(to: 1.0, duration: 0.08)
        ]))
        run(SKAction.sequence([
            SKAction.wait(forDuration: 0.12),
            SKAction.run { [weak self] in
                guard let self else { return }
                let levelSelect = LevelSelectScene(size: self.size)
                levelSelect.scaleMode = self.scaleMode
                self.view?.presentScene(
                    levelSelect,
                    transition: SKTransition.crossFade(withDuration: 0.45)
                )
            }
        ]))
    }
}

class GameScene: SKScene, SKPhysicsContactDelegate {
    private enum ArtAssets {
        static let background = "battle_background_starry"
        static let road = "road_texture"
        static let roadGrass = "road_texture_grasswide"
        static let enemyVictory = "enemy_victory"
        static let playerVictory = "player_victory"
    }

    private enum GameState {
        case playing
        case gameOver
    }

    // MARK: - UI
    private var moneyLabel: SKLabelNode!
    private var moneyPanel: SKShapeNode!
    private var summonBarPanel: SKShapeNode!
    private var unitButtons: [UnitKind: SKShapeNode] = [:]
    private var cooldownBars: [UnitKind: SKShapeNode] = [:]
    private var restartLabel: SKLabelNode?
    private var restartTitle: SKLabelNode?
    private var gameOverImage: SKSpriteNode?
    private var gameOverVictory: Bool?
    private var newlyUnlockedLevelID: Int?
    private var safeAreaInsets: UIEdgeInsets = .zero

    var levelConfiguration: LevelConfiguration = LevelCatalog.levels[0]

    // MARK: - Gameplay
    private var playerBase: BaseNode!
    private var enemyBase: BaseNode!
    private var backgroundLayer: SKNode!
    private var ground: SKNode!
    private let gameCamera = SKCameraNode()
    private var worldWidth: CGFloat = 0
    private let worldWidthMultiplier: CGFloat = 1.5
    private let safeWorldMargin: CGFloat = 16
    private let visualEdgeBleed: CGFloat = 4
    private let unitButtonScale: CGFloat = 1.5
    private let summonBarVerticalPadding: CGFloat = 6
    private let buttonBottomPadding: CGFloat = 7.5
    private let towerZPosition: CGFloat = 2_000
    private let unitBaseZPosition: CGFloat = 10_000
    private let unitButtonZPosition: CGFloat = 20_000
    private let baseSize = CGSize(width: 40, height: 120)
    private var lastTouchX: CGFloat?
    private var didPan = false

    private var money: Int = 1000
    private let moneyMax: Int = 1000
    private var incomeTimer: TimeInterval = 0
    private let incomeInterval: TimeInterval = 0.1
    private let incomePerTick: Int = 3

    private var unitCooldowns: [UnitKind: TimeInterval] = [:]
    private var enemySpawnSchedule: [(
        time: TimeInterval,
        kind: UnitKind,
        laneIndex: Int,
        configuration: EnemyUnitConfiguration
    )] = []
    private var battleElapsedTime: TimeInterval = 0
    private var pendingEnemyBruteBurstThresholds: [CGFloat] = [0.75, 0.50, 0.25]
    private let enemyBruteBurstDamage = 500
    private let attackDistanceTolerance: CGFloat = 0.5

    private var lastUpdateTime: TimeInterval = 0
    private var gameState: GameState = .playing
    private var isGameOver = false

    private var availablePlayerKinds: [UnitKind] {
        let configured = levelConfiguration.playableUnits
        return configured.isEmpty ? [.cat] : configured
    }

    private var unitButtonHeight: CGFloat {
        min(max(size.height * 0.135, 48), 60) * unitButtonScale
    }

    private var summonBarHeight: CGFloat {
        unitButtonHeight + summonBarVerticalPadding * 2
    }

    private var baseRoadHeight: CGFloat {
        size.height * 0.30
    }

    private var roadGrassExtensionHeight: CGFloat {
        let buttonAreaTop = buttonBottomPadding + unitButtonHeight
        let originalBottomGrassHeight = baseRoadHeight * 0.20
        return max(buttonAreaTop - originalBottomGrassHeight, 0)
    }

    private var roadHeight: CGFloat {
        baseRoadHeight + roadGrassExtensionHeight
    }

    private var roadTopY: CGFloat {
        roadHeight
    }

    private var dirtRoadCenterY: CGFloat {
        roadGrassExtensionHeight + baseRoadHeight * 0.475
    }

    private var baseY: CGFloat {
        dirtRoadCenterY + baseSize.height / 2
    }

    private var laneSpacing: CGFloat {
        max(baseRoadHeight * 0.10, 30)
    }

    private var laneOffsets: [CGFloat] {
        [0, -laneSpacing, -laneSpacing * 2]
    }

    private var laneY: CGFloat {
        roadGrassExtensionHeight + baseRoadHeight * 0.70
    }

    private var unitButtonSize: CGSize {
        let height = unitButtonHeight
        return CGSize(width: height * 1.32, height: height)
    }

    private var visualWorldLeft: CGFloat {
        -safeAreaInsets.left - safeWorldMargin - visualEdgeBleed
    }

    private var visualWorldRight: CGFloat {
        worldWidth + safeAreaInsets.right + safeWorldMargin + visualEdgeBleed
    }

    private var visualWorldWidth: CGFloat {
        visualWorldRight - visualWorldLeft
    }

    private var visualWorldCenterX: CGFloat {
        (visualWorldLeft + visualWorldRight) / 2
    }

    override func didMove(to view: SKView) {
        BackgroundMusicPlayer.shared.startGamePlaylist()
        backgroundColor = SKColor.white
        physicsWorld.contactDelegate = self
        safeAreaInsets = view.safeAreaInsets
        let viewportSize = view.bounds.size
        self.size = viewportSize
        worldWidth = viewportSize.width * worldWidthMultiplier
        setupCamera()
        setupWorld()
        setupUI()
        prepareEnemySpawnSchedule()
        gameCamera.position.x = rightCameraLimit()
        clampCameraToWorld()
        updateButtonsAppearance()
    }

    func resizeViewport(to viewportSize: CGSize, safeAreaInsets: UIEdgeInsets) {
        guard viewportSize != .zero else { return }
        self.safeAreaInsets = safeAreaInsets
        let oldWorldWidth = worldWidth
        size = viewportSize
        worldWidth = viewportSize.width * worldWidthMultiplier

        if oldWorldWidth > 0, enemyBase != nil {
            let scale = worldWidth / oldWorldWidth
            backgroundLayer?.removeFromParent()
            setupBattleBackground()
            updateGroundLayout()
            playerBase.position = CGPoint(x: worldWidth - 60, y: baseY)
            enemyBase.position = CGPoint(x: 60, y: baseY)
            children.compactMap { $0 as? Unit }.forEach { unit in
                unit.position.x *= scale
            }
        }

        clampCameraToWorld()
        layoutUI()
    }

    private func setupCamera() {
        gameCamera.position = CGPoint(x: rightCameraLimit(), y: size.height / 2)
        addChild(gameCamera)
        camera = gameCamera
    }

    private func setupWorld() {
        setupBattleBackground()

        // ground
        ground = SKNode()
        ground.zPosition = 0
        updateGroundLayout()
        addChild(ground)

        // bases
        playerBase = BaseNode(team: Team.player, size: baseSize)
        playerBase.position = CGPoint(x: worldWidth - 60, y: baseY)
        playerBase.zPosition = towerZPosition
        addChild(playerBase)

        enemyBase = BaseNode(team: Team.enemy, size: baseSize)
        enemyBase.position = CGPoint(x: 60, y: baseY)
        enemyBase.zPosition = towerZPosition
        addChild(enemyBase)
    }

    private func updateGroundLayout() {
        ground.removeAllChildren()
        ground.position = .zero

        if roadGrassExtensionHeight > 0 {
            let grassSource = SKTexture(imageNamed: ArtAssets.roadGrass)
            let grassTexture = SKTexture(
                rect: CGRect(x: 0, y: 0, width: 1, height: 0.60),
                in: grassSource
            )
            addGroundTiles(
                texture: grassTexture,
                height: roadGrassExtensionHeight + 0.5,
                centerY: roadGrassExtensionHeight / 2
            )
        }

        let roadTexture = SKTexture(imageNamed: ArtAssets.road)
        addGroundTiles(
            texture: roadTexture,
            height: baseRoadHeight,
            centerY: roadGrassExtensionHeight + baseRoadHeight / 2
        )
    }

    private func addGroundTiles(texture: SKTexture, height: CGFloat, centerY: CGFloat) {
        texture.filteringMode = .linear
        let textureSize = texture.size()
        guard height > 0, textureSize.width > 0, textureSize.height > 0 else { return }

        let tileWidth = height * textureSize.width / textureSize.height
        let tileCount = Int(ceil(visualWorldWidth / tileWidth)) + 1
        for index in 0..<tileCount {
            let tile = SKSpriteNode(texture: texture)
            tile.size = CGSize(width: tileWidth + 0.5, height: height)
            tile.position = CGPoint(
                x: visualWorldLeft + tileWidth / 2 + CGFloat(index) * tileWidth,
                y: centerY
            )
            ground.addChild(tile)
        }
    }

    private func setupBattleBackground() {
        backgroundLayer = SKNode()
        backgroundLayer.zPosition = -100
        addChild(backgroundLayer)
        let backgroundBottomY = roadTopY
        let backgroundHeight = max(size.height - backgroundBottomY, 1)

        if let image = UIImage(named: levelConfiguration.battleBackgroundImageName) {
            let texture = SKTexture(image: image)
            let background = SKSpriteNode(texture: texture)
            background.size = CGSize(width: visualWorldWidth, height: backgroundHeight)
            background.position = CGPoint(
                x: visualWorldCenterX,
                y: backgroundBottomY + backgroundHeight / 2
            )
            background.zPosition = -100
            backgroundLayer.addChild(background)
            return
        }

        let sky = SKShapeNode(rectOf: CGSize(width: visualWorldWidth, height: backgroundHeight))
        sky.fillColor = SKColor(red: 0.82, green: 0.94, blue: 1.0, alpha: 1)
        sky.strokeColor = .clear
        sky.position = CGPoint(
            x: visualWorldCenterX,
            y: backgroundBottomY + backgroundHeight / 2
        )
        backgroundLayer.addChild(sky)

        let sun = SKShapeNode(circleOfRadius: 34)
        sun.fillColor = SKColor(red: 1.0, green: 0.88, blue: 0.28, alpha: 1)
        sun.strokeColor = .black
        sun.lineWidth = 3
        sun.position = CGPoint(
            x: visualWorldLeft + visualWorldWidth * 0.18,
            y: backgroundBottomY + backgroundHeight * 0.76
        )
        backgroundLayer.addChild(sun)

        addCloud(
            at: CGPoint(
                x: visualWorldLeft + visualWorldWidth * 0.34,
                y: backgroundBottomY + backgroundHeight * 0.72
            ),
            scale: 1.1
        )
        addCloud(
            at: CGPoint(
                x: visualWorldLeft + visualWorldWidth * 0.68,
                y: backgroundBottomY + backgroundHeight * 0.66
            ),
            scale: 0.9
        )

        let hill = SKShapeNode(path: {
            let p = UIBezierPath()
            p.move(to: CGPoint(x: visualWorldLeft, y: backgroundBottomY))
            p.addCurve(
                to: CGPoint(x: visualWorldRight, y: backgroundBottomY),
                controlPoint1: CGPoint(
                    x: visualWorldLeft + visualWorldWidth * 0.28,
                    y: roadTopY + 74
                ),
                controlPoint2: CGPoint(
                    x: visualWorldLeft + visualWorldWidth * 0.66,
                    y: roadTopY + 48
                )
            )
            p.addLine(to: CGPoint(x: visualWorldLeft, y: backgroundBottomY))
            p.close()
            return p.cgPath
        }())
        hill.fillColor = SKColor(red: 0.71, green: 0.84, blue: 0.45, alpha: 1)
        hill.strokeColor = .black
        hill.lineWidth = 3
        hill.zPosition = -1
        backgroundLayer.addChild(hill)
    }

    private func addCloud(at position: CGPoint, scale: CGFloat) {
        let cloud = SKNode()
        cloud.position = position
        cloud.setScale(scale)
        for (x, radius) in [(-28.0, 16.0), (-8.0, 24.0), (18.0, 18.0), (36.0, 12.0)] {
            let puff = SKShapeNode(circleOfRadius: radius)
            puff.fillColor = .white
            puff.strokeColor = .black
            puff.lineWidth = 2
            puff.position = CGPoint(x: x, y: 0)
            cloud.addChild(puff)
        }
        backgroundLayer.addChild(cloud)
    }

    private func setupUI() {
        summonBarPanel = SKShapeNode()
        summonBarPanel.fillColor = .clear
        summonBarPanel.strokeColor = .clear
        summonBarPanel.lineWidth = 0
        summonBarPanel.zPosition = -1
        gameCamera.addChild(summonBarPanel)

        moneyPanel = SKShapeNode(rectOf: CGSize(width: 132, height: 34), cornerRadius: 8)
        moneyPanel.fillColor = SKColor.black.withAlphaComponent(0.82)
        moneyPanel.strokeColor = .black
        moneyPanel.lineWidth = 3
        gameCamera.addChild(moneyPanel)

        moneyLabel = SKLabelNode(fontNamed: "Avenir-Heavy")
        moneyLabel.fontSize = 18
        moneyLabel.fontColor = SKColor(red: 1.0, green: 0.82, blue: 0.16, alpha: 1)
        moneyLabel.horizontalAlignmentMode = .center
        moneyLabel.verticalAlignmentMode = .center
        moneyPanel.addChild(moneyLabel)
        updateMoneyLabel()

        for kind in availablePlayerKinds {
            let button = makeUnitButton(for: kind)
            button.name = "summon_\(kind.displayName)"
            button.zPosition = unitButtonZPosition
            unitButtons[kind] = button
            gameCamera.addChild(button)
        }

        layoutUI()
        setGameplayUIHidden(false)
    }

    private func setGameplayUIHidden(_ hidden: Bool) {
        summonBarPanel?.isHidden = hidden
        moneyPanel?.isHidden = hidden
        moneyLabel?.isHidden = hidden
        for button in unitButtons.values {
            button.isHidden = hidden
        }
    }

    private func makeUnitButton(for kind: UnitKind) -> SKShapeNode {
        let buttonSize = unitButtonSize
        let button = SKShapeNode(path: Self.roundedRectPath(size: buttonSize, cornerRadius: 0))
        button.fillColor = SKColor(red: 1.0, green: 0.98, blue: 0.88, alpha: 0.98)
        button.strokeColor = SKColor.black
        button.lineWidth = 4 * unitButtonScale

        let iconTexture = SKTexture(imageNamed: buttonImageName(for: kind))
        iconTexture.filteringMode = .linear
        let icon = SKSpriteNode(texture: iconTexture)
        icon.name = "unitIcon"
        icon.zPosition = 1
        button.addChild(icon)

        let label = SKLabelNode(fontNamed: "HiraginoSans-W6")
        label.name = "unitNameLabel"
        label.text = kind.displayName
        label.fontSize = 11
        label.fontColor = SKColor.black
        label.verticalAlignmentMode = .center
        label.zPosition = 3
        button.addChild(label)

        let costBadge = SKShapeNode()
        costBadge.name = "unitCostBadge"
        costBadge.fillColor = .clear
        costBadge.strokeColor = .clear
        costBadge.lineWidth = 0
        costBadge.zPosition = 3
        button.addChild(costBadge)

        let costShadowLabel = SKLabelNode(fontNamed: "HiraginoSans-W6")
        costShadowLabel.name = "unitCostShadowLabel"
        costShadowLabel.text = "\(kind.cost)元"
        costShadowLabel.fontSize = 15
        costShadowLabel.fontColor = .black
        costShadowLabel.horizontalAlignmentMode = .right
        costShadowLabel.verticalAlignmentMode = .center
        costShadowLabel.zPosition = 4
        button.addChild(costShadowLabel)

        let costLabel = SKLabelNode(fontNamed: "HiraginoSans-W6")
        costLabel.name = "unitCostLabel"
        costLabel.text = "\(kind.cost)元"
        costLabel.fontSize = 15
        costLabel.fontColor = SKColor(red: 1.0, green: 0.84, blue: 0.05, alpha: 1)
        costLabel.horizontalAlignmentMode = .right
        costLabel.verticalAlignmentMode = .center
        costLabel.zPosition = 5
        button.addChild(costLabel)

        let barWidth = cooldownBarWidth(for: buttonSize)
        let bar = SKShapeNode(
            rectOf: CGSize(width: barWidth, height: 6 * unitButtonScale),
            cornerRadius: 0
        )
        bar.name = "cooldownBar"
        bar.fillColor = SKColor(red: 0.0, green: 0.92, blue: 0.94, alpha: 1)
        bar.strokeColor = .black
        bar.lineWidth = 2 * unitButtonScale
        bar.zPosition = 5
        bar.isHidden = true
        button.addChild(bar)
        cooldownBars[kind] = bar

        updateUnitButtonLayout(button, size: buttonSize)
        return button
    }

    private func buttonImageName(for kind: UnitKind) -> String {
        kind.buttonImageName
    }

    private func cooldownBarWidth(for buttonSize: CGSize) -> CGFloat {
        buttonSize.width * 0.52
    }

    private func layoutUI() {
        let safeWidth = size.width - safeAreaInsets.left - safeAreaInsets.right
        let centerOffsetX = (safeAreaInsets.left - safeAreaInsets.right) / 2
        let barHeight = summonBarHeight
        let fullBarHeight = safeAreaInsets.bottom + barHeight
        summonBarPanel?.path = Self.roundedRectPath(
            size: CGSize(width: size.width + 4, height: fullBarHeight),
            cornerRadius: 0
        )
        summonBarPanel?.position = CGPoint(
            x: 0,
            y: -size.height / 2 + fullBarHeight / 2
        )

        moneyPanel?.position = CGPoint(
            x: size.width / 2 - safeAreaInsets.right - 76,
            y: size.height / 2 - safeAreaInsets.top - 30
        )
        moneyLabel?.position = .zero

        let buttonSize = unitButtonSize
        let buttonWidth = buttonSize.width
        let maxSpacing = availablePlayerKinds.count > 1
            ? (safeWidth - buttonWidth) / CGFloat(availablePlayerKinds.count - 1)
            : 0
        let spacing = min(
            buttonWidth + 10 * unitButtonScale,
            max(buttonWidth + 4 * unitButtonScale, maxSpacing)
        )
        let startX = -spacing * CGFloat(availablePlayerKinds.count - 1) / 2
        for (index, kind) in availablePlayerKinds.enumerated() {
            if let button = unitButtons[kind] {
                updateUnitButtonLayout(button, size: buttonSize)
            }
            unitButtons[kind]?.position = CGPoint(
                x: centerOffsetX + startX + spacing * CGFloat(index),
                y: -size.height / 2
                    + buttonBottomPadding
                    + buttonSize.height / 2
            )
        }
        restartTitle?.position = .zero
        if gameOverImage != nil {
            restartLabel?.position = restartLabelPosition()
            gameOverImage?.size = gameOverImageSize()
        } else {
            restartTitle?.position = CGPoint(x: 0, y: 60)
            restartLabel?.position = restartLabelPosition()
        }
    }

    private func updateUnitButtonLayout(_ button: SKShapeNode, size buttonSize: CGSize) {
        button.path = Self.roundedRectPath(size: buttonSize, cornerRadius: 0)

        if let icon = button.childNode(withName: "unitIcon") as? SKSpriteNode {
            let sourceSize = icon.texture?.size() ?? CGSize(width: 1, height: 1)
            let maxSize = CGSize(
                width: buttonSize.width - 16 * unitButtonScale,
                height: buttonSize.height - 18 * unitButtonScale
            )
            let scale = min(maxSize.width / max(sourceSize.width, 1),
                            maxSize.height / max(sourceSize.height, 1))
            icon.size = CGSize(width: sourceSize.width * scale, height: sourceSize.height * scale)
            icon.position = CGPoint(x: 0, y: 0)
        }

        if let label = button.childNode(withName: "unitNameLabel") as? SKLabelNode {
            label.fontSize = min(11 * unitButtonScale, buttonSize.height * 0.19)
            label.position = CGPoint(x: 0, y: buttonSize.height / 2 - 9 * unitButtonScale)
        }

        let badgeWidth = buttonSize.width * 0.62
        let badgeHeight = 18 * unitButtonScale
        let badgePosition = CGPoint(
            x: buttonSize.width / 2 - badgeWidth / 2 + 3 * unitButtonScale + 10,
            y: -buttonSize.height / 2 + badgeHeight / 2 - 3 * unitButtonScale - 5
        )
        if let costBadge = button.childNode(withName: "unitCostBadge") as? SKShapeNode {
            costBadge.path = Self.roundedRectPath(
                size: CGSize(width: badgeWidth, height: badgeHeight),
                cornerRadius: 0
            )
            costBadge.position = badgePosition
        }

        let costFontSize = min(15 * unitButtonScale, badgeHeight * 0.82)
        let costTextPosition = CGPoint(
            x: badgePosition.x + badgeWidth / 2 - 3 * unitButtonScale,
            y: badgePosition.y
        )
        if let costLabel = button.childNode(withName: "unitCostLabel") as? SKLabelNode {
            costLabel.fontSize = costFontSize
            costLabel.position = costTextPosition
        }

        if let costShadowLabel = button.childNode(withName: "unitCostShadowLabel") as? SKLabelNode {
            costShadowLabel.fontSize = costFontSize
            costShadowLabel.position = CGPoint(
                x: costTextPosition.x + unitButtonScale,
                y: costTextPosition.y - unitButtonScale
            )
        }

        if let bar = button.childNode(withName: "cooldownBar") as? SKShapeNode {
            let barWidth = cooldownBarWidth(for: buttonSize)
            bar.path = Self.roundedRectPath(
                size: CGSize(width: barWidth, height: 6 * unitButtonScale),
                cornerRadius: 0
            )
            bar.position = CGPoint(
                x: -buttonSize.width / 2 + 4 * unitButtonScale + barWidth / 2,
                y: -buttonSize.height / 2 + 6 * unitButtonScale
            )
        }
    }

    private func updateMoneyLabel() {
        moneyLabel.text = "\(money)/\(moneyMax)"
    }

    // MARK: - Touches
    #if os(iOS) || os(tvOS)
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        lastTouchX = touch.location(in: view).x
        didPan = false
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard gameState == .playing, let touch = touches.first, let lastTouchX else { return }
        let currentX = touch.location(in: view).x
        let deltaX = currentX - lastTouchX
        if abs(deltaX) > 1 {
            didPan = true
            gameCamera.position.x -= deltaX
            clampCameraToWorld()
        }
        self.lastTouchX = currentX
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        defer {
            lastTouchX = nil
            didPan = false
        }

        guard let touch = touches.first else { return }
        guard !didPan else { return }

        let location = touch.location(in: gameCamera)
        if gameState == .gameOver {
            returnToLevelSelectScene()
            return
        }

        if let kind = availablePlayerKinds.first(where: { unitButtons[$0]?.contains(location) == true }) {
            spawnPlayer(kind: kind)
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        lastTouchX = nil
        didPan = false
    }
    #endif

    private func clampCameraToWorld() {
        let minX = leftCameraLimit()
        let maxX = max(minX, rightCameraLimit())
        gameCamera.position.x = min(max(gameCamera.position.x, minX), maxX)
        gameCamera.position.y = size.height / 2
    }

    private func leftCameraLimit() -> CGFloat {
        return size.width / 2 - safeAreaInsets.left - safeWorldMargin
    }

    private func rightCameraLimit() -> CGFloat {
        return worldWidth - size.width / 2 + safeAreaInsets.right + safeWorldMargin
    }

    // MARK: - Spawning
    private func spawnPlayer(kind: UnitKind) {
        guard gameState == .playing else { return }
        guard kind.isPlayerSummon else { return }
        let cost = kind.cost
        if unitCooldowns[kind, default: 0] > 0 { return }
        guard money >= cost else { return }
        money -= cost
        updateMoneyLabel()

        unitCooldowns[kind] = kind.cooldown

        let u = Unit(team: Team.player, kind: kind)
        placeUnit(
            u,
            x: playerBase.position.x - 20,
            laneIndex: Int.random(in: 0..<laneOffsets.count)
        )
        addChild(u)
        u.playWalk(direction: -1)
    }

    private func spawnEnemy(
        kind: UnitKind,
        laneIndex: Int,
        configuration: EnemyUnitConfiguration
    ) {
        let u = Unit(
            team: Team.enemy,
            kind: kind,
            enemyConfiguration: configuration
        )
        let spawnOffset: CGFloat = kind.visualPreset == .enemyBrute
            ? 82 * u.placementScaleMultiplier
            : 20
        let batchSpawnJitterX: CGFloat = configuration.unitsPerSpawn > 1
            ? CGFloat.random(in: -10...10)
            : 0
        let batchSpawnJitterY: CGFloat = configuration.unitsPerSpawn > 1
            ? CGFloat.random(in: -5...5)
            : 0
        placeUnit(
            u,
            x: enemyBase.position.x + spawnOffset + batchSpawnJitterX,
            laneIndex: laneIndex,
            yOffset: batchSpawnJitterY
        )
        addChild(u)
        u.playWalk(direction: 1)
    }

    private func placeUnit(
        _ unit: Unit,
        x: CGFloat,
        laneIndex: Int,
        yOffset: CGFloat = 0
    ) {
        let lanePositionY = laneY + laneOffsets[laneIndex] + yOffset
        unit.position = CGPoint(x: x, y: lanePositionY)
        unit.zPosition = unitBaseZPosition - lanePositionY
    }

    // MARK: - Update Loop
    override func update(_ currentTime: TimeInterval) {
        if lastUpdateTime == 0 { lastUpdateTime = currentTime }
        let dt = currentTime - lastUpdateTime
        lastUpdateTime = currentTime
        guard gameState == .playing else { return }

        // income per second
        incomeTimer += dt
        while incomeTimer >= incomeInterval {
            incomeTimer -= incomeInterval
            money = min(moneyMax, money + incomePerTick)
            updateMoneyLabel()
        }

        // cooldowns
        for kind in availablePlayerKinds {
            if unitCooldowns[kind, default: 0] > 0 {
                unitCooldowns[kind] = max(0, unitCooldowns[kind, default: 0] - dt)
            }
        }
        updateButtonsAppearance()

        spawnConfiguredEnemies(dt: dt)

        // units behavior
        tickUnits(dt: dt, currentTime: currentTime)

        // victory / defeat
        checkGameOver()
    }

    private func updateButtonsAppearance() {
        func set(_ button: SKShapeNode, enabled: Bool, isLoading: Bool) {
            button.alpha = enabled ? 1.0 : 0.45
            button.fillColor = enabled
                ? SKColor(red: 1.0, green: 0.98, blue: 0.88, alpha: 0.98)
                : SKColor(white: 0.72, alpha: 0.92)
            button.strokeColor = isLoading
                ? SKColor(red: 1.0, green: 0.08, blue: 0.72, alpha: 1)
                : .black
            button.lineWidth = (isLoading ? 4 : 3) * unitButtonScale
        }
        for kind in availablePlayerKinds {
            if let button = unitButtons[kind] {
                let remainingCooldown = unitCooldowns[kind, default: 0]
                let isLoading = remainingCooldown > 0
                set(button, enabled: money >= kind.cost && !isLoading, isLoading: isLoading)
                updateCooldownBar(for: kind, remainingCooldown: remainingCooldown)
            }
        }
    }

    private func updateCooldownBar(for kind: UnitKind, remainingCooldown: TimeInterval) {
        guard let bar = cooldownBars[kind] else { return }
        let isLoading = remainingCooldown > 0
        bar.isHidden = !isLoading
        guard isLoading, kind.cooldown > 0 else {
            bar.xScale = 1
            let fullWidth = cooldownBarWidth(for: unitButtonSize)
            bar.position.x = -unitButtonSize.width / 2
                + 4 * unitButtonScale
                + fullWidth / 2
            return
        }

        let progress = CGFloat(remainingCooldown / kind.cooldown)
        let clamped = max(0, min(1, progress))
        let fullWidth = cooldownBarWidth(for: unitButtonSize)
        bar.xScale = clamped
        bar.position.x = -unitButtonSize.width / 2
            + 4 * unitButtonScale
            + fullWidth * clamped / 2
    }

    private func prepareEnemySpawnSchedule() {
        var schedule: [(
            time: TimeInterval,
            kind: UnitKind,
            laneIndex: Int,
            configuration: EnemyUnitConfiguration
        )] = []
        let delayBetweenUnits: TimeInterval = 0

        for configuration in levelConfiguration.enemyUnits {
            guard let kind = configuration.unitKind,
                  !kind.isPlayerSummon,
                  configuration.count > 0 else { continue }

            let unitsPerSpawn = max(1, configuration.unitsPerSpawn)
            let batchCount = Int(ceil(Double(configuration.count) / Double(unitsPerSpawn)))

            for batchIndex in 0..<batchCount {
                let firstUnitIndex = batchIndex * unitsPerSpawn
                let unitsInBatch = min(unitsPerSpawn, configuration.count - firstUnitIndex)
                let batchStartTime = max(0, configuration.initialDelay)
                    + Double(batchIndex) * max(0, configuration.spawnInterval)

                for memberIndex in 0..<unitsInBatch {
                    schedule.append((
                        time: batchStartTime + Double(memberIndex + 1) * delayBetweenUnits,
                        kind: kind,
                        laneIndex: Int.random(in: 0..<laneOffsets.count),
                        configuration: configuration
                    ))
                }
            }
        }

        enemySpawnSchedule = schedule.sorted { $0.time < $1.time }
        battleElapsedTime = 0
    }

    private func spawnConfiguredEnemies(dt: TimeInterval) {
        battleElapsedTime += dt
        while let next = enemySpawnSchedule.first, next.time <= battleElapsedTime {
            enemySpawnSchedule.removeFirst()
            spawnEnemy(
                kind: next.kind,
                laneIndex: next.laneIndex,
                configuration: next.configuration
            )
        }
    }

    private func tickUnits(dt: TimeInterval, currentTime: TimeInterval) {
        let units = children.compactMap { $0 as? Unit }
        for u in units where !u.isDead {
            let direction: CGFloat = (u.team == Team.player) ? -1 : 1
            let base = (u.team == Team.player) ? enemyBase! : playerBase!

            let targetInRange = units
                .filter { other in
                    canAttackUnit(
                        attacker: u,
                        target: other,
                        direction: direction
                    )
                }
                .min { lhs, rhs in
                    prefersTarget(
                        lhs,
                        over: rhs,
                        for: u,
                        direction: direction
                    )
                }

            if let target = targetInRange {
                let targetDirection: CGFloat = target.position.x < u.position.x ? -1 : 1
                u.playAttackStance(direction: targetDirection)
                if u.canAttack(at: currentTime) {
                    let hitPoint = target.receivingAttackPoint(from: u.position)
                    u.didAttack(at: currentTime, targetPosition: hitPoint)
                    if u.kind.isAreaAttacker {
                        performAreaAttack(from: u, direction: targetDirection, among: units)
                    } else {
                        target.takeDamage(u.attack)
                        showFloatingDamage(amount: u.attack, at: hitPoint)
                        triggerEnemyBruteBurstsIfNeeded(for: target)
                    }
                }
                continue
            }

            if canAttackBase(attacker: u, base: base, direction: direction) {
                u.playAttackStance(direction: direction)
                if u.canAttack(at: currentTime) {
                    u.didAttack(at: currentTime, targetPosition: base.position)
                    base.takeDamage(u.attack)
                    showFloatingDamage(amount: u.attack, at: CGPoint(x: base.position.x, y: base.position.y + 60))
                }
                continue
            }

            let closestOpponentAhead = units
                .filter { other in
                    guard other.team != u.team, !other.isDead else { return false }
                    let dx = (other.position.x - u.position.x) * direction
                    return dx > 0
                }
                .min { lhs, rhs in
                    u.attackDistance(to: lhs, facing: direction)
                        < u.attackDistance(to: rhs, facing: direction)
                }

            u.playWalk(direction: direction)
            var nextX = u.position.x + direction * u.moveSpeed * CGFloat(dt)

            if let target = closestOpponentAhead {
                let stopX = stoppingXBeforeUnit(
                    attacker: u,
                    target: target,
                    direction: direction
                )
                nextX = direction < 0 ? max(nextX, stopX) : min(nextX, stopX)
            }

            let baseStopX = stoppingXBeforeBase(
                attacker: u,
                base: base,
                direction: direction
            )
            nextX = direction < 0 ? max(nextX, baseStopX) : min(nextX, baseStopX)
            u.position.x = nextX
        }
    }

    private func canAttackUnit(
        attacker: Unit,
        target: Unit,
        direction: CGFloat
    ) -> Bool {
        guard target.team != attacker.team, !target.isDead else { return false }
        let centerDistance = (target.position.x - attacker.position.x) * direction
        guard centerDistance > 0 else { return false }
        return attacker.attackDistance(to: target, facing: direction)
            <= attacker.range + attackDistanceTolerance
    }

    private func prefersTarget(
        _ lhs: Unit,
        over rhs: Unit,
        for attacker: Unit,
        direction: CGFloat
    ) -> Bool {
        if attacker.team == .enemy {
            let lhsIsTank = lhs.kind == .tank
            let rhsIsTank = rhs.kind == .tank
            if lhsIsTank != rhsIsTank {
                return lhsIsTank
            }
        }

        return attacker.attackDistance(to: lhs, facing: direction)
            < attacker.attackDistance(to: rhs, facing: direction)
    }

    private func canAttackBase(
        attacker: Unit,
        base: BaseNode,
        direction: CGFloat
    ) -> Bool {
        let centerDistance = (base.position.x - attacker.position.x) * direction
        guard centerDistance > 0 else { return false }
        let edgeDistance = max(
            0,
            centerDistance - attacker.imageHalfWidth - base.combatHalfWidth
        )
        return edgeDistance <= attacker.range + attackDistanceTolerance
    }

    private func stoppingXBeforeUnit(
        attacker: Unit,
        target: Unit,
        direction: CGFloat
    ) -> CGFloat {
        target.position.x
            - direction * (attacker.range + attacker.imageHalfWidth + target.imageHalfWidth)
    }

    private func stoppingXBeforeBase(
        attacker: Unit,
        base: BaseNode,
        direction: CGFloat
    ) -> CGFloat {
        base.position.x
            - direction * (attacker.range + attacker.imageHalfWidth + base.combatHalfWidth)
    }

    private func performAreaAttack(from attacker: Unit, direction: CGFloat, among units: [Unit]) {
        let impactPoint = CGPoint(
            x: attacker.position.x + direction * attacker.kind.attackEffectOffsetX,
            y: attacker.position.y
        )
        let radius = attacker.kind.attackAreaRadius
        let targets = units.filter { other in
            other.team != attacker.team
                && !other.isDead
                && hypot(other.position.x - impactPoint.x, other.position.y - impactPoint.y) <= radius
        }
        for target in targets {
            let hitPoint = target.receivingAttackPoint(from: attacker.position)
            target.takeDamage(attacker.attack)
            showFloatingDamage(amount: attacker.attack, at: hitPoint)
            triggerEnemyBruteBurstsIfNeeded(for: target)
        }
    }

    private func triggerEnemyBruteBurstsIfNeeded(for brute: Unit) {
        guard levelConfiguration.id == 5,
              brute.kind == .enemyBrute else { return }

        let healthRatio = CGFloat(brute.hp) / CGFloat(max(brute.maxHP, 1))
        let crossedThresholds = pendingEnemyBruteBurstThresholds.filter {
            healthRatio <= $0
        }
        guard !crossedThresholds.isEmpty else { return }

        pendingEnemyBruteBurstThresholds.removeAll { healthRatio <= $0 }
        for _ in crossedThresholds {
            performEnemyBruteFullFieldAttack(from: brute)
        }
    }

    private func performEnemyBruteFullFieldAttack(from brute: Unit) {
        run(SKAction.playSoundFileNamed("MEOWSOUND.m4a", waitForCompletion: false))
        playEnemyBruteFullFieldAttackEffect(at: brute.position)

        let targets = children.compactMap { $0 as? Unit }.filter {
            $0.team != brute.team && !$0.isDead
        }
        for target in targets {
            let hitPoint = target.receivingAttackPoint(from: brute.position)
            target.takeDamage(enemyBruteBurstDamage)
            showFloatingDamage(amount: enemyBruteBurstDamage, at: hitPoint)
        }
    }

    private func playEnemyBruteFullFieldAttackEffect(at worldPosition: CGPoint) {
        let shockwave = SKShapeNode(circleOfRadius: 26)
        shockwave.position = worldPosition
        shockwave.fillColor = SKColor(red: 1.0, green: 0.15, blue: 0.03, alpha: 0.20)
        shockwave.strokeColor = SKColor(red: 1.0, green: 0.70, blue: 0.05, alpha: 1)
        shockwave.lineWidth = 8
        shockwave.zPosition = 19_000
        addChild(shockwave)
        shockwave.run(SKAction.sequence([
            SKAction.group([
                SKAction.scale(to: 12, duration: 0.45),
                SKAction.fadeOut(withDuration: 0.45)
            ]),
            SKAction.removeFromParent()
        ]))

        let flash = SKShapeNode(rectOf: size)
        flash.fillColor = SKColor(red: 1.0, green: 0.08, blue: 0.02, alpha: 1)
        flash.strokeColor = .clear
        flash.alpha = 0
        flash.zPosition = 50_000
        gameCamera.addChild(flash)
        flash.run(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.34, duration: 0.06),
            SKAction.fadeOut(withDuration: 0.30),
            SKAction.removeFromParent()
        ]))

        let warning = SKLabelNode(fontNamed: "HiraginoSans-W6")
        warning.text = "全体攻撃！"
        warning.fontSize = min(max(size.height * 0.09, 32), 54)
        warning.fontColor = .white
        warning.position = CGPoint(x: 0, y: size.height * 0.16)
        warning.zPosition = 50_001
        warning.alpha = 0
        warning.setScale(0.72)
        gameCamera.addChild(warning)
        warning.run(SKAction.sequence([
            SKAction.group([
                SKAction.scale(to: 1.08, duration: 0.12),
                SKAction.fadeIn(withDuration: 0.08)
            ]),
            SKAction.wait(forDuration: 0.22),
            SKAction.group([
                SKAction.scale(to: 1.22, duration: 0.18),
                SKAction.fadeOut(withDuration: 0.18)
            ]),
            SKAction.removeFromParent()
        ]))
    }

    private func showFloatingDamage(amount: Int, at position: CGPoint) {
        let label = SKLabelNode(fontNamed: "Avenir-Heavy")
        label.text = "-\(amount)"
        label.fontSize = 16
        label.fontColor = SKColor.red
        label.position = position
        label.zPosition = 999
        addChild(label)
        let action = SKAction.sequence([
            SKAction.group([
                SKAction.moveBy(x: 0, y: 24, duration: 0.6),
                SKAction.fadeOut(withDuration: 0.6)
            ]),
            SKAction.removeFromParent()
        ])
        label.run(action)
    }

    private func checkGameOver() {
        if enemyBase.hp == 0 { endGame(victory: true) }
        if playerBase.hp == 0 { endGame(victory: false) }
    }

    private func endGame(victory: Bool) {
        guard !isGameOver else { return }
        isGameOver = true
        gameState = .gameOver
        gameOverVictory = victory
        BackgroundMusicPlayer.shared.stop(deactivateAudioSession: false)
        if victory {
            newlyUnlockedLevelID = LevelProgressStore.shared.complete(levelID: levelConfiguration.id)
        } else {
            GameOverSoundPlayer.shared.play()
        }
        setGameplayUIHidden(true)

        let endingAsset = victory ? ArtAssets.playerVictory : ArtAssets.enemyVictory
        if let image = UIImage(named: endingAsset) {
            let overlay = SKSpriteNode(texture: SKTexture(image: image))
            overlay.size = gameOverImageSize(for: image.size)
            overlay.position = .zero
            overlay.zPosition = 10_000
            overlay.alpha = 0
            gameCamera.addChild(overlay)
            overlay.run(SKAction.fadeIn(withDuration: 0.45))
            gameOverImage = overlay

            let restart = SKLabelNode(fontNamed: "Avenir-Heavy")
            restart.text = "タップしてステージ選択へ"
            restart.fontSize = 28
            restart.fontColor = SKColor.white.withAlphaComponent(0.96)
            restart.position = restartLabelPosition()
            restart.zPosition = 10_001
            gameCamera.addChild(restart)
            runRestartBlink(on: restart)
            restartLabel = restart
            return
        }

        let title = SKLabelNode(fontNamed: "Avenir-Heavy")
        title.text = victory ? "You Win!" : "You Lose"
        title.fontSize = 48
        title.fontColor = SKColor.black
        title.position = CGPoint(x: 0, y: 60)
        gameCamera.addChild(title)

        let sub = SKLabelNode(fontNamed: "Avenir-Heavy")
        sub.text = "タップしてステージ選択へ"
        sub.fontSize = 28
        sub.fontColor = SKColor.black.withAlphaComponent(0.92)
        sub.position = restartLabelPosition()
        gameCamera.addChild(sub)
        runRestartBlink(on: sub)

        restartTitle = title
        restartLabel = sub
    }

    private func restartLabelPosition() -> CGPoint {
        CGPoint(x: 0, y: -size.height / 2 + safeAreaInsets.bottom + 42)
    }

    private static func roundedRectPath(size: CGSize, cornerRadius: CGFloat) -> CGPath {
        let rect = CGRect(
            x: -size.width / 2,
            y: -size.height / 2,
            width: size.width,
            height: size.height
        )
        return UIBezierPath(roundedRect: rect, cornerRadius: cornerRadius).cgPath
    }

    private func runRestartBlink(on label: SKLabelNode) {
        label.removeAction(forKey: "restartBlink")
        label.alpha = 1
        let blink = SKAction.sequence([
            SKAction.fadeAlpha(to: 0.42, duration: 0.55),
            SKAction.fadeAlpha(to: 1.0, duration: 0.55)
        ])
        label.run(SKAction.repeatForever(blink), withKey: "restartBlink")
    }

    private func gameOverImageSize(for imageSize: CGSize? = nil) -> CGSize {
        let sourceSize = imageSize ?? gameOverImage?.texture?.size() ?? size
        guard sourceSize.width > 0, sourceSize.height > 0 else { return size }
        let scale = min(size.width / sourceSize.width, size.height / sourceSize.height)
        return CGSize(width: sourceSize.width * scale, height: sourceSize.height * scale)
    }

    private func returnToLevelSelectScene() {
        guard isGameOver else { return }
        isGameOver = false
        let completedLevelID = newlyUnlockedLevelID == nil ? nil : levelConfiguration.id
        let levelSelect = LevelSelectScene(size: size, unlockedFromLevelID: completedLevelID)
        levelSelect.scaleMode = scaleMode
        view?.presentScene(levelSelect, transition: SKTransition.crossFade(withDuration: 0.45))
    }

    // MARK: - Contacts
    func didBegin(_ contact: SKPhysicsContact) {
        // Damage and interactions are handled in the update loop
    }
}
