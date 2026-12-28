import Foundation
import SwiftUI
import UIKit
import AVFoundation
import AudioToolbox
import QuartzCore
import GameController

final class EmulatorRuntime: NSObject, ObservableObject {
    @Published private(set) var image: UIImage?
    @Published private(set) var isStarted = false
    @Published private(set) var isPaused = false
    @Published private(set) var errorMessage: String?

    private let emulationQueue = DispatchQueue(label: "com.freddybear.sonicios.emulation", qos: .userInteractive)
    private let frameLock = NSLock()
    private var frameInFlight = false
    private var frameBuffer = [UInt32](repeating: 0, count: 512 * 480)
    private var displayLink: CADisplayLink?
    private var audioEngine: AVAudioEngine?
    private var audioSource: AVAudioSourceNode?
    private var stopping = false
    private var targetFrameInterval: CFTimeInterval = 1.0 / 60.0
    private var lastDisplayTimestamp: CFTimeInterval = 0
    private var frameAccumulator: CFTimeInterval = 0
    private var controllerObservers: [NSObjectProtocol] = []

    func start(romPath: String) {
        guard !isStarted, !stopping else { return }
        errorMessage = nil
        isPaused = false
        emulationQueue.async { [weak self] in
            guard let self else { return }
            let root = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            let systemURL = root.appendingPathComponent("EmulatorSystem", isDirectory: true)
            let saveURL = root.appendingPathComponent("EmulatorSaves", isDirectory: true)
            let contentURL = URL(fileURLWithPath: romPath).deletingLastPathComponent()
            let success: Bool
            do {
                try FileManager.default.createDirectory(at: systemURL, withIntermediateDirectories: true)
                try FileManager.default.createDirectory(at: saveURL, withIntermediateDirectories: true)
                let directoriesReady = systemURL.path.withCString { systemPath in
                    saveURL.path.withCString { savePath in
                        contentURL.path.withCString { contentPath in
                            sonic_emulator_set_directories(systemPath, savePath, contentPath)
                        }
                    }
                }
                success = directoriesReady && romPath.withCString { sonic_emulator_start($0) }
            } catch {
                success = false
            }
            DispatchQueue.main.async {
                guard !self.stopping else {
                    self.emulationQueue.async { sonic_emulator_shutdown() }
                    return
                }
                guard success else {
                    self.errorMessage = "This ROM could not be loaded by the installed Mega Drive / Genesis core."
                    return
                }
                self.isStarted = true
                self.targetFrameInterval = 1.0 / max(20.0, min(240.0, sonic_emulator_frame_rate()))
                self.lastDisplayTimestamp = 0
                self.frameAccumulator = 0
                self.startAudio()
                self.startControllerSupport()
                let link = CADisplayLink(target: self, selector: #selector(self.displayTick(_:)))
                link.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 120, preferred: 60)
                link.add(to: .main, forMode: .common)
                self.displayLink = link
            }
        }
    }

    @objc private func displayTick(_ link: CADisplayLink) {
        guard isStarted, !isPaused else { return }
        if lastDisplayTimestamp == 0 {
            lastDisplayTimestamp = link.timestamp
        } else {
            let elapsed = min(0.1, max(0, link.timestamp - lastDisplayTimestamp))
            lastDisplayTimestamp = link.timestamp
            frameAccumulator = min(targetFrameInterval * 2, frameAccumulator + elapsed)
        }
        guard frameAccumulator >= targetFrameInterval else { return }
        frameAccumulator -= targetFrameInterval
        frameLock.lock()
        if frameInFlight {
            frameLock.unlock()
            return
        }
        frameInFlight = true
        frameLock.unlock()

        emulationQueue.async { [weak self] in
            guard let self else { return }
            sonic_emulator_run_frame()
            var width: UInt32 = 0
            var height: UInt32 = 0
            let copied = self.frameBuffer.withUnsafeMutableBufferPointer { buffer in
                sonic_emulator_copy_frame(buffer.baseAddress, buffer.count, &width, &height)
            }
            var nextImage: UIImage?
            if copied, width > 0, height > 0 {
                let byteCount = Int(width * height) * MemoryLayout<UInt32>.size
                let data = self.frameBuffer.withUnsafeBytes { rawBuffer in
                    Data(rawBuffer.prefix(byteCount))
                }
                if let provider = CGDataProvider(data: data as CFData),
                   let cgImage = CGImage(
                    width: Int(width), height: Int(height),
                    bitsPerComponent: 8, bitsPerPixel: 32,
                    bytesPerRow: Int(width) * 4,
                    space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGBitmapInfo.byteOrder32Little.union(CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipFirst.rawValue)),
                    provider: provider, decode: nil, shouldInterpolate: false,
                    intent: .defaultIntent
                   ) {
                    nextImage = UIImage(cgImage: cgImage)
                }
            }
            DispatchQueue.main.async {
                if let nextImage { self.image = nextImage }
                self.frameLock.lock()
                self.frameInFlight = false
                self.frameLock.unlock()
            }
        }
    }

    func setPaused(_ value: Bool) {
        guard isStarted else { return }
        isPaused = value
        emulationQueue.async { sonic_emulator_set_paused(value) }
    }

    func setButton(_ button: UInt32, pressed: Bool) {
        emulationQueue.async { sonic_emulator_set_button(button, pressed) }
    }

    private func startControllerSupport() {
        let center = NotificationCenter.default
        controllerObservers = [
            center.addObserver(forName: .GCControllerDidConnect, object: nil, queue: .main) { [weak self] notification in
                guard let controller = notification.object as? GCController else { return }
                self?.configureController(controller)
            },
            center.addObserver(forName: .GCControllerDidDisconnect, object: nil, queue: .main) { [weak self] _ in
                self?.releaseControllerInputs()
            }
        ]
        GCController.controllers().forEach(configureController)
        GCController.startWirelessControllerDiscovery(completionHandler: {})
    }

    private func configureController(_ controller: GCController) {
        guard let pad = controller.extendedGamepad else { return }
        pad.buttonA.pressedChangedHandler = { [weak self] _, _, pressed in self?.setButton(8, pressed: pressed) }
        pad.buttonB.pressedChangedHandler = { [weak self] _, _, pressed in self?.setButton(0, pressed: pressed) }
        pad.buttonX.pressedChangedHandler = { [weak self] _, _, pressed in self?.setButton(9, pressed: pressed) }
        pad.buttonY.pressedChangedHandler = { [weak self] _, _, pressed in self?.setButton(1, pressed: pressed) }
        pad.buttonMenu.pressedChangedHandler = { [weak self] _, _, pressed in self?.setButton(3, pressed: pressed) }
        pad.buttonOptions?.pressedChangedHandler = { [weak self] _, _, pressed in self?.setButton(2, pressed: pressed) }
        pad.dpad.valueChangedHandler = { [weak self] _, x, y in
            self?.setButton(6, pressed: x < -0.5)
            self?.setButton(7, pressed: x > 0.5)
            self?.setButton(4, pressed: y > 0.5)
            self?.setButton(5, pressed: y < -0.5)
        }

    }

    private func releaseControllerInputs() {
        let ids: [UInt32] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]
        for id in ids { setButton(id, pressed: false) }
    }

    func stop() {
        guard !stopping else { return }
        stopping = true
        displayLink?.invalidate()
        displayLink = nil
        lastDisplayTimestamp = 0
        frameAccumulator = 0
        audioEngine?.stop()
        audioEngine = nil
        controllerObservers.forEach { NotificationCenter.default.removeObserver($0) }
        controllerObservers.removeAll()
        GCController.stopWirelessControllerDiscovery()
        audioSource = nil
        isStarted = false
        isPaused = false
        emulationQueue.async {
            sonic_emulator_shutdown()
            DispatchQueue.main.async {
                self.image = nil
                self.stopping = false
            }
        }
    }

    private func startAudio() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
            let sampleRate = Double(max(8000, sonic_emulator_audio_sample_rate()))
            guard let format = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: sampleRate, channels: 2, interleaved: true) else {
                errorMessage = "Audio format initialization failed."
                return
            }
            let engine = AVAudioEngine()
            let source = AVAudioSourceNode(format: format) { _, _, frameCount, outputData in
                let buffers = UnsafeMutableAudioBufferListPointer(outputData)
                guard let memory = buffers.first?.mData?.assumingMemoryBound(to: Float.self) else {
                    return noErr
                }
                sonic_emulator_read_audio(memory, Int(frameCount))
                buffers.first?.mDataByteSize = frameCount * 2 * UInt32(MemoryLayout<Float>.size)
                return noErr
            }
            engine.attach(source)
            engine.connect(source, to: engine.mainMixerNode, format: format)
            try engine.start()
            audioSource = source
            audioEngine = engine
        } catch {
            errorMessage = "Audio could not start: \(error.localizedDescription)"
        }
    }

    deinit {
        displayLink?.invalidate()
        audioEngine?.stop()
    }
}
