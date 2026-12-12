import Foundation

struct CodeIndexer {
    func detectLanguage(for filename: String) -> String {
        switch URL(fileURLWithPath: filename).pathExtension.lowercased() {
        case "swift": return "Swift"
        case "rs": return "Rust"
        case "metal": return "Metal"
        case "dart": return "Dart"
        case "py": return "Python"
        default: return "Source"
        }
    }
}
