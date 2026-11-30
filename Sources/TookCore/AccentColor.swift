import Foundation

public struct AccentColor: Codable, Equatable, Sendable {
    public static let coral = AccentColor(hex: "#F7826E")!
    public let hex: String
    private var value: UInt32 { UInt32(hex.dropFirst(), radix: 16)! }
    public var red: Double { Double((value >> 16) & 255) / 255 }
    public var green: Double { Double((value >> 8) & 255) / 255 }
    public var blue: Double { Double(value & 255) / 255 }

    public init?(hex: String) {
        let digits = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        guard digits.count == 6, digits.utf8.allSatisfy({ (48...57).contains($0) || (65...70).contains($0) || (97...102).contains($0) }) else { return nil }
        self.hex = "#" + digits.uppercased()
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let hex = try container.decode(String.self)
        guard let color = Self(hex: hex) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "올바른 RGB 색상이 아닙니다.")
        }
        self = color
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(hex)
    }

    public static func load(from url: URL) -> Self {
        guard let data = try? Data(contentsOf: url), let color = try? JSONDecoder().decode(Self.self, from: data) else { return .coral }
        return color
    }

    public func save(to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true,
                                                attributes: [.posixPermissions: 0o700])
        try JSONEncoder().encode(self).write(to: url, options: .atomic)
    }
}
