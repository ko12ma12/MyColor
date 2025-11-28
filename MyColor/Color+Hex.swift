import SwiftUI

extension Color {
    init?(hex: String) {
        var cleaned = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.hasPrefix("#") { cleaned.removeFirst() }
        
        guard cleaned.count == 6 || cleaned.count == 8, let intVal = UInt64(cleaned, radix: 16) else { return nil }
        
        let a, r, g, b: Double
        if cleaned.count == 8 {
            r = Double((intVal & 0xFF000000) >> 24) / 255.0
            g = Double((intVal & 0x00FF0000) >> 16) / 255.0
            b = Double((intVal & 0x0000FF00) >> 8) / 255.0
            a = Double(intVal & 0x000000FF) / 255.0
        } else {
            a = 1.0
            r = Double((intVal & 0xFF0000) >> 16) / 255.0
            g = Double((intVal & 0x00FF00) >> 8) / 255.0
            // ↓ ここが修正箇所 (元のコードは >> 8 が余分でした)
            b = Double(intVal & 0x0000FF) / 255.0
        }
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }
}
