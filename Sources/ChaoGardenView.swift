import SwiftUI
import SceneKit

struct ChaoGardenView: View {
    @StateObject private var progress = GardenProgress()
    @State private var showInventory = false
    @State private var showTraining = false
    @Environment(\.dismiss) private var dismiss

    private var save: GardenSave { progress.save }

    var body: some View {
        ZStack {
            Color(red: 0.025, green: 0.09, blue: 0.12).ignoresSafeArea()
            VStack(spacing: 0) {
                header
                SceneView(scene: GardenScene.make(), options: [.allowsCameraControl, .autoenablesDefaultLighting])
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .overlay(alignment: .bottomLeading) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("EMERALD GARDEN").font(.system(size: 9, weight: .black)).tracking(1.6).foregroundStyle(.yellow)
                            Text(progress.message).font(.system(size: 12, weight: .semibold)).foregroundStyle(.white).lineLimit(2)
                        }.padding(12).background(.black.opacity(0.58), in: RoundedRectangle(cornerRadius: 12)).padding(12)
                    }
                    .overlay(alignment: .topTrailing) {
                        Button { progress.collectRings() } label: {
                            Label("+15", systemImage: "circle.fill").font(.system(size: 11, weight: .black))
                                .foregroundStyle(.yellow).padding(10).background(.black.opacity(0.58), in: Capsule())
                        }.padding(12)
                    }
                statsPanel
                actionBar
            }
        }
        .sheet(isPresented: $showInventory) { inventorySheet }
        .confirmationDialog("Choose a training course", isPresented: $showTraining, titleVisibility: .visible) {
            ForEach(TrainingSkill.allCases) { skill in
                Button(skill.rawValue) { progress.train(skill) }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        HStack(spacing: 11) {
            Button { dismiss() } label: {
                Image(systemName: "chevron.left").font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white).padding(10).background(.white.opacity(0.1), in: Circle())
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("CHAO GARDEN").font(.system(size: 17, weight: .black, design: .rounded)).tracking(1)
                Text("\(save.name.uppercased())  •  \(save.stage)  •  LV. \(save.level)")
                    .font(.system(size: 9, weight: .bold, design: .monospaced)).foregroundStyle(.cyan)
            }
            Spacer()
            Button { progress.claimDailyReward() } label: {
                Image(systemName: "gift.fill").foregroundStyle(.yellow).padding(9).background(.white.opacity(0.1), in: Circle())
            }
            Label("\(save.rings)", systemImage: "circle.fill")
                .font(.system(size: 12, weight: .heavy, design: .monospaced)).foregroundStyle(.yellow)
        }.padding(.horizontal, 16).padding(.vertical, 12)
    }

    private var statsPanel: some View {
        VStack(spacing: 8) {
            HStack {
                Text(save.name.uppercased()).font(.system(size: 13, weight: .black)).foregroundStyle(.yellow)
                Spacer()
                Text("AGE \(save.ageDays) DAYS  ·  \(save.experience) XP")
                    .font(.system(size: 8, weight: .bold, design: .monospaced)).foregroundStyle(.white.opacity(0.6))
            }
            stat("SWIM", save.stats.swim, .cyan)
            stat("FLY", save.stats.fly, .purple)
            stat("RUN", save.stats.run, .green)
            stat("POWER", save.stats.power, .pink)
            HStack(spacing: 12) {
                compactStat("STAMINA", save.stats.stamina, .blue)
                compactStat("HAPPINESS", save.stats.happiness, .yellow)
                compactStat("HEALTH", save.stats.health, .red)
            }
            ProgressView(value: Double(save.experience % 100), total: 100)
                .tint(.cyan)
                .overlay(alignment: .leading) {
                    Text("LEVEL PROGRESS").font(.system(size: 6, weight: .black)).foregroundStyle(.white.opacity(0.65))
                }
        }.padding(12).background(Color(red: 0.07, green: 0.12, blue: 0.19), in: RoundedRectangle(cornerRadius: 16))
            .padding(.horizontal, 12).padding(.bottom, 9)
    }

    private func stat(_ name: String, _ value: Double, _ color: Color) -> some View {
        HStack(spacing: 8) {
            Text(name).font(.system(size: 8, weight: .heavy)).frame(width: 42, alignment: .leading)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.12))
                    Capsule().fill(color).frame(width: geo.size.width * min(1, max(0, value / 100)))
                }
            }.frame(height: 6)
            Text(String(format: "%03d", Int(value))).font(.system(size: 8, weight: .bold, design: .monospaced)).frame(width: 27, alignment: .trailing)
        }.foregroundStyle(.white)
    }

    private func compactStat(_ name: String, _ value: Double, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(name).font(.system(size: 6, weight: .black)).foregroundStyle(.white.opacity(0.6))
            Text("\(Int(value))").font(.system(size: 10, weight: .black, design: .monospaced)).foregroundStyle(color)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private var actionBar: some View {
        HStack(spacing: 7) {
            action("PET", "hand.raised.fill") { progress.pet() }
            action("FEED", "leaf.fill") { progress.feedFruit() }
            action("TRAIN", "figure.run") { showTraining = true }
            action("PLAY", "sportscourt.fill") { progress.play() }
            action("REST", "moon.zzz.fill") { progress.rest() }
            action("BAG", "backpack.fill") { showInventory = true }
        }.padding(.horizontal, 10).padding(.bottom, 12)
    }

    private func action(_ title: String, _ symbol: String, run: @escaping () -> Void) -> some View {
        Button(action: run) {
            VStack(spacing: 5) {
                Image(systemName: symbol).font(.system(size: 15, weight: .bold))
                Text(title).font(.system(size: 7, weight: .black)).tracking(0.5)
            }.foregroundStyle(.white).frame(maxWidth: .infinity).padding(.vertical, 10)
                .background(Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
        }.buttonStyle(.plain)
    }

    private var inventorySheet: some View {
        NavigationStack {
            List {
                Section("GARDEN BAG") {
                    ForEach(save.inventory) { item in
                        HStack(spacing: 12) {
                            Image(systemName: item.kind == .fruit ? "carrot.fill" : item.kind == .seed ? "leaf.fill" : "figure.play")
                                .foregroundStyle(item.kind == .fruit ? .orange : .green)
                                .frame(width: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.name).font(.system(size: 14, weight: .bold))
                                Text(item.kind.rawValue.uppercased()).font(.system(size: 9, weight: .bold)).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text("×\(item.quantity)").font(.system(size: 14, weight: .black, design: .monospaced))
                            if item.id == "power-seed" && item.quantity > 0 {
                                Button("USE") { progress.usePowerSeed() }.font(.system(size: 10, weight: .black))
                            }
                        }
                    }
                }
                Section {
                    Text("Find rings around the garden and claim the daily gift to restock your bag.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Inventory")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("DONE") { showInventory = false } } }
        }.presentationDetents([.medium, .large])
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
