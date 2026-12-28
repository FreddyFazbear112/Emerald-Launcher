import Foundation
import MetalKit

// Swift wrapper for C++ emulator bridge
class EmulatorWrapper {
    private var genesisEmulator: UnsafeMutableRawPointer?
    private var gamecubeEmulator: UnsafeMutableRawPointer?
    
    init() {
        // Initialize emulators
        genesisEmulator = genesis_create()
        gamecubeEmulator = gamecube_create()
    }
    
    deinit {
        if let genesis = genesisEmulator {
            genesis_destroy(genesis)
        }
        if let gamecube = gamecubeEmulator {
            gamecube_destroy(gamecube)
        }
    }
    
    // Genesis Emulator Functions
    func loadGenesisROM(_ data: Data) -> Bool {
        guard let emu = genesisEmulator else { return false }
        return data.withUnsafeBytes { bytes in
            genesis_load_rom(emu, bytes.baseAddress?.assumingMemoryBound(to: UInt8.self), data.count)
        }
    }
    
    func runGenesisFrame() {
        guard let emu = genesisEmulator else { return }
        genesis_run_frame(emu)
    }
    
    func readGenesisMemory(address: UInt32) -> UInt32 {
        guard let emu = genesisEmulator else { return 0 }
        return genesis_read_memory(emu, address)
    }
    
    func writeGenesisMemory(address: UInt32, value: UInt32) {
        guard let emu = genesisEmulator else { return }
        genesis_write_memory(emu, address, value)
    }
    
    func setGenesisInput(buttons: UInt16) {
        guard let emu = genesisEmulator else { return }
        genesis_set_input(emu, buttons)
    }
    
    // GameCube Emulator Functions
    func loadGameCubeDisc(_ path: String) -> Bool {
        guard let emu = gamecubeEmulator else { return false }
        return path.withCString { cString in
            gamecube_load_disc(emu, cString)
        }
    }
    
    func runGameCubeFrame() {
        guard let emu = gamecubeEmulator else { return }
        gamecube_run_frame(emu)
    }
    
    func readGameCubeMemory(address: UInt32) -> UInt32 {
        guard let emu = gamecubeEmulator else { return 0 }
        return gamecube_read_memory(emu, address)
    }
    
    func writeGameCubeMemory(address: UInt32, value: UInt32) {
        guard let emu = gamecubeEmulator else { return }
        gamecube_write_memory(emu, address, value)
    }
    
    func setGameCubeInput(controllerState: UInt32) {
        guard let emu = gamecubeEmulator else { return }
        gamecube_set_input(emu, controllerState)
    }
}

// Metal texture renderer for emulator output
class EmulatorRenderer: NSObject, MTKViewDelegate {
    var device: MTLDevice
    var commandQueue: MTLCommandQueue
    private var texture: MTLTexture?
    
    init(device: MTLDevice) {
        self.device = device
        self.commandQueue = device.makeCommandQueue()!
        super.init()
    }
    
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        // Handle resize
    }
    
    func draw(in view: MTKView) {
        guard let drawable = view.currentDrawable,
              let commandBuffer = commandQueue.makeCommandBuffer(),
              let renderPassDescriptor = view.currentRenderPassDescriptor else {
            return
        }
        
        let renderEncoder = commandBuffer.makeRenderCommandEncoder(descriptor: renderPassDescriptor)!
        
        // TODO: Render emulator frame to texture
        // This would receive the frame from the emulator callback
        
        renderEncoder.endEncoding()
        commandBuffer.present(drawable)
        commandBuffer.commit()
    }
    
    func updateTexture(from data: UnsafePointer<UInt32>, width: Int, height: Int) {
        let textureDescriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .bgra8Unorm,
            width: width,
            height: height,
            mipmapped: false
        )
        textureDescriptor.usage = [.shaderRead, .renderTarget]
        
        texture = device.makeTexture(descriptor: textureDescriptor)
        
        if let texture = texture {
            let region = MTLRegionMake2D(0, 0, width, height)
            texture.replace(region: region, mipmapLevel: 0, withBytes: data, bytesPerRow: width * 4)
        }
    }
}
