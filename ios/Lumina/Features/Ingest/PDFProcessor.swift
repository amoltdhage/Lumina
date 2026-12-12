import Foundation
import LuminaKit

struct PDFProcessor {
    private let pipeline = IngestPipeline()

    func extract(from url: URL) -> (title: String, body: String, pageRange: String?) {
        pipeline.extractPDFText(from: url)
    }
}
