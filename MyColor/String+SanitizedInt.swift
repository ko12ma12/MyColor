import Foundation
extension String {
    var sanitizedInt: Int? {
        let filtered = self.filter { "0123456789".contains($0) }
        return Int(filtered)
    }
}
