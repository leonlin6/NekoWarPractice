import Foundation

struct EnemyUnitConfiguration: Codable {
    let unit: String
    let count: Int
    let unitsPerSpawn: Int
    let initialDelay: TimeInterval
    let spawnInterval: TimeInterval
    let maxHP: Int?
    let attack: Int?
    let attackInterval: TimeInterval?
    let moveSpeed: Double?
    let range: Double?

    @MainActor var unitKind: UnitKind? {
        UnitKind(configurationName: unit)
    }

    init(
        unit: String,
        count: Int,
        unitsPerSpawn: Int = 1,
        initialDelay: TimeInterval,
        spawnInterval: TimeInterval,
        maxHP: Int? = nil,
        attack: Int? = nil,
        attackInterval: TimeInterval? = nil,
        moveSpeed: Double? = nil,
        range: Double? = nil
    ) {
        self.unit = unit
        self.count = count
        self.unitsPerSpawn = unitsPerSpawn
        self.initialDelay = initialDelay
        self.spawnInterval = spawnInterval
        self.maxHP = maxHP
        self.attack = attack
        self.attackInterval = attackInterval
        self.moveSpeed = moveSpeed
        self.range = range
    }

    private enum CodingKeys: String, CodingKey {
        case unit, count, unitsPerSpawn, initialDelay, spawnInterval
        case maxHP, attack, attackInterval, moveSpeed, range
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        unit = try container.decode(String.self, forKey: .unit)
        count = try container.decode(Int.self, forKey: .count)
        unitsPerSpawn = try container.decodeIfPresent(Int.self, forKey: .unitsPerSpawn) ?? 1
        initialDelay = try container.decode(TimeInterval.self, forKey: .initialDelay)
        spawnInterval = try container.decode(TimeInterval.self, forKey: .spawnInterval)
        maxHP = try container.decodeIfPresent(Int.self, forKey: .maxHP)
        attack = try container.decodeIfPresent(Int.self, forKey: .attack)
        attackInterval = try container.decodeIfPresent(TimeInterval.self, forKey: .attackInterval)
        moveSpeed = try container.decodeIfPresent(Double.self, forKey: .moveSpeed)
        range = try container.decodeIfPresent(Double.self, forKey: .range)
    }
}

struct LevelConfiguration: Codable, Identifiable {
    let id: Int
    let title: String
    let subtitle: String
    let iconName: String
    let mapBackgroundImageName: String
    let battleBackgroundImageName: String
    let playerUnits: [String]
    let enemyUnits: [EnemyUnitConfiguration]

    @MainActor var playableUnits: [UnitKind] {
        playerUnits.compactMap(UnitKind.init(configurationName:))
    }

    init(
        id: Int,
        title: String,
        subtitle: String,
        iconName: String,
        mapBackgroundImageName: String,
        battleBackgroundImageName: String,
        playerUnits: [String],
        enemyUnits: [EnemyUnitConfiguration]
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.iconName = iconName
        self.mapBackgroundImageName = mapBackgroundImageName
        self.battleBackgroundImageName = battleBackgroundImageName
        self.playerUnits = playerUnits
        self.enemyUnits = enemyUnits
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, subtitle, iconName, mapBackgroundImageName, battleBackgroundImageName
        case playerUnits
        case allowedUnits
        case enemyUnits
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        subtitle = try container.decode(String.self, forKey: .subtitle)
        iconName = try container.decode(String.self, forKey: .iconName)
        mapBackgroundImageName = try container.decode(String.self, forKey: .mapBackgroundImageName)
        battleBackgroundImageName = try container.decode(String.self, forKey: .battleBackgroundImageName)
        playerUnits = try container.decodeIfPresent([String].self, forKey: .playerUnits)
            ?? container.decode([String].self, forKey: .allowedUnits)
        enemyUnits = try container.decodeIfPresent([EnemyUnitConfiguration].self, forKey: .enemyUnits)
            ?? [EnemyUnitConfiguration(unit: "enemyBrute", count: 1, initialDelay: 0, spawnInterval: 0)]
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(title, forKey: .title)
        try container.encode(subtitle, forKey: .subtitle)
        try container.encode(iconName, forKey: .iconName)
        try container.encode(mapBackgroundImageName, forKey: .mapBackgroundImageName)
        try container.encode(battleBackgroundImageName, forKey: .battleBackgroundImageName)
        try container.encode(playerUnits, forKey: .playerUnits)
        try container.encode(enemyUnits, forKey: .enemyUnits)
    }
}

extension UnitKind {
    init?(configurationName: String) {
        self.init(definitionID: configurationName)
    }
}

enum LevelCatalog {
    static let levels: [LevelConfiguration] = loadLevels()

    static func level(id: Int) -> LevelConfiguration? {
        levels.first { $0.id == id }
    }

    static func nextLevel(after id: Int) -> LevelConfiguration? {
        guard let index = levels.firstIndex(where: { $0.id == id }),
              levels.indices.contains(index + 1) else { return nil }
        return levels[index + 1]
    }

    private static func loadLevels() -> [LevelConfiguration] {
        let fileNames = (1...5).map { "level_\($0)" }
        let decoded = fileNames.compactMap { fileName -> LevelConfiguration? in
            guard let url = Bundle.main.url(forResource: fileName, withExtension: "json"),
                  let data = try? Data(contentsOf: url) else { return nil }
            return try? JSONDecoder().decode(LevelConfiguration.self, from: data)
        }

        guard decoded.count == fileNames.count else {
            assertionFailure("One or more level_1.json...level_5.json files are missing or invalid. Using built-in level settings.")
            return fallbackLevels
        }
        return decoded.sorted { $0.id < $1.id }
    }

    private static let fallbackLevels: [LevelConfiguration] = [
        LevelConfiguration(id: 1, title: "草原入口", subtitle: "最初の戦い", iconName: "level_icon_1", mapBackgroundImageName: "level_select_background", battleBackgroundImageName: "battle_background_starry", playerUnits: ["cat"], enemyUnits: [.init(unit: "enemyGrunt", count: 1, initialDelay: 0, spawnInterval: 0)]),
        LevelConfiguration(id: 2, title: "丘の道", subtitle: "盾役を使おう", iconName: "level_icon_2", mapBackgroundImageName: "level_select_background", battleBackgroundImageName: "battle_background_starry", playerUnits: ["cat", "tank"], enemyUnits: [.init(unit: "enemyGrunt", count: 2, initialDelay: 0, spawnInterval: 6)]),
        LevelConfiguration(id: 3, title: "忍びの森", subtitle: "素早く攻めよう", iconName: "level_icon_3", mapBackgroundImageName: "level_select_background", battleBackgroundImageName: "battle_background_starry", playerUnits: ["cat", "tank", "ninja"], enemyUnits: [.init(unit: "enemyGrunt", count: 2, initialDelay: 0, spawnInterval: 6), .init(unit: "enemyBrute", count: 1, initialDelay: 8, spawnInterval: 0)]),
        LevelConfiguration(id: 4, title: "魔法の谷", subtitle: "遠距離から援護", iconName: "level_icon_4", mapBackgroundImageName: "level_select_background", battleBackgroundImageName: "battle_background_starry", playerUnits: ["cat", "tank", "ninja", "wizard"], enemyUnits: [.init(unit: "enemyGrunt", count: 3, initialDelay: 0, spawnInterval: 5), .init(unit: "enemyBrute", count: 1, initialDelay: 10, spawnInterval: 0)]),
        LevelConfiguration(id: 5, title: "王者の城", subtitle: "最後の決戦", iconName: "level_icon_5", mapBackgroundImageName: "level_select_background", battleBackgroundImageName: "battle_background_starry", playerUnits: ["cat", "tank", "ninja", "wizard", "giant"], enemyUnits: [.init(unit: "enemyGrunt", count: 4, initialDelay: 0, spawnInterval: 4), .init(unit: "enemyBrute", count: 2, initialDelay: 8, spawnInterval: 12)])
    ]
}

final class LevelProgressStore {
    static let shared = LevelProgressStore()

    private let defaults: UserDefaults
    private let highestUnlockedKey = "nekowar.highestUnlockedLevel"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var highestUnlockedLevel: Int {
        max(LevelCatalog.levels.first?.id ?? 1, defaults.integer(forKey: highestUnlockedKey))
    }

    func isUnlocked(_ levelID: Int) -> Bool {
        levelID <= highestUnlockedLevel
    }

    @discardableResult
    func complete(levelID: Int) -> Int? {
        guard let nextLevel = LevelCatalog.nextLevel(after: levelID) else { return nil }
        guard nextLevel.id > highestUnlockedLevel else { return nil }
        defaults.set(nextLevel.id, forKey: highestUnlockedKey)
        return nextLevel.id
    }
}
