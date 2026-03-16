import UIKit
import Foundation

final class PDFExportService: @unchecked Sendable {
    static let shared = PDFExportService()
    private init() {}

    func generate(profile: UserProfile, conditions: [MedicalCondition], medicines: [Medicine]) -> Data? {
        let pageWidth: CGFloat = 612
        let pageHeight: CGFloat = 792
        let margin: CGFloat = 50
        let contentWidth = pageWidth - margin * 2
        let renderer = UIGraphicsPDFRenderer(
            bounds: CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight))

        let data = renderer.pdfData { ctx in
            ctx.beginPage()
            var y: CGFloat = margin

            let titleAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 24),
                .foregroundColor: UIColor.label
            ]
            let headerAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 16),
                .foregroundColor: UIColor.label
            ]
            let bodyAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 13),
                .foregroundColor: UIColor.label
            ]
            let smallAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.italicSystemFont(ofSize: 10),
                .foregroundColor: UIColor.secondaryLabel
            ]

            func checkPage(_ needed: CGFloat) {
                if y + needed > pageHeight - margin {
                    ctx.beginPage(); y = margin
                }
            }

            // Title
            "Emergency Medical Profile".draw(
                in: CGRect(x: margin, y: y, width: contentWidth, height: 30),
                withAttributes: titleAttrs)
            y += 36

            // Divider
            UIColor.separator.setStroke()
            let line = UIBezierPath()
            line.move(to: CGPoint(x: margin, y: y))
            line.addLine(to: CGPoint(x: pageWidth - margin, y: y))
            line.stroke()
            y += 12

            // Profile
            "Patient Information".draw(
                in: CGRect(x: margin, y: y, width: contentWidth, height: 22),
                withAttributes: headerAttrs)
            y += 26

            let profileLines = [
                "Name: \(profile.name.isEmpty ? "Not specified" : profile.name)",
                "Age: \(profile.age)",
                "Blood Group: \(profile.bloodGroup.isEmpty ? "Unknown" : profile.bloodGroup)",
                "Allergies: \(profile.allergies.isEmpty ? "None reported" : profile.allergies)",
                "Emergency Contact: \(profile.emergencyContact) \(profile.emergencyPhone)"
            ]
            for text in profileLines {
                checkPage(18)
                text.draw(
                    in: CGRect(x: margin + 8, y: y, width: contentWidth - 8, height: 18),
                    withAttributes: bodyAttrs)
                y += 18
            }
            y += 16

            // Conditions
            if !conditions.isEmpty {
                checkPage(30)
                "Medical Conditions".draw(
                    in: CGRect(x: margin, y: y, width: contentWidth, height: 22),
                    withAttributes: headerAttrs)
                y += 26
                for cond in conditions {
                    checkPage(36)
                    let condText = "• \(cond.name)"
                    condText.draw(
                        in: CGRect(x: margin + 8, y: y, width: contentWidth - 8, height: 18),
                        withAttributes: bodyAttrs)
                    y += 17
                    let dateText = "  Diagnosed: \(cond.diagnosedDate.formatted("MMM yyyy"))"
                    dateText.draw(
                        in: CGRect(x: margin + 16, y: y, width: contentWidth - 16, height: 16),
                        withAttributes: smallAttrs)
                    y += 18
                }
                y += 12
            }

            // Medicines
            if !medicines.isEmpty {
                checkPage(30)
                "Current Medications".draw(
                    in: CGRect(x: margin, y: y, width: contentWidth, height: 22),
                    withAttributes: headerAttrs)
                y += 26
                for med in medicines {
                    checkPage(40)
                    let medText = "• \(med.name) — \(med.dosage), \(med.frequency)× daily"
                    medText.draw(
                        in: CGRect(x: margin + 8, y: y, width: contentWidth - 8, height: 18),
                        withAttributes: bodyAttrs)
                    y += 17
                    let details = "  Storage: \(med.storageType) | Doctor: \(med.doctorName.isEmpty ? "N/A" : med.doctorName)"
                    details.draw(
                        in: CGRect(x: margin + 16, y: y, width: contentWidth - 16, height: 16),
                        withAttributes: smallAttrs)
                    y += 20
                }
            }

            // Footer
            let footer = "Generated by Smart Medicine Tracker on \(Date().formatted("dd MMM yyyy, HH:mm"))"
            footer.draw(
                in: CGRect(x: margin, y: pageHeight - margin, width: contentWidth, height: 14),
                withAttributes: smallAttrs)
        }
        return data
    }

    func saveToTemp(data: Data) -> URL? {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("EmergencyProfile_\(Int(Date().timeIntervalSince1970)).pdf")
        do {
            try data.write(to: url)
            return url
        } catch { return nil }
    }
}
