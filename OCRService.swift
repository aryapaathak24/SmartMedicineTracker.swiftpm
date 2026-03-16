@preconcurrency import Vision
import UIKit
import Foundation

struct OCRResult: Sendable {
    var medicineName: String?
    var dosage: String?
    var expiryDate: Date?
    var brand: String?
    var rawText: String = ""
}

final class OCRService: @unchecked Sendable {
    static let shared = OCRService()
    private init() {}

    func extractInfo(from image: UIImage, completion: @escaping @Sendable (OCRResult) -> Void) {
        guard let cgImage = image.cgImage else {
            completion(OCRResult()); return
        }
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        let request = VNRecognizeTextRequest { req, _ in
            guard let obs = req.results as? [VNRecognizedTextObservation] else {
                DispatchQueue.main.async { completion(OCRResult()) }; return
            }
            let lines = obs.compactMap { $0.topCandidates(1).first?.string }
            let raw = lines.joined(separator: "\n")
            let result = self.parse(lines: lines, raw: raw)
            DispatchQueue.main.async { completion(result) }
        }
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["en-US"]
        request.usesLanguageCorrection = true
        DispatchQueue.global(qos: .userInitiated).async {
            try? handler.perform([request])
        }
    }

    private func parse(lines: [String], raw: String) -> OCRResult {
        var name: String?
        var dosage: String?
        var expiry: Date?

        // Name = first substantial line
        name = lines.first { $0.count > 2 }
        if lines.count > 1 { name = lines[1] }

        // Dosage pattern
        let dosagePat = #"(\d+(?:\.\d+)?\s*(?:mg|mcg|g|ml|IU|units?|tablet|tab|cap(?:sule)?|MG|MCG|ML))"#
        for line in lines {
            if let r = line.range(of: dosagePat, options: .regularExpression), dosage == nil {
                dosage = String(line[r])
            }
        }

        // Expiry patterns
        let full = lines.joined(separator: " ")
        let expPats = [
            #"(?:EXP|EXPIRY|EXPIRE[SD]?|USE BY|BEST BEFORE)[:\s]*(\d{1,2}[\/\-]\d{1,2}[\/\-]\d{2,4})"#,
            #"(?:EXP|EXPIRY)[:\s]*(\d{2}\/\d{2,4})"#,
            #"(\d{2}[\/\-]\d{4})"#
        ]
        for pat in expPats {
            if let r = full.range(of: pat, options: [.regularExpression, .caseInsensitive]) {
                let match = String(full[r])
                let dp = #"(\d{1,2}[\/\-]\d{1,2}[\/\-]\d{2,4}|\d{2}[\/\-]\d{4})"#
                if let dr = match.range(of: dp, options: .regularExpression) {
                    expiry = parseDate(String(match[dr])); break
                }
            }
        }

        return OCRResult(medicineName: name, dosage: dosage, expiryDate: expiry,
                         brand: lines.first, rawText: raw)
    }

    private func parseDate(_ s: String) -> Date? {
        let fmts = ["MM/dd/yyyy","dd/MM/yyyy","MM-dd-yyyy","dd-MM-yyyy","MM/yyyy","MM-yyyy"]
        let f = DateFormatter()
        for fmt in fmts { f.dateFormat = fmt; if let d = f.date(from: s) { return d } }
        return nil
    }

    // MARK: - File helpers

    func save(_ image: UIImage, for id: UUID) -> String? {
        let name = "medicine_\(id.uuidString).jpg"
        return image.saveToDocuments(name: name)
    }

    func load(name: String) -> UIImage? { UIImage.load(name: name) }

    func delete(name: String) {
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(name)
        try? FileManager.default.removeItem(at: url)
    }
}
