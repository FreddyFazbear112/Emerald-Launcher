import Foundation
import CryptoKit

class Rom {
    let bytes: Data
    
    var title: String {
        let text1 = String(data: bytes[0x150..<min(0x150 + 48, bytes.count)], encoding: .ascii)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "[^!-~]+", with: " ", options: .regularExpression) ?? ""
        if !text1.isEmpty { return text1 }
        
        let text2 = String(data: bytes[0x120..<min(0x120 + 48, bytes.count)], encoding: .ascii)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "[^!-~]+", with: " ", options: .regularExpression) ?? ""
        return text2
    }
    
    var version: String {
        String(data: bytes[0x180..<min(0x180 + 14, bytes.count)], encoding: .ascii)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }
    
    var sha1: String {
        let digest = Insecure.SHA1.hash(data: bytes)
        return digest.compactMap { String(format: "%02x", $0) }.joined()
    }
    
    init(bytes: Data) {
        self.bytes = bytes
    }
    
    func lockedOn() -> Rom? {
        let lockOnOffset = 2 * 1024 * 1024
        guard bytes.count > lockOnOffset else { return nil }
        let lockedData = bytes[lockOnOffset..<bytes.count]
        return Rom.isGenesis(data: lockedData) ? Rom(bytes: lockedData) : nil
    }
    
    static func read(from url: URL) throws -> Rom {
        let data = try Data(contentsOf: url)
        guard data.count <= 8 * 1024 * 1024 else {
            throw RomError.fileTooLarge
        }
        
        // Check if it's a ZIP
        if data.count > 4 && data[0] == 0x50 && data[1] == 0x4B {
            // For now, reject ZIPs - would need ZipArchive or similar
            throw RomError.zipNotSupported
        }
        
        // Check for 7z or RAR
        if data.starts(with: [0x37, 0x7A, 0xBC, 0xAF]) || data.starts(with: [0x52, 0x61, 0x72, 0x21]) {
            throw RomError.packedFile
        }
        
        // Check for SMD format
        if data.count >= 8 && data[8] == 0xAA && data[9] == 0xBB {
            throw RomError.smdFormat
        }
        
        guard isGenesis(data: data) else {
            throw RomError.invalidGenesisRom
        }
        
        return Rom(bytes: data)
    }
    
    private static func isGenesis(data: Data) -> Bool {
        guard data.count > 0x200 else { return false }
        let header = String(data: data[0x100..<0x110], encoding: .ascii) ?? ""
        return header.contains("SEGA")
    }
}

enum RomError: Error, LocalizedError {
    case fileTooLarge
    case zipNotSupported
    case packedFile
    case smdFormat
    case invalidGenesisRom
    
    var errorDescription: String? {
        switch self {
        case .fileTooLarge:
            return "That file is too big to be a Genesis game."
        case .zipNotSupported:
            return "ZIP files are not yet supported. Please extract the ROM first."
        case .packedFile:
            return "That file is packed as 7z or RAR. Unpack it first, or pack it as a ZIP."
        case .smdFormat:
            return "That file is an .smd copy, which has its bytes in another order. The app needs .md, .gen or .bin."
        case .invalidGenesisRom:
            return "That file is not a plain Genesis game (.md, .gen or .bin)."
        }
    }
}
