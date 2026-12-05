import Foundation

/// A visual language for the timer. Every face renders the same session.
public enum Face: String, CaseIterable, Codable, Sendable, Identifiable {
    case eclipse
    case tide
    case dotMatrix
    case growthRings
    case ascent

    public static let `default`: Face = .eclipse

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .eclipse: "Eclipse"
        case .tide: "Tide"
        case .dotMatrix: "Dot matrix"
        case .growthRings: "Growth rings"
        case .ascent: "Ascent"
        }
    }

    public var kind: String {
        switch self {
        case .eclipse: "celestial"
        case .tide: "Liquid Glass"
        case .dotMatrix: "graphic"
        case .growthRings: "your day"
        case .ascent: "cartographic"
        }
    }
}
