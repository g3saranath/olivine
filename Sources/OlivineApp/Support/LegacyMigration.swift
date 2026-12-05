import Foundation
import OlivineCore

/// Olivine was called Cadence. On first launch under the new name, carry over its settings,
/// session and history so nothing is lost. The old data is left in place, untouched.
enum LegacyMigration {
    private static let doneKey = "migratedFromCadence"

    static func run() {
        let standard = UserDefaults.standard
        guard !standard.bool(forKey: doneKey) else { return }
        copy(domain: "app.cadence.shared", into: UserDefaults(suiteName: SharedStore.suiteName))
        copy(domain: "app.cadence.Cadence", into: standard)
        standard.set(true, forKey: doneKey)
    }

    /// Copies only keys the new domain doesn't have yet, so it never overwrites newer data.
    private static func copy(domain: String, into target: UserDefaults?) {
        guard let target, let old = UserDefaults.standard.persistentDomain(forName: domain) else { return }
        for (key, value) in old where target.object(forKey: key) == nil {
            target.set(value, forKey: key)
        }
    }
}
