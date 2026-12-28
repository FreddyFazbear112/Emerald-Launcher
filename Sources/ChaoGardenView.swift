import SwiftUI
import SceneKit

struct ChaoGardenView: View {
    @AppStorage("chao.happiness") private var happiness = 62.0
    @AppStorage("chao.stamina") private var stamina = 48.0
    @AppStorage("chao.swim") private var swim = 0.0
    @AppStorage("chao.fly") private var fly = 0.0
    @AppStorage("chao.run") private var run = 0.0
    @AppStorage("chao.power") private var power = 0.0
    @AppStorage("chao.rings") private var rings = 120
    @State private var message = "Maria is happy to see you!"
    @State private var selectedAction = "PET"
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Color(red: 0.025, green: 0.09, blue: 0.12).ignoresSafeArea()
            VStack(spacing: 0) {
                header
                SceneView(scene: GardenScene.make(), options: [.allowsCameraControl, .autoenablesDefaultLighting])
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .overlay(alignment: .bottomLeading) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("EMERALD HILL ACT 1").font(.system(size: 9, weight: .black)).tracking(1.6).foregroundStyle(.yellow)
                            Text(message).font(.system(size: 12, weight: .semibold)).foregroundStyle(.white)
                        }
                        .padding(12).background(.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 12)).padding(12)
                    }
                statsPanel
                actionBar
            }
        }
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        HStack {
            Button { dismiss() } label: { Image(systemName: "chevron.left").font(.system(size: 16, weight: .bold)).foregroundStyle(.white).padding(10).background(.white.opacity(0.1), in: Circle()) }
            VStack(alignment: .leading, spacing: 2) {
                Text("CHAO GARDEN").font(.system(size: 17, weight: .black, design: .rounded)).tracking(1)
                Text("MARIA  •  CHILD  •  NEUTRAL").font(.system(size: 9, weight: .bold, design: .monospaced)).foregroundStyle(.cyan)
            }
            Spacer()
            Label("\(rings)", systemImage: "circle.fill").font(.system(size: 12, weight: .heavy, design: .monospaced)).foregroundStyle(.yellow)
        }.padding(.horizontal, 16).padding(.vertical, 12)
    }

    private var statsPanel: some View {
        VStack(spacing: 9) {
            HStack {
                Text("MARIA").font(.system(size: 13, weight: .black)).foregroundStyle(.yellow)
                Spacer()
                Text("LEVEL 00  ·  CHILD").font(.system(size: 9, weight: .bold, design: .monospaced)).foregroundStyle(.white.opacity(0.6))
            }
            stat("SWIM", swim, .cyan)
            stat("FLY", fly, .purple)
            stat("RUN", run, .green)
            stat("POWER", power, .pink)
            stat("STAMINA", stamina, .blue)
            stat("HAPPINESS", happiness, .yellow)
        }.padding(14).background(Color(red: 0.07, green: 0.12, blue: 0.19), in: RoundedRectangle(cornerRadius: 16))
            .padding(.horizontal, 12).padding(.bottom, 10)
    }

    private func stat(_ name: String, _ value: Double, _ color: Color) -> some View {
        HStack(spacing: 8) {
            Text(name).font(.system(size: 9, weight: .heavy)).frame(width: 68, alignment: .leading)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.12))
                    Capsule().fill(color).frame(width: geo.size.width * min(1, max(0, value / 100)))
                }
            }.frame(height: 7)
            Text(String(format: "%04d", Int(value))).font(.system(size: 9, weight: .bold, design: .monospaced)).frame(width: 34, alignment: .trailing)
        }.foregroundStyle(.white)
    }

    private var actionBar: some View {
        HStack(spacing: 8) {
            action("PET", "hand.raised.fill") {
                happiness = min(100, happiness + 8); message = "Maria loves being petted! ✨"
            }
            action("FEED", "leaf.fill") {
                guard rings >= 10 else { message = "You need 10 rings for a fruit."; return }
                rings -= 10; stamina = min(100, stamina + 5); happiness = min(100, happiness + 4)
                message = "Maria enjoyed the garden fruit!"
            }
            action("TRAIN", "figure.run") {
                run = min(100, run + 7); stamina = max(0, stamina - 3); happiness = max(0, happiness - 1)
                message = "Training improved Maria's running!"
            }
            action("PLAY", "sparkles") {
                happiness = min(100, happiness + 5); swim = min(100, swim + 2)
                message = "Maria played in the garden!"
            }
        }.padding(.horizontal, 12).padding(.bottom, 12)
    }

    private func action(_ title: String, _ symbol: String, run: @escaping () -> Void) -> some View {
        Button(action: run) {
            VStack(spacing: 6) {
                Image(systemName: symbol).font(.system(size: 17, weight: .bold))
                Text(title).font(.system(size: 9, weight: .black)).tracking(0.8)
            }.foregroundStyle(.white).frame(maxWidth: .infinity).padding(.vertical, 12)
                .background(Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
        }.buttonStyle(.plain)
    }
}

private enum GardenScene {
    static func make() -> SCNScene {
        let scene = SCNScene()
        scene.background.contents = UIColor(red: 0.28, green: 0.58, blue: 0.91, alpha: 1)
        scene.lightingEnvironment.intensity = 1.1

        let camera = SCNCamera()
        camera.fieldOfView = 48
        let cameraNode = SCNNode()
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(0, 5.2, 10.5)
        cameraNode.look(at: SCNVector3(0, 1, 0))
        scene.rootNode.addChildNode(cameraNode)

        let sun = SCNNode()
        sun.light = SCNLight(); sun.light?.type = .omni; sun.light?.intensity = 950
        sun.position = SCNVector3(-4, 8, 5); scene.rootNode.addChildNode(sun)

        let ambient = SCNNode()
        ambient.light = SCNLight(); ambient.light?.type = .ambient; ambient.light?.intensity = 380
        scene.rootNode.addChildNode(ambient)

        let grass = SCNFloor()
        grass.reflectivity = 0
        grass.firstMaterial?.diffuse.contents = UIColor(red: 0.13, green: 0.58, blue: 0.16, alpha: 1)
        let ground = SCNNode(geometry: grass); ground.position = SCNVector3(0, -0.12, 0)
        scene.rootNode.addChildNode(ground)

        let cliff = SCNBox(width: 18, height: 7, length: 1.2, chamferRadius: 0.5)
        cliff.firstMaterial?.diffuse.contents = UIColor(red: 0.43, green: 0.40, blue: 0.34, alpha: 1)
        let wall = SCNNode(geometry: cliff); wall.position = SCNVector3(0, 3.1, -5)
        scene.rootNode.addChildNode(wall)

        let water = SCNBox(width: 3.3, height: 2.8, length: 0.08, chamferRadius: 0.04)
        water.firstMaterial?.diffuse.contents = UIColor(red: 0.15, green: 0.63, blue: 0.93, alpha: 0.82)
        water.firstMaterial?.isDoubleSided = true
        let waterfall = SCNNode(geometry: water); waterfall.position = SCNVector3(3.2, 1.5, -4.3)
        scene.rootNode.addChildNode(waterfall)

        makePalm(in: scene, at: SCNVector3(-4, 0, -1.5))
        makePalm(in: scene, at: SCNVector3(4.5, 0, -2.5))
        makeChao(in: scene, at: SCNVector3(0.3, 0.03, 0.4))
        makeFruit(in: scene, at: SCNVector3(-1.3, 0.12, 0.1))
        makeFruit(in: scene, at: SCNVector3(1.5, 0.12, -0.5))
        return scene
    }

    private static func makePalm(in scene: SCNScene, at p: SCNVector3) {
        let trunk = SCNCylinder(radius: 0.12, height: 2.8)
        trunk.firstMaterial?.diffuse.contents = UIColor(red: 0.43, green: 0.25, blue: 0.12, alpha: 1)
        let t = SCNNode(geometry: trunk); t.position = SCNVector3(p.x, 1.3, p.z); scene.rootNode.addChildNode(t)
        for i in 0..<7 {
            let leaf = SCNCone(topRadius: 0.02, bottomRadius: 0.48, height: 1.8)
            leaf.firstMaterial?.diffuse.contents = UIColor(red: 0.12, green: 0.48 + CGFloat(i % 2) * 0.1, blue: 0.12, alpha: 1)
            let node = SCNNode(geometry: leaf); node.position = SCNVector3(p.x, 2.7, p.z)
            node.eulerAngles = SCNVector3(Float.pi * 0.5, Float(i) * 0.9, Float.pi * 0.28)
            scene.rootNode.addChildNode(node)
        }
    }

    private static func makeChao(in scene: SCNScene, at p: SCNVector3) {
        let root = SCNNode(); root.position = p; scene.rootNode.addChildNode(root)
        let body = SCNSphere(radius: 0.43)
        body.firstMaterial?.diffuse.contents = UIColor(red: 0.47, green: 0.86, blue: 0.96, alpha: 1)
        let torso = SCNNode(geometry: body); torso.scale = SCNVector3(0.9, 1.05, 0.75); torso.position = SCNVector3(0, 0.55, 0); root.addChildNode(torso)
        let head = SCNSphere(radius: 0.29)
        head.firstMaterial?.diffuse.contents = UIColor(red: 0.55, green: 0.91, blue: 1, alpha: 1)
        let h = SCNNode(geometry: head); h.position = SCNVector3(0, 1.05, 0.02); root.addChildNode(h)
        let orb = SCNSphere(radius: 0.13)
        orb.firstMaterial?.diffuse.contents = UIColor.systemYellow
        let o = SCNNode(geometry: orb); o.position = SCNVector3(0, 1.48, 0); root.addChildNode(o)
        for x: Float in [-0.12, 0.12] {
            let eye = SCNSphere(radius: 0.045); eye.firstMaterial?.diffuse.contents = UIColor.black
            let e = SCNNode(geometry: eye); e.position = SCNVector3(x, 1.08, 0.27); root.addChildNode(e)
        }
        for x: Float in [-0.32, 0.32] {
            let foot = SCNSphere(radius: 0.16); foot.firstMaterial?.diffuse.contents = UIColor(red: 0.35, green: 0.76, blue: 0.88, alpha: 1)
            let f = SCNNode(geometry: foot); f.scale = SCNVector3(1, 0.55, 1.2); f.position = SCNVector3(x, 0.12, 0.05); root.addChildNode(f)
        }
        let bob = SCNAction.repeatForever(.sequence([.moveBy(x: 0, y: 0.08, z: 0, duration: 0.8), .moveBy(x: 0, y: -0.08, z: 0, duration: 0.8)]))
        root.runAction(bob)
    }

    private static func makeFruit(in scene: SCNScene, at p: SCNVector3) {
        let fruit = SCNSphere(radius: 0.16)
        fruit.firstMaterial?.diffuse.contents = UIColor(red: 0.95, green: 0.38, blue: 0.13, alpha: 1)
        let node = SCNNode(geometry: fruit); node.position = p; scene.rootNode.addChildNode(node)
    }
}
