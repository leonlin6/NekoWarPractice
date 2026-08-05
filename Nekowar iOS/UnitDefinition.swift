import Foundation

enum UnitVisualPreset: String, Codable {
    case cat
    case tank
    case ninja
    case wizard
    case giant
    case enemyGrunt
    case enemyBrute
}

struct UnitDefinition: Codable {
    let id: String
    let displayName: String
    let introduction: String?
    let team: String
    let visualPreset: UnitVisualPreset
    let buttonImageName: String
    let maxHP: Int
    let attack: Int
    let attackInterval: TimeInterval
    let moveSpeed: Double
    let range: Double
    let cost: Int
    let cooldown: TimeInterval
    let attackEffectFrameCount: Int
    let attackEffectFrameDuration: TimeInterval

    var isPlayer: Bool { team.lowercased() == "player" }
    var introductionText: String {
        introduction ?? "よろしく！一緒に戦おう！"
    }
}

enum UnitDefinitionCatalog {
    static let definitions: [UnitDefinition] = loadDefinitions()

    private static let definitionsByNormalizedID: [String: UnitDefinition] = {
        Dictionary(uniqueKeysWithValues: definitions.map { (normalize($0.id), $0) })
    }()

    static var playerDefinitions: [UnitDefinition] {
        definitions.filter(\.isPlayer)
    }

    static func definition(id: String) -> UnitDefinition? {
        definitionsByNormalizedID[normalize(id)]
    }

    private static func normalize(_ id: String) -> String {
        id.lowercased().replacingOccurrences(of: "_", with: "")
    }

    private static func loadDefinitions() -> [UnitDefinition] {
        guard let url = Bundle.main.url(forResource: "units", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([UnitDefinition].self, from: data),
              !decoded.isEmpty else {
            assertionFailure("units.json is missing or invalid. Using built-in unit definitions.")
            return fallbackDefinitions
        }
        return decoded
    }

    private static let fallbackDefinitions: [UnitDefinition] = [
        .init(id: "cat", displayName: "ねこ", introduction: nil, team: "player", visualPreset: .cat, buttonImageName: "cat_walk_1", maxHP: 60, attack: 18, attackInterval: 1.0, moveSpeed: 40, range: 24, cost: 50, cooldown: 2.0, attackEffectFrameCount: 4, attackEffectFrameDuration: 0.045),
        .init(id: "tank", displayName: "こよみ", introduction: nil, team: "player", visualPreset: .tank, buttonImageName: "tank_wait_1", maxHP: 200, attack: 12, attackInterval: 1.2, moveSpeed: 22, range: 40, cost: 120, cooldown: 5.0, attackEffectFrameCount: 5, attackEffectFrameDuration: 0.045),
        .init(id: "ninja", displayName: "うなぎ猫", introduction: nil, team: "player", visualPreset: .ninja, buttonImageName: "ninja_walk_1", maxHP: 45, attack: 28, attackInterval: 0.8, moveSpeed: 58, range: 30, cost: 90, cooldown: 3.0, attackEffectFrameCount: 5, attackEffectFrameDuration: 0.035),
        .init(id: "wizard", displayName: "リズ", introduction: nil, team: "player", visualPreset: .wizard, buttonImageName: "wizard_idle_1", maxHP: 80, attack: 24, attackInterval: 1.6, moveSpeed: 30, range: 150, cost: 160, cooldown: 6.0, attackEffectFrameCount: 6, attackEffectFrameDuration: 0.055),
        .init(id: "giant", displayName: "クッパ", introduction: nil, team: "player", visualPreset: .giant, buttonImageName: "giant_wait_1", maxHP: 320, attack: 36, attackInterval: 1.8, moveSpeed: 16, range: 100, cost: 220, cooldown: 2.0, attackEffectFrameCount: 3, attackEffectFrameDuration: 0.055),
        .init(id: "enemyGrunt", displayName: "Grunt", introduction: nil, team: "enemy", visualPreset: .enemyGrunt, buttonImageName: "enemy_brute_wait_1", maxHP: 1000, attack: 100, attackInterval: 1.1, moveSpeed: 100, range: 100, cost: 0, cooldown: 0, attackEffectFrameCount: 4, attackEffectFrameDuration: 0.045),
        .init(id: "enemyBrute", displayName: "Brute", introduction: nil, team: "enemy", visualPreset: .enemyBrute, buttonImageName: "enemy_brute_wait_1", maxHP: 1000, attack: 100, attackInterval: 1.7, moveSpeed: 120, range: 100, cost: 0, cooldown: 0, attackEffectFrameCount: 5, attackEffectFrameDuration: 0.045)
    ]
}
