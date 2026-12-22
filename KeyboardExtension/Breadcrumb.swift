import Foundation

/// Migas de pan para diagnosticar crashes al arrancar (no se puede depurar la extensión sin Xcode).
/// Cada etapa se escribe en un archivo; si el proceso muere, la siguiente carga lee la última etapa.
enum Breadcrumb {
    static var enabled = true

    private static var url: URL {
        let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        return dir.appendingPathComponent("kb_trail.txt")
    }

    static func read() -> String? { try? String(contentsOf: url, encoding: .utf8) }

    static func mark(_ text: String) {
        guard enabled else { return }
        _ = try? text.write(to: url, atomically: true, encoding: .utf8)
    }

    /// La carga terminó bien: se apaga el registro para no escribir en disco al teclear.
    static func markOK() {
        _ = try? "OK".write(to: url, atomically: true, encoding: .utf8)
        enabled = false
    }
}
