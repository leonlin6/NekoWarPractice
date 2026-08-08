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
    let abilityDescription: String?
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
    let visualScale: Double?

    var isPlayer: Bool { team.lowercased() == "player" }
    var introductionText: String {
        introduction ?? "よろしく！一緒に戦おう！"
    }
    var abilityDescriptionText: String {
        abilityDescription ?? "特別な能力説明はありません。"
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
        .init(id: "cat", displayName: "ねこ", introduction: "ざこざこ", abilityDescription: nil, team: "player", visualPreset: .cat, buttonImageName: "cat_walk_1", maxHP: 60, attack: 18, attackInterval: 1.0, moveSpeed: 40, range: 24, cost: 50, cooldown: 2.0, attackEffectFrameCount: 4, attackEffectFrameDuration: 0.045, visualScale: nil),
        .init(id: "tank", displayName: "こよみ", introduction: "《〈物語〉シリーズ』の主人公であり、ほとんどのエピソードで語り手を務める。思考は卑猥で、品行は劣悪、〜を好む薄い本。頭は決して良くないが、数学の成績だけは優秀。お人好しで、女の子を助けるためには命を懸けることも厭わない。ツッコミ的確で絶妙な、劇中のツッコミ担当である。", abilityDescription: "TANKが戦場にいる間、敵の注意を引きつけ、優先的に攻撃される。", team: "player", visualPreset: .tank, buttonImageName: "tank_wait_1", maxHP: 200, attack: 12, attackInterval: 1.2, moveSpeed: 22, range: 40, cost: 120, cooldown: 5.0, attackEffectFrameCount: 5, attackEffectFrameDuration: 0.045, visualScale: nil),
        .init(id: "ninja", displayName: "うなぎ猫", introduction: "Kちゃんが錦糸町のホテルで生み出したキャラクター。\n創作者本人も非常にかわいいとされている（LEON談）。", abilityDescription: nil, team: "player", visualPreset: .ninja, buttonImageName: "ninja_walk_1", maxHP: 45, attack: 28, attackInterval: 0.8, moveSpeed: 58, range: 30, cost: 90, cooldown: 3.0, attackEffectFrameCount: 5, attackEffectFrameDuration: 0.035, visualScale: nil),
        .init(id: "wizard", displayName: "リズ", introduction: "サバイバルコメディ漫画『サバこま』に登場するサキュバスの少女。\n本来は人間から精気を吸って生きる種族であるが、極度の人見知りで誘惑が苦手な落ちこぼれサキュバス。正体を隠して人間界の高校へ通い、ごく普通の青春を送ることを夢見ている。失敗を繰り返しながらも前向きに努力する姿から、作品内でも高い人気を誇るキャラクターである。", abilityDescription: nil, team: "player", visualPreset: .wizard, buttonImageName: "wizard_idle_1", maxHP: 80, attack: 24, attackInterval: 1.6, moveSpeed: 30, range: 150, cost: 160, cooldown: 6.0, attackEffectFrameCount: 6, attackEffectFrameDuration: 0.055, visualScale: nil),
        .init(id: "giant", displayName: "クッパ", introduction: "クッパ軍団（初期はカメ帝国とも）のボスキャラクター。怪獣を思わせる姿をした巨大なカメで、黄色と緑色からなる皮膚と赤色のたてがみを持ち、甲羅には10本のトゲが、頭には鋭い角が付いている。また、側面に棘が付いている黒い腕輪と首輪をはめている。\nしばしばピーチ姫をさらい、キノコ王国の平和を乱し、大勢の部下と共に暴挙を繰り返すが、その度にマリオ（一部例外あり）に野望を阻止されている。\n\nまた、『大乱闘スマッシュブラザーズ』ではフォックスをサンドバッグ扱いし、容赦なくボコボコにしたという（フォックス本人談）。", abilityDescription: "炎の攻撃は範囲ダメージを与える。", team: "player", visualPreset: .giant, buttonImageName: "giant_wait_1", maxHP: 320, attack: 36, attackInterval: 1.8, moveSpeed: 16, range: 100, cost: 220, cooldown: 2.0, attackEffectFrameCount: 3, attackEffectFrameDuration: 0.055, visualScale: nil),
        .init(id: "enemyGrunt", displayName: "Grunt", introduction: nil, abilityDescription: nil, team: "enemy", visualPreset: .enemyGrunt, buttonImageName: "enemy_brute_wait_1", maxHP: 1000, attack: 100, attackInterval: 1.1, moveSpeed: 100, range: 100, cost: 0, cooldown: 0, attackEffectFrameCount: 4, attackEffectFrameDuration: 0.045, visualScale: nil),
        .init(id: "enemyBrute", displayName: "Brute", introduction: nil, abilityDescription: nil, team: "enemy", visualPreset: .enemyBrute, buttonImageName: "enemy_brute_wait_1", maxHP: 1000, attack: 100, attackInterval: 1.7, moveSpeed: 120, range: 100, cost: 0, cooldown: 0, attackEffectFrameCount: 5, attackEffectFrameDuration: 0.045, visualScale: nil)
    ]
}
