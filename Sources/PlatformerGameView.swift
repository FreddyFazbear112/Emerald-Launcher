import SwiftUI
import SpriteKit

@MainActor
final class PlatformerInput: ObservableObject {
    @Published var left = false
    @Published var right = false
    @Published var jump = false
}

struct PlatformerGameView: View {
    let level: Int
    let onExit: () -> Void
    @StateObject private var input = PlatformerInput()
    @State private var scene: EmeraldRunScene?

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if let scene {
                    SpriteView(scene: scene, options: [.ignoresSiblingOrder])
                        .ignoresSafeArea()
                }
                VStack {
                    HStack(alignment: .top) {
                        Button(action: onExit) {
                            Image(systemName: "xmark").font(.system(size: 15, weight: .black))
                                .foregroundStyle(.white).padding(12)
                                .background(.black.opacity(0.55), in: Circle())
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 3) {
                            Text("EMERALD RUN").font(.system(size: 11, weight: .black, design: .rounded)).tracking(1.5)
                            Text(String(format: "ZONE %02d  •  ACT 1", level)).font(.system(size: 9, weight: .bold, design: .monospaced)).opacity(0.75)
                        }.foregroundStyle(.white).padding(10).background(.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 12))
                    }.padding(.horizontal, 18).padding(.top, 12)
                    Spacer()
                    HStack(alignment: .bottom) {
                        HStack(spacing: 12) {
                            control("chevron.left", down: { input.left = true }, up: { input.left = false })
                            control("chevron.right", down: { input.right = true }, up: { input.right = false })
                        }
                        Spacer()
                        Button { input.jump = true } label: {
                            Image(systemName: "arrow.up").font(.system(size: 23, weight: .black))
                                .foregroundStyle(.white).frame(width: 76, height: 76)
                                .background(LinearGradient(colors: [Color(red: 1, green: 0.48, blue: 0.12), .red], startPoint: .topLeading, endPoint: .bottomTrailing), in: Circle())
                                .overlay(Circle().stroke(.white.opacity(0.65), lineWidth: 3))
                                .shadow(color: .black.opacity(0.35), radius: 8, y: 5)
                        }.simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { _ in input.jump = true }.onEnded { _ in input.jump = false })
                    }.padding(.horizontal, 24).padding(.bottom, max(geo.safeAreaInsets.bottom, 14) + 10)
                }
                if scene?.didWin == true {
                    VStack(spacing: 12) {
                        Text("ZONE CLEAR!").font(.system(size: 30, weight: .black, design: .rounded))
                        Text("RINGS  \(scene?.ringCount ?? 0)").font(.system(size: 16, weight: .bold, design: .monospaced))
                        Button("BACK TO GARDEN", action: onExit).font(.system(size: 12, weight: .black))
                            .padding(.horizontal, 22).padding(.vertical, 13)
                            .foregroundStyle(.black).background(Color.yellow, in: Capsule())
                    }.foregroundStyle(.white).padding(28).background(.black.opacity(0.82), in: RoundedRectangle(cornerRadius: 22))
                }
            }
            .background(Color.black)
            .onAppear {
                if scene == nil {
                    let s = EmeraldRunScene(size: CGSize(width: 960, height: 540), level: level)
                    s.scaleMode = .resizeFill
                    s.input = input
                    scene = s
                }
            }
        }.statusBarHidden()
    }

    private func control(_ icon: String, down: @escaping () -> Void, up: @escaping () -> Void) -> some View {
        Image(systemName: icon).font(.system(size: 21, weight: .black))
            .foregroundStyle(.white).frame(width: 62, height: 62)
            .background(.black.opacity(0.48), in: Circle())
            .overlay(Circle().stroke(.white.opacity(0.65), lineWidth: 2))
            .contentShape(Circle())
            .onLongPressGesture(minimumDuration: 0, maximumDistance: 1000, pressing: { pressing in
                if pressing { down() } else { up() }
            }, perform: {})
    }
}

final class EmeraldRunScene: SKScene, SKPhysicsContactDelegate {
    weak var input: PlatformerInput?
    private let playerCategory: UInt32 = 1
    private let groundCategory: UInt32 = 2
    private let ringCategory: UInt32 = 4
    private let enemyCategory: UInt32 = 8
    private let goalCategory: UInt32 = 16
    private var player: SKShapeNode!
    private var cameraNode = SKCameraNode()
    private var rings: [SKShapeNode] = []
    private var lastJump = false
    private var elapsed: CGFloat = 0
    private var hud: SKLabelNode!
    private var ringLabel: SKLabelNode!
    private(set) var ringCount = 0
    private(set) var didWin = false
    private var invulnerable: CGFloat = 0

    init(size: CGSize, level: Int) {
        super.init(size: size)
        backgroundColor = SKColor(red: 0.24, green: 0.72, blue: 0.91, alpha: 1)
        physicsWorld.gravity = CGVector(dx: 0, dy: -22)
        physicsWorld.contactDelegate = self
        buildWorld(level: level)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func buildWorld(level: Int) {
        let world = SKNode(); world.name = "world"; addChild(world)
        for i in 0..<8 {
            let x = CGFloat(i) * 260
            let cloud = SKShapeNode(ellipseOf: CGSize(width: 115, height: 30))
            cloud.fillColor = .white.withAlphaComponent(0.62); cloud.strokeColor = .clear
            cloud.position = CGPoint(x: x + 120, y: 395 + CGFloat(i % 3) * 34); world.addChild(cloud)
            let hill = SKShapeNode(path: hillPath(x: x, y: 0, width: 330, height: 170))
            hill.fillColor = SKColor(red: 0.12, green: 0.57, blue: 0.30, alpha: 1)
            hill.strokeColor = SKColor(red: 0.08, green: 0.39, blue: 0.22, alpha: 1); hill.lineWidth = 3
            hill.zPosition = -2; world.addChild(hill)
        }
        let length: CGFloat = 2150
        let ground = SKShapeNode(rectOf: CGSize(width: length, height: 90), cornerRadius: 8)
        ground.position = CGPoint(x: length/2, y: -45); ground.fillColor = SKColor(red: 0.57, green: 0.31, blue: 0.12, alpha: 1)
        ground.strokeColor = .clear; ground.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: length, height: 90))
        ground.physicsBody?.isDynamic = false; ground.physicsBody?.categoryBitMask = groundCategory
        world.addChild(ground)
        let turf = SKShapeNode(rectOf: CGSize(width: length, height: 18), cornerRadius: 5)
        turf.position = CGPoint(x: length/2, y: 7); turf.fillColor = SKColor(red: 0.16, green: 0.68, blue: 0.25, alpha: 1); turf.strokeColor = .clear; world.addChild(turf)
        for i in 0..<8 {
            let x = CGFloat(210 + i * 235)
            if i % 2 == 0 {
                let p = SKShapeNode(rectOf: CGSize(width: 112, height: 20), cornerRadius: 8)
                p.position = CGPoint(x: x, y: 105 + CGFloat(i % 3) * 38); p.fillColor = SKColor(red: 0.24, green: 0.72, blue: 0.30, alpha: 1)
                p.strokeColor = .white.withAlphaComponent(0.35); p.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: 112, height: 20))
                p.physicsBody?.isDynamic = false; p.physicsBody?.categoryBitMask = groundCategory; world.addChild(p)
            }
            for j in 0..<5 {
                let ring = SKShapeNode(circleOfRadius: 10)
                ring.position = CGPoint(x: x - 42 + CGFloat(j) * 22, y: 72 + CGFloat((i+j)%3)*24)
                ring.strokeColor = SKColor(red: 1, green: 0.83, blue: 0.12, alpha: 1); ring.lineWidth = 5
                ring.fillColor = .clear; ring.physicsBody = SKPhysicsBody(circleOfRadius: 12)
                ring.physicsBody?.isDynamic = false; ring.physicsBody?.categoryBitMask = ringCategory
                ring.physicsBody?.contactTestBitMask = playerCategory; world.addChild(ring); rings.append(ring)
                ring.run(.repeatForever(.sequence([.scaleX(to: 0.25, duration: 0.35), .scaleX(to: 1, duration: 0.35)])))
            }
            if i % 2 == 1 { makeEnemy(at: CGPoint(x: x + 85, y: 30), in: world) }
        }
        let goal = SKShapeNode(rectOf: CGSize(width: 24, height: 125), cornerRadius: 9)
        goal.position = CGPoint(x: 2040, y: 62); goal.fillColor = .white; goal.strokeColor = .yellow; goal.lineWidth = 5
        goal.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: 35, height: 130)); goal.physicsBody?.isDynamic = false
        goal.physicsBody?.categoryBitMask = goalCategory; goal.physicsBody?.contactTestBitMask = playerCategory; world.addChild(goal)
        let flag = SKShapeNode(rectOf: CGSize(width: 65, height: 36), cornerRadius: 8)
        flag.position = CGPoint(x: 46, y: 42); flag.fillColor = .red; flag.strokeColor = .white; goal.addChild(flag)
        player = makePlayer()
        player.position = CGPoint(x: 70, y: 60); world.addChild(player)
        cameraNode.position = CGPoint(x: 150, y: 270); addChild(cameraNode); camera = cameraNode
        hud = SKLabelNode(fontNamed: "AvenirNext-Heavy"); hud.fontSize = 17; hud.fontColor = .white
        hud.horizontalAlignmentMode = .left; hud.position = CGPoint(x: -430, y: 220); cameraNode.addChild(hud)
        ringLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy"); ringLabel.fontSize = 17; ringLabel.fontColor = .yellow
        ringLabel.horizontalAlignmentMode = .right; ringLabel.position = CGPoint(x: 430, y: 220); cameraNode.addChild(ringLabel)
    }

    private func makePlayer() -> SKShapeNode {
        let body = SKShapeNode(circleOfRadius: 23)
        body.fillColor = SKColor(red: 0.02, green: 0.39, blue: 0.91, alpha: 1)
        body.strokeColor = SKColor(red: 0.01, green: 0.18, blue: 0.56, alpha: 1); body.lineWidth = 4
        body.physicsBody = SKPhysicsBody(circleOfRadius: 19); body.physicsBody?.allowsRotation = false
        body.physicsBody?.mass = 0.8; body.physicsBody?.friction = 0.15; body.physicsBody?.restitution = 0
        body.physicsBody?.categoryBitMask = playerCategory
        body.physicsBody?.collisionBitMask = groundCategory
        body.physicsBody?.contactTestBitMask = ringCategory | enemyCategory | goalCategory
        let eye = SKShapeNode(ellipseOf: CGSize(width: 9, height: 13)); eye.fillColor = .white; eye.strokeColor = .clear
        eye.position = CGPoint(x: 9, y: 7); body.addChild(eye)
        let pupil = SKShapeNode(circleOfRadius: 3); pupil.fillColor = .black; pupil.strokeColor = .clear
        pupil.position = CGPoint(x: 11, y: 7); body.addChild(pupil)
        let shoe = SKShapeNode(ellipseOf: CGSize(width: 30, height: 10)); shoe.fillColor = .red; shoe.strokeColor = .white; shoe.lineWidth = 2
        shoe.position = CGPoint(x: 5, y: -20); body.addChild(shoe)
        return body
    }

    private func makeEnemy(at point: CGPoint, in world: SKNode) {
        let e = SKShapeNode(circleOfRadius: 17); e.position = point
        e.fillColor = SKColor(red: 0.86, green: 0.19, blue: 0.12, alpha: 1); e.strokeColor = .white; e.lineWidth = 2
        e.physicsBody = SKPhysicsBody(circleOfRadius: 17); e.physicsBody?.isDynamic = false
        e.physicsBody?.categoryBitMask = enemyCategory; e.physicsBody?.contactTestBitMask = playerCategory
        world.addChild(e)
        let eye = SKShapeNode(circleOfRadius: 4); eye.fillColor = .white; eye.strokeColor = .clear; eye.position = CGPoint(x: 5, y: 4); e.addChild(eye)
    }

    override func update(_ currentTime: TimeInterval) {
        guard !didWin else { return }
        let dt = min(0.04, currentTime - (lastTime ?? currentTime)); lastTime = currentTime
        elapsed += CGFloat(dt)
        guard let body = player.physicsBody else { return }
        if input?.left == true { body.applyForce(CGVector(dx: -150, dy: 0)) }
        if input?.right == true { body.applyForce(CGVector(dx: 190, dy: 0)) }
        body.velocity.dx = max(-330, min(430, body.velocity.dx))
        if input?.jump == true && !lastJump && abs(body.velocity.dy) < 3 {
            body.applyImpulse(CGVector(dx: 0, dy: 590))
        }
        lastJump = input?.jump ?? false
        if body.velocity.dx > 30 { player.xScale = 1 } else if body.velocity.dx < -30 { player.xScale = -1 }
        if player.position.y < -160 {
            player.position = CGPoint(x: max(70, cameraNode.position.x - 100), y: 120)
            body.velocity = .zero; ringCount = max(0, ringCount - 10)
        }
        if invulnerable > 0 { invulnerable -= CGFloat(dt) }
        cameraNode.position.x = max(size.width/2, min(2040, player.position.x + 120))
        hud.text = "ZONE  \(String(format: "%02d", 1))     TIME  \(String(format: "%02d", Int(elapsed)))"
        ringLabel.text = "RINGS  \(String(format: "%03d", ringCount))"
    }
    private var lastTime: TimeInterval?
    func didBegin(_ contact: SKPhysicsContact) {
        let a = contact.bodyA.categoryBitMask, b = contact.bodyB.categoryBitMask
        let other = a == playerCategory ? b : (b == playerCategory ? a : 0)
        guard other != 0 else { return }
        if other == ringCategory {
            let node = a == ringCategory ? contact.bodyA.node : contact.bodyB.node
            node?.removeFromParent(); ringCount += 1
        } else if other == enemyCategory {
            let enemy = a == enemyCategory ? contact.bodyA.node : contact.bodyB.node
            if player.physicsBody?.velocity.dy ?? 0 < -20 {
                enemy?.removeFromParent(); player.physicsBody?.applyImpulse(CGVector(dx: 0, dy: 230))
            } else if invulnerable <= 0 {
                invulnerable = 1.2; ringCount = max(0, ringCount - 10)
                player.physicsBody?.applyImpulse(CGVector(dx: player.position.x < (enemy?.position.x ?? 0) ? -180 : 180, dy: 260))
            }
        } else if other == goalCategory {
            didWin = true
        }
    }

    private func hillPath(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) -> CGPath {
        let p = CGMutablePath(); p.move(to: CGPoint(x: x, y: y))
        p.addCurve(to: CGPoint(x: x + width, y: y), control1: CGPoint(x: x + width*0.2, y: y + height), control2: CGPoint(x: x + width*0.8, y: y + height*0.85))
        p.closeSubpath(); return p
    }
}
