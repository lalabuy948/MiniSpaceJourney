//
//  GameScene.swift
//  MiniSpaceJourney Extension
//
//  Created by Daniil Popov on 6/15/19.
//  Copyright © 2019 Daniil Popov. All rights reserved.
//

import SpriteKit

enum GameEvent {
    case kill, hit, powerUp, bomb, wave, bossDown
    case gameOver(score: Int)
    case share(score: Int, wave: Int)
}

final class GameScene: SKScene {

    static let highScoreKey = "MiniSpaceJourneyHighestScore"

    var onEvent: ((GameEvent) -> Void)?

    private enum State { case playing, paused, over }
    private enum EnemyKind { case rock, saucer, station, boss }
    private enum PowerKind { case weapon, rapid, shield, bomb, life }
    private enum Cause { case shot, bomb, ram }

    private final class Enemy {
        let node: SKSpriteNode
        let kind: EnemyKind
        let points: Int
        let maxHP: Int
        var hp: Int
        var speed: CGFloat
        var originX: CGFloat = 0
        var drift: CGFloat = 0
        var sway: CGFloat = 0
        var spin: CGFloat = 0
        var age: CGFloat = 0
        var fireTimer: CGFloat = 0

        init(node: SKSpriteNode, kind: EnemyKind, hp: Int, speed: CGFloat, points: Int) {
            self.node = node
            self.kind = kind
            self.hp = hp
            self.maxHP = hp
            self.speed = speed
            self.points = points
        }
    }

    private struct Shot {
        let node: SKSpriteNode
        let velocity: CGVector
    }

    private struct PowerUp {
        let node: SKNode
        let kind: PowerKind
    }

    private static let waveLength: CGFloat = 18
    private static let wavesPerSet = 3
    private typealias AlienSet = (rock: String, saucer: String, station: String, space: String)
    private static let alienSets: [AlienSet] = [
        ("alien", "alien2", "alien3", "space"),
        ("retroRock", "retroSaucer", "retroStation", "retroSpace"),
        ("warpRock", "warpSaucer", "warpStation", "warpSpace")
    ]
    private static let shareZone: CGFloat = 0.8
    private static let bossEvery = 5
    private static let maxLives = 3
    private static let maxBombs = 3
    private static let font = "Helvetica-Bold"

    private static let cyan = SKColor(red: 0.3, green: 0.9, blue: 1, alpha: 1)
    private static let orange = SKColor(red: 1, green: 0.55, blue: 0.15, alpha: 1)
    private static let pink = SKColor(red: 1, green: 0.3, blue: 0.6, alpha: 1)
    private static let yellow = SKColor(red: 1, green: 0.9, blue: 0.3, alpha: 1)
    private static let green = SKColor(red: 0.4, green: 1, blue: 0.5, alpha: 1)

    // one unit is one point on a 184 pt wide watch
    private var u: CGFloat = 1
    private var halfW: CGFloat { size.width / 2 }
    private var halfH: CGFloat { size.height / 2 }

    private let world = SKNode()
    private let hud = SKNode()
    private let banners = SKNode()
    private let backdrop = SKSpriteNode(imageNamed: "space")
    private let sparkTexture = SKTexture(imageNamed: "spark")
    private let ringTexture = GameScene.circleTexture(filled: false)
    private let discTexture = GameScene.circleTexture(filled: true)
    private var textures: [String: SKTexture] = [:]
    private var stars: [(node: SKSpriteNode, speed: CGFloat)] = []

    private var ship: SKSpriteNode!
    private var flame: SKEmitterNode!
    private var shieldBubble: SKSpriteNode!
    private var flashNode: SKSpriteNode!
    private var scoreLabel: SKLabelNode!
    private var comboLabel: SKLabelNode!
    private let statusRow = SKNode()
    private var overlay: SKNode?

    private var enemies: [Enemy] = []
    private var shots: [Shot] = []
    private var bullets: [Shot] = []
    private var powerUps: [PowerUp] = []
    private var boss: Enemy?

    private var state = State.playing
    private var lastUpdate: TimeInterval = 0
    private var targetX: CGFloat = 0
    private var wave = 0
    private var setIndex = 0
    private var alienSet: AlienSet { GameScene.alienSets[setIndex] }
    private var waveTime: CGFloat = 0
    private var bossDelay: CGFloat = 0
    private var spawnTimer: CGFloat = 0
    private var fireTimer: CGFloat = 0
    private var rapidTime: CGFloat = 0
    private var invulnerable: CGFloat = 0
    private var comboTime: CGFloat = 0
    private var overTime: CGFloat = 0
    private var weaponLevel = 1
    private var hintShown = false

    private var score = 0 { didSet { scoreLabel.text = "\(score)" } }
    private var lives = 0 { didSet { refreshStatus() } }
    private var bombs = 0 { didSet { refreshStatus() } }
    private var hasShield = false { didSet { shieldBubble.isHidden = !hasShield } }
    private var combo = 0 {
        didSet {
            comboLabel.text = multiplier > 1 ? "x\(multiplier)" : ""
        }
    }
    private var multiplier: Int { min(5, 1 + combo / 6) }

    private let shipImage: String
    private let flameColor: SKColor

    init(size: CGSize, shipImage: String = "shuttle", flameColor: SKColor = GameScene.orange) {
        self.shipImage = shipImage
        self.flameColor = flameColor
        super.init(size: size)
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
        backgroundColor = .black
        u = size.width / 184
        build()
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("the scene is built in code")
    }

    // MARK: - Input

    func steer(by crownDelta: CGFloat) {
        guard state == .playing else { return }
        let limit = halfW - ship.size.width / 2
        targetX = max(-limit, min(limit, targetX + crownDelta * size.width * 2))
    }

    func start() {
        restart()
    }

    func tap(at unitPoint: CGPoint = CGPoint(x: 0.5, y: 0.5)) {
        switch state {
        case .playing:
            detonateBomb()
        case .paused:
            overlay?.removeFromParent()
            overlay = nil
            state = .playing
        case .over:
            guard overTime > 0.8 else { return }
            if unitPoint.y > GameScene.shareZone {
                onEvent?(.share(score: score, wave: wave))
            } else {
                restart()
            }
        }
    }

    func pause() {
        guard state == .playing else { return }
        state = .paused
        showOverlay(title: "PAUSED", lines: [], hint: "TAP TO RESUME")
    }

    // MARK: - Setup

    private func build() {
        backdrop.size = CGSize(width: size.height * 1.15, height: size.height * 1.15)
        backdrop.color = .black
        backdrop.colorBlendFactor = 0.55
        backdrop.blendMode = .replace
        backdrop.zPosition = -20
        addChild(backdrop)

        for i in 0..<42 {
            let depth = CGFloat(i % 3 + 1)
            let star = SKSpriteNode(color: .white, size: CGSize(width: 0.6 * depth * u, height: (depth == 3 ? 3 : 0.6 * depth) * u))
            star.alpha = 0.18 * depth
            star.zPosition = -10
            star.position = CGPoint(x: .random(in: -halfW...halfW), y: .random(in: -halfH...halfH))
            addChild(star)
            stars.append((star, 16 * depth * u))
        }

        ([shipImage, "torpedo", "gameOver"] + GameScene.alienSets.flatMap { [$0.rock, $0.saucer, $0.station] }).forEach { textures[$0] = SKTexture(imageNamed: $0) }
        SKTexture.preload(Array(textures.values) + [sparkTexture]) {}

        addChild(world)
        hud.zPosition = 100
        addChild(hud)

        ship = sprite(shipImage, width: 30 * u)
        ship.zPosition = 5
        world.addChild(ship)

        flame = SKEmitterNode()
        flame.particleTexture = sparkTexture
        flame.particleBirthRate = 90
        flame.particleLifetime = 0.25
        flame.particleLifetimeRange = 0.1
        flame.emissionAngle = -.pi / 2
        flame.emissionAngleRange = 0.35
        flame.particleSpeed = 70 * u
        flame.particleSpeedRange = 25 * u
        flame.particleScale = 0.22 * u
        flame.particleScaleSpeed = -0.6 * u
        flame.particleAlphaSpeed = -4
        flame.particleColor = flameColor
        flame.particleColorBlendFactor = 1
        flame.particleBlendMode = .add
        flame.position = CGPoint(x: 0, y: -ship.size.height * 0.42)
        flame.zPosition = -1
        flame.targetNode = world
        ship.addChild(flame)

        shieldBubble = disc(radius: 20 * u, color: GameScene.cyan)
        shieldBubble.isHidden = true
        shieldBubble.run(.repeatForever(.sequence([.scale(to: 1.08, duration: 0.5), .scale(to: 1, duration: 0.5)])))
        ship.addChild(shieldBubble)

        flashNode = SKSpriteNode(color: .white, size: size)
        flashNode.isHidden = true
        flashNode.zPosition = 40
        hud.addChild(flashNode)

        scoreLabel = label("0", size: 17, color: .white)
        scoreLabel.horizontalAlignmentMode = .left
        scoreLabel.position = CGPoint(x: -halfW + 16 * u, y: halfH - 30 * u)
        hud.addChild(scoreLabel)

        comboLabel = label("", size: 12, color: GameScene.yellow)
        comboLabel.horizontalAlignmentMode = .left
        comboLabel.position = CGPoint(x: -halfW + 16 * u, y: halfH - 58 * u)
        hud.addChild(comboLabel)

        statusRow.position = CGPoint(x: -halfW + 21 * u, y: halfH - 40 * u)
        hud.addChild(statusRow)
        hud.addChild(banners)
    }

    private func restart() {
        let leftovers = enemies.map { $0.node as SKNode } + shots.map { $0.node } + bullets.map { $0.node } + powerUps.map { $0.node }
        leftovers.forEach { $0.removeFromParent() }
        enemies = []
        shots = []
        bullets = []
        powerUps = []
        boss = nil
        overlay?.removeFromParent()
        overlay = nil
        banners.removeAllChildren()
        world.removeAllActions()
        world.position = .zero

        score = 0
        combo = 0
        wave = 0
        lives = GameScene.maxLives
        bombs = 1
        weaponLevel = 1
        hasShield = false
        rapidTime = 0
        invulnerable = 0
        bossDelay = 0
        fireTimer = 0.5

        targetX = 0
        ship.removeAllActions()
        ship.position = CGPoint(x: 0, y: -halfH + 36 * u)
        ship.alpha = 1
        ship.isHidden = false
        flame.particleBirthRate = 90

        state = .playing
        nextWave(announce: true)

        if !hintShown {
            hintShown = true
            let hint = label("CROWN: FLY   TAP: BOMB", size: 9, color: GameScene.cyan)
            hint.position = CGPoint(x: 0, y: -8 * u)
            hint.run(.sequence([.wait(forDuration: 3.5), .fadeOut(withDuration: 0.4), .removeFromParent()]))
            banners.addChild(hint)
        }
    }

    // MARK: - Loop

    override func update(_ currentTime: TimeInterval) {
        let dt = CGFloat(min(currentTime - lastUpdate, 0.05))
        lastUpdate = currentTime

        if world.isPaused != (state == .paused) { world.isPaused = state == .paused }
        guard state != .paused else { return }

        let starBoost = boss != nil ? 2.5 : 1 + CGFloat(wave) * 0.08
        for star in stars {
            star.node.position.y -= star.speed * starBoost * dt
            if star.node.position.y < -halfH {
                star.node.position = CGPoint(x: .random(in: -halfW...halfW), y: halfH)
            }
        }

        if state == .playing { step(dt) } else { overTime += dt }
    }

    private func step(_ dt: CGFloat) {
        let dx = targetX - ship.position.x
        ship.position.x += dx * min(1, dt * 16)
        ship.zRotation = max(-0.3, min(0.3, -dx * 0.02))
        backdrop.position.x = -ship.position.x * 0.08

        invulnerable -= dt
        rapidTime -= dt
        comboTime -= dt
        if comboTime <= 0 && combo > 0 { combo = 0 }

        fireTimer -= dt
        if fireTimer <= 0 {
            fire()
            fireTimer = rapidTime > 0 ? 0.15 : 0.3
        }

        if bossDelay > 0 {
            bossDelay -= dt
            if bossDelay <= 0 { spawnBoss() }
        } else {
            if boss == nil {
                waveTime += dt
                if waveTime > GameScene.waveLength { nextWave(announce: true) }
            }
            spawnTimer -= dt
            if spawnTimer <= 0 {
                spawnEnemy()
                let interval = boss != nil ? 2.4 : max(0.38, 1.15 - 0.08 * CGFloat(wave))
                spawnTimer = interval * .random(in: 0.7...1.3)
            }
        }

        move(&shots, dt)
        move(&bullets, dt)
        moveEnemies(dt)
        movePowerUps(dt)
        resolveHits()
    }

    private func move(_ list: inout [Shot], _ dt: CGFloat) {
        list.removeAll { shot in
            shot.node.position.x += shot.velocity.dx * dt
            shot.node.position.y += shot.velocity.dy * dt
            let p = shot.node.position
            guard abs(p.y) > halfH + 20 * u || abs(p.x) > halfW + 20 * u else { return false }
            shot.node.removeFromParent()
            return true
        }
    }

    private func moveEnemies(_ dt: CGFloat) {
        for enemy in enemies {
            let node = enemy.node
            switch enemy.kind {
            case .rock:
                node.position.y -= enemy.speed * dt
                node.position.x += enemy.drift * dt
                node.zRotation += enemy.spin * dt
            case .saucer:
                enemy.age += dt
                node.position.y -= enemy.speed * dt
                node.position.x = enemy.originX + sin(enemy.age * 2.4) * enemy.sway
                if wave >= 3 && node.position.y > ship.position.y + 80 * u {
                    enemy.fireTimer -= dt
                    if enemy.fireTimer <= 0 {
                        enemy.fireTimer = .random(in: 1.8...3)
                        fireBullet(from: node.position, angle: angleToShip(from: node.position))
                    }
                }
            case .station:
                node.position.y -= enemy.speed * dt
            case .boss:
                let holdY = halfH - 66 * u
                if node.position.y > holdY {
                    node.position.y -= enemy.speed * dt
                    break
                }
                enemy.age += dt
                node.position.x = sin(enemy.age * 0.8) * (halfW - node.size.width * 0.4)
                node.position.y = holdY + sin(enemy.age * 2) * 3 * u
                enemy.fireTimer -= dt
                if enemy.fireTimer <= 0 {
                    let tier = wave / GameScene.bossEvery
                    enemy.fireTimer = max(0.7, 1.6 - 0.15 * CGFloat(tier))
                    let muzzle = CGPoint(x: node.position.x, y: node.position.y - node.size.height * 0.4)
                    let aim = angleToShip(from: muzzle)
                    let spread: [CGFloat] = tier >= 2 ? [-0.6, -0.3, 0, 0.3, 0.6] : [-0.32, 0, 0.32]
                    spread.forEach { fireBullet(from: muzzle, angle: aim + $0) }
                }
            }
        }

        enemies.removeAll { enemy in
            guard enemy.node.position.y < -halfH - enemy.node.size.height else { return false }
            enemy.node.removeFromParent()
            combo = 0
            return true
        }
    }

    private func movePowerUps(_ dt: CGFloat) {
        powerUps.removeAll { item in
            item.node.position.y -= 50 * u * dt
            if near(item.node.position, ship.position, 20 * u) {
                collect(item.kind)
                item.node.removeFromParent()
                return true
            }
            guard item.node.position.y < -halfH - 12 * u else { return false }
            item.node.removeFromParent()
            return true
        }
    }

    private func resolveHits() {
        for (index, shot) in shots.enumerated().reversed() {
            guard let enemy = enemies.first(where: { overlaps($0, shot.node.position, pad: 3 * u) }) else { continue }
            shot.node.removeFromParent()
            shots.remove(at: index)
            damage(enemy, by: 1)
        }

        guard invulnerable <= 0 else { return }

        for enemy in enemies where overlaps(enemy, ship.position, pad: 9 * u) {
            if enemy.kind != .boss { destroy(enemy, cause: .ram) }
            hitPlayer()
            return
        }

        if let index = bullets.firstIndex(where: { near($0.node.position, ship.position, 10 * u) }) {
            bullets.remove(at: index).node.removeFromParent()
            hitPlayer()
        }
    }

    // MARK: - Waves and spawning

    private func nextWave(announce: Bool) {
        wave += 1
        waveTime = 0
        spawnTimer = 1.2
        let nextSet = (wave - 1) / GameScene.wavesPerSet % GameScene.alienSets.count
        if nextSet != setIndex {
            setIndex = nextSet
            let space = SKTexture(imageNamed: alienSet.space)
            backdrop.run(.sequence([
                .colorize(withColorBlendFactor: 1, duration: 0.4),
                .setTexture(space),
                .colorize(withColorBlendFactor: 0.55, duration: 0.4)
            ]))
        }
        if wave % GameScene.bossEvery == 0 {
            bossDelay = 2.2
            banner("WARNING", color: .red)
        } else {
            banner("WAVE \(wave)", color: .white)
        }
        if announce { onEvent?(.wave) }
    }

    private func spawnEnemy() {
        let fallSpeed = min(150, 48 + 7 * CGFloat(wave)) * u
        let roll = Int.random(in: 0..<100)
        let enemy: Enemy

        if boss == nil && wave >= 3 && roll < 15 {
            enemy = Enemy(node: sprite(alienSet.station, width: 34 * u), kind: .station, hp: wave >= 8 ? 4 : 3, speed: fallSpeed * 0.55, points: 50)
        } else if boss == nil && wave >= 2 && roll < 45 {
            enemy = Enemy(node: sprite(alienSet.saucer, width: 32 * u), kind: .saucer, hp: wave >= 6 ? 2 : 1, speed: fallSpeed * 0.8, points: 25)
            enemy.sway = .random(in: 16...38) * u
            enemy.fireTimer = .random(in: 0.6...1.6)
        } else {
            let width = CGFloat.random(in: 20...34) * u
            let isBig = width > 29 * u && wave >= 3
            enemy = Enemy(node: sprite(alienSet.rock, width: width), kind: .rock, hp: isBig ? 2 : 1, speed: fallSpeed * .random(in: 0.85...1.2), points: isBig ? 20 : 10)
            enemy.spin = .random(in: -2...2)
        }

        let node = enemy.node
        let limit = halfW - node.size.width / 2 - enemy.sway
        enemy.originX = .random(in: -limit...limit)
        node.position = CGPoint(x: enemy.originX, y: halfH + node.size.height)
        if enemy.kind == .rock && wave >= 2 && Int.random(in: 0..<3) == 0 {
            let flightTime = (node.position.y - ship.position.y) / enemy.speed
            enemy.drift = (ship.position.x - node.position.x) / flightTime
        }
        node.zPosition = 2
        world.addChild(node)
        enemies.append(enemy)
    }

    private func spawnBoss() {
        let tier = wave / GameScene.bossEvery
        let enemy = Enemy(node: sprite(alienSet.saucer, width: 84 * u), kind: .boss, hp: 30 + 20 * tier, speed: 45 * u, points: 500 * tier)
        let node = enemy.node
        node.color = .red
        node.colorBlendFactor = 0.35
        node.position = CGPoint(x: 0, y: halfH + node.size.height)
        node.zPosition = 3
        enemy.fireTimer = 1.5

        let barSize = CGSize(width: 60 * u, height: 3 * u)
        let track = SKSpriteNode(color: SKColor(white: 1, alpha: 0.25), size: barSize)
        track.position = CGPoint(x: 0, y: node.size.height / 2 + 6 * u)
        let fill = SKSpriteNode(color: .red, size: barSize)
        fill.anchorPoint = CGPoint(x: 0, y: 0.5)
        fill.position = CGPoint(x: -barSize.width / 2, y: 0)
        fill.name = "hp"
        track.addChild(fill)
        node.addChild(track)

        world.addChild(node)
        enemies.append(enemy)
        boss = enemy
    }

    // MARK: - Weapons

    private func fire() {
        let barrels: [(x: CGFloat, angle: CGFloat)]
        switch weaponLevel {
        case 1: barrels = [(0, 0)]
        case 2: barrels = [(-6, 0), (6, 0)]
        default: barrels = [(-7, -0.16), (0, 0), (7, 0.16)]
        }
        for barrel in barrels {
            let node = sprite("torpedo", width: 7 * u)
            node.position = CGPoint(x: ship.position.x + barrel.x * u, y: ship.position.y + 14 * u)
            node.zRotation = -barrel.angle
            node.zPosition = 4
            world.addChild(node)
            let speed = 380 * u
            shots.append(Shot(node: node, velocity: CGVector(dx: sin(barrel.angle) * speed, dy: cos(barrel.angle) * speed)))
        }
    }

    private func fireBullet(from origin: CGPoint, angle: CGFloat) {
        let node = SKSpriteNode(texture: sparkTexture, color: GameScene.pink, size: CGSize(width: 16 * u, height: 16 * u))
        node.colorBlendFactor = 1
        node.blendMode = .add
        node.position = origin
        node.zPosition = 4
        world.addChild(node)
        let speed = min(170, 105 + 4 * CGFloat(wave)) * u
        bullets.append(Shot(node: node, velocity: CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed)))
    }

    private func angleToShip(from origin: CGPoint) -> CGFloat {
        atan2(ship.position.y - origin.y, ship.position.x - origin.x)
    }

    private func detonateBomb() {
        guard bombs > 0 else { return }
        bombs -= 1
        bullets.forEach { $0.node.removeFromParent() }
        bullets = []
        for enemy in enemies {
            if enemy.kind == .boss {
                damage(enemy, by: 12)
            } else {
                destroy(enemy, cause: .bomb)
            }
        }
        ring(at: ship.position, color: GameScene.pink, radius: size.height)
        flash(.white, alpha: 0.7)
        shake(5 * u)
        onEvent?(.bomb)
    }

    // MARK: - Damage

    private func damage(_ enemy: Enemy, by amount: Int) {
        enemy.hp -= amount
        guard enemy.hp > 0 else {
            destroy(enemy, cause: .shot)
            return
        }
        let node = enemy.node
        let isBoss = enemy.kind == .boss
        node.run(.sequence([
            .colorize(with: .red, colorBlendFactor: 0.9, duration: 0),
            .wait(forDuration: 0.06),
            .colorize(with: .red, colorBlendFactor: isBoss ? 0.35 : 0, duration: 0)
        ]), withKey: "flash")
        node.childNode(withName: ".//hp")?.xScale = CGFloat(enemy.hp) / CGFloat(enemy.maxHP)
    }

    private func destroy(_ enemy: Enemy, cause: Cause) {
        guard let index = enemies.firstIndex(where: { $0 === enemy }) else { return }
        enemies.remove(at: index)
        let position = enemy.node.position
        enemy.node.removeFromParent()

        let drops = cause == .shot
        if cause != .ram {
            combo += 1
            comboTime = 2.5
            let gained = enemy.points * multiplier
            score += gained
            popup("+\(gained)", at: position, color: multiplier > 1 ? GameScene.yellow : .white)
        }

        switch enemy.kind {
        case .rock:
            explode(at: position, color: GameScene.orange, power: 1)
            if drops && Int.random(in: 0..<100) < 6 { dropPowerUp(at: position) }
        case .saucer:
            explode(at: position, color: GameScene.cyan, power: 1.2)
            if drops && Int.random(in: 0..<100) < 10 { dropPowerUp(at: position) }
        case .station:
            explode(at: position, color: GameScene.yellow, power: 1.5)
            if drops && Int.random(in: 0..<100) < 40 { dropPowerUp(at: position) }
        case .boss:
            boss = nil
            bullets.forEach { $0.node.removeFromParent() }
            bullets = []
            for i in 0..<5 {
                let offset = CGPoint(x: position.x + .random(in: -30...30) * u, y: position.y + .random(in: -18...18) * u)
                world.run(.sequence([.wait(forDuration: 0.12 * Double(i)), .run { [weak self] in
                    self?.explode(at: offset, color: i % 2 == 0 ? GameScene.orange : GameScene.yellow, power: 2)
                }]))
            }
            dropPowerUp(at: CGPoint(x: position.x - 16 * u, y: position.y))
            dropPowerUp(at: CGPoint(x: position.x + 16 * u, y: position.y))
            flash(.white, alpha: 0.6)
            shake(6 * u)
            onEvent?(.bossDown)
            nextWave(announce: false)
            return
        }
        if cause == .shot { onEvent?(.kill) }
    }

    private func hitPlayer() {
        if hasShield {
            hasShield = false
            invulnerable = 0.8
            ring(at: ship.position, color: GameScene.cyan, radius: 34 * u)
            onEvent?(.hit)
            return
        }

        lives -= 1
        combo = 0
        weaponLevel = max(1, weaponLevel - 1)
        flash(.red, alpha: 0.45)
        shake(5 * u)
        explode(at: ship.position, color: GameScene.orange, power: 1.5)

        guard lives > 0 else {
            endGame()
            return
        }
        invulnerable = 2
        let blink = SKAction.sequence([.fadeAlpha(to: 0.25, duration: 0.1), .fadeAlpha(to: 1, duration: 0.1)])
        ship.run(.repeat(blink, count: 10))
        onEvent?(.hit)
    }

    private func endGame() {
        state = .over
        overTime = 0
        ship.isHidden = true
        flame.particleBirthRate = 0

        let defaults = UserDefaults.standard
        let best = defaults.integer(forKey: GameScene.highScoreKey)
        if score > best { defaults.set(score, forKey: GameScene.highScoreKey) }

        let bestLine = score > best && score > 0 ? "NEW BEST!" : "BEST \(max(best, score))"
        showOverlay(title: nil, lines: ["SCORE \(score)", bestLine], hint: "TAP TO RETRY")
        let button = SKSpriteNode(color: GameScene.cyan.withAlphaComponent(0.25), size: CGSize(width: 76 * u, height: 18 * u))
        button.position = CGPoint(x: 0, y: -halfH * GameScene.shareZone)
        let caption = label("SHARE", size: 11, color: .white)
        caption.verticalAlignmentMode = .center
        button.addChild(caption)
        overlay?.addChild(button)
        onEvent?(.gameOver(score: score))
    }

    // MARK: - Power-ups

    private func dropPowerUp(at position: CGPoint) {
        var pool: [PowerKind] = [.rapid, .rapid, .rapid]
        if weaponLevel < 3 { pool += [.weapon, .weapon, .weapon] }
        if !hasShield { pool += [.shield, .shield] }
        if bombs < GameScene.maxBombs { pool += [.bomb, .bomb] }
        if lives < GameScene.maxLives { pool.append(.life) }
        let kind = pool.randomElement()!

        let color: SKColor
        let glyph: String?
        switch kind {
        case .weapon: (color, glyph) = (GameScene.cyan, "W")
        case .rapid: (color, glyph) = (GameScene.yellow, "R")
        case .shield: (color, glyph) = (GameScene.green, "S")
        case .bomb: (color, glyph) = (GameScene.pink, "B")
        case .life: (color, glyph) = (.white, nil)
        }

        let capsule = disc(radius: 9 * u, color: color)
        capsule.position = position
        capsule.zPosition = 3
        if let glyph = glyph {
            let text = label(glyph, size: 10, color: .white)
            text.verticalAlignmentMode = .center
            capsule.addChild(text)
        } else {
            capsule.addChild(sprite(shipImage, width: 11 * u))
        }
        capsule.run(.repeatForever(.sequence([.scale(to: 1.2, duration: 0.35), .scale(to: 1, duration: 0.35)])))
        world.addChild(capsule)
        powerUps.append(PowerUp(node: capsule, kind: kind))
    }

    private func collect(_ kind: PowerKind) {
        let text: String
        switch kind {
        case .weapon:
            weaponLevel = min(3, weaponLevel + 1)
            text = "WEAPON UP"
        case .rapid:
            rapidTime = 8
            text = "RAPID FIRE"
        case .shield:
            hasShield = true
            text = "SHIELD"
        case .bomb:
            bombs = min(GameScene.maxBombs, bombs + 1)
            text = "+1 BOMB"
        case .life:
            lives = min(GameScene.maxLives, lives + 1)
            text = "+1 LIFE"
        }
        popup(text, at: CGPoint(x: ship.position.x * 0.6, y: ship.position.y + 26 * u), color: GameScene.cyan)
        ring(at: ship.position, color: .white, radius: 26 * u)
        onEvent?(.powerUp)
    }

    // MARK: - Effects and HUD

    private func explode(at position: CGPoint, color: SKColor, power: CGFloat) {
        let burst = SKEmitterNode()
        burst.particleTexture = sparkTexture
        burst.numParticlesToEmit = Int(22 * power)
        burst.particleBirthRate = 900
        burst.particleLifetime = 0.5
        burst.particleLifetimeRange = 0.25
        burst.emissionAngleRange = .pi * 2
        burst.particleSpeed = 70 * power * u
        burst.particleSpeedRange = 50 * power * u
        burst.particleScale = 0.3 * u
        burst.particleScaleRange = 0.15 * u
        burst.particleScaleSpeed = -0.45 * u
        burst.particleAlphaSpeed = -1.8
        burst.particleColor = color
        burst.particleColorBlendFactor = 1
        burst.particleBlendMode = .add
        burst.position = position
        burst.zPosition = 6
        burst.run(.sequence([.wait(forDuration: 0.8), .removeFromParent()]))
        world.addChild(burst)

        let core = SKSpriteNode(texture: sparkTexture, color: color, size: CGSize(width: 46 * power * u, height: 46 * power * u))
        core.colorBlendFactor = 0.5
        core.blendMode = .add
        core.position = position
        core.zPosition = 6
        core.run(.sequence([.group([.scale(to: 1.5, duration: 0.2), .fadeOut(withDuration: 0.2)]), .removeFromParent()]))
        world.addChild(core)

        ring(at: position, color: .white, radius: 16 * power * u)
    }

    private func ring(at position: CGPoint, color: SKColor, radius: CGFloat) {
        let side = radius * 2 * GameScene.circleBleed
        let ring = SKSpriteNode(texture: ringTexture, color: color, size: CGSize(width: side, height: side))
        ring.colorBlendFactor = 1
        ring.position = position
        ring.zPosition = 6
        ring.setScale(0.15)
        ring.run(.sequence([.group([.scale(to: 1, duration: 0.3), .fadeOut(withDuration: 0.3)]), .removeFromParent()]))
        world.addChild(ring)
    }

    private func shake(_ amount: CGFloat) {
        let jolts = (0..<5).map { _ in
            SKAction.move(to: CGPoint(x: .random(in: -amount...amount), y: .random(in: -amount...amount)), duration: 0.03)
        }
        world.run(.sequence(jolts + [.move(to: .zero, duration: 0.03)]), withKey: "shake")
    }

    private func flash(_ color: SKColor, alpha: CGFloat) {
        flashNode.color = color
        flashNode.alpha = alpha
        flashNode.isHidden = false
        flashNode.run(.sequence([.fadeOut(withDuration: 0.3), .hide()]), withKey: "flash")
    }

    private func popup(_ text: String, at position: CGPoint, color: SKColor) {
        let node = label(text, size: 10, color: color)
        node.position = position
        node.zPosition = 7
        node.run(.sequence([.group([.moveBy(x: 0, y: 18 * u, duration: 0.6), .fadeOut(withDuration: 0.6)]), .removeFromParent()]))
        world.addChild(node)
    }

    private func banner(_ text: String, color: SKColor) {
        let node = label(text, size: 20, color: color)
        node.position = CGPoint(x: 0, y: 24 * u)
        node.setScale(0.3)
        node.alpha = 0
        node.run(.sequence([
            .group([.scale(to: 1, duration: 0.2), .fadeIn(withDuration: 0.2)]),
            .wait(forDuration: 1),
            .fadeOut(withDuration: 0.3),
            .removeFromParent()
        ]))
        banners.addChild(node)
    }

    private func showOverlay(title: String?, lines: [String], hint: String) {
        let node = SKNode()
        node.zPosition = 50
        node.addChild(SKSpriteNode(color: SKColor(white: 0, alpha: 0.6), size: size))

        if let title = title {
            let heading = label(title, size: 20, color: .white)
            heading.position = CGPoint(x: 0, y: 10 * u)
            node.addChild(heading)
        } else {
            let art = sprite("gameOver", width: size.width * 0.75)
            art.position = CGPoint(x: 0, y: 34 * u)
            node.addChild(art)
        }

        for (index, line) in lines.enumerated() {
            let text = label(line, size: index == 0 ? 16 : 11, color: index == 0 ? .white : GameScene.yellow)
            text.position = CGPoint(x: 0, y: (-38 - 17 * CGFloat(index)) * u)
            node.addChild(text)
        }

        let prompt = label(hint, size: 10, color: GameScene.cyan)
        prompt.position = CGPoint(x: 0, y: (title == nil ? -71 : -14) * u)
        prompt.run(.repeatForever(.sequence([.fadeAlpha(to: 0.3, duration: 0.5), .fadeAlpha(to: 1, duration: 0.5)])))
        node.addChild(prompt)

        hud.addChild(node)
        overlay = node
    }

    private func refreshStatus() {
        statusRow.removeAllChildren()
        var x: CGFloat = 0
        for _ in 0..<lives {
            let icon = sprite(shipImage, width: 10 * u)
            icon.position = CGPoint(x: x, y: 0)
            statusRow.addChild(icon)
            x += 12 * u
        }
        x += 2 * u
        for _ in 0..<bombs {
            let dot = SKSpriteNode(texture: sparkTexture, color: GameScene.pink, size: CGSize(width: 11 * u, height: 11 * u))
            dot.colorBlendFactor = 1
            dot.position = CGPoint(x: x, y: 0)
            statusRow.addChild(dot)
            x += 9 * u
        }
    }

    // MARK: - Helpers

    private func sprite(_ name: String, width: CGFloat) -> SKSpriteNode {
        let texture = textures[name] ?? SKTexture(imageNamed: name)
        textures[name] = texture
        let native = texture.size()
        return SKSpriteNode(texture: texture, size: CGSize(width: width, height: width * native.height / native.width))
    }

    private func disc(radius: CGFloat, color: SKColor) -> SKSpriteNode {
        let side = radius * 2 * GameScene.circleBleed
        let node = SKSpriteNode(texture: discTexture, color: color, size: CGSize(width: side, height: side))
        node.colorBlendFactor = 1
        return node
    }

    private static let circleBleed: CGFloat = 96.0 / 84.0

    // one shape node is one draw call, tinted sprites of a shared texture batch
    private static func circleTexture(filled: Bool) -> SKTexture {
        let context = CGContext(data: nil, width: 96, height: 96, bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let circle = CGRect(x: 6, y: 6, width: 84, height: 84)
        if filled {
            context.setFillColor(gray: 1, alpha: 0.16)
            context.fillEllipse(in: circle)
        }
        context.setStrokeColor(gray: 1, alpha: 1)
        context.setLineWidth(filled ? 6 : 5)
        context.strokeEllipse(in: circle)
        return SKTexture(cgImage: context.makeImage()!)
    }

    private func label(_ text: String, size: CGFloat, color: SKColor) -> SKLabelNode {
        let node = SKLabelNode(fontNamed: GameScene.font)
        node.text = text
        node.fontSize = size * u
        node.fontColor = color
        return node
    }

    private func near(_ a: CGPoint, _ b: CGPoint, _ radius: CGFloat) -> Bool {
        let dx = a.x - b.x, dy = a.y - b.y
        return dx * dx + dy * dy < radius * radius
    }

    private func overlaps(_ enemy: Enemy, _ point: CGPoint, pad: CGFloat) -> Bool {
        let rx = enemy.node.size.width * 0.42 + pad
        let ry = enemy.node.size.height * 0.42 + pad
        let dx = (point.x - enemy.node.position.x) / rx
        let dy = (point.y - enemy.node.position.y) / ry
        return dx * dx + dy * dy < 1
    }
}
