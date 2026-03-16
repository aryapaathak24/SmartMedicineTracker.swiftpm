import Foundation
import SwiftUI
import UIKit

// MARK: - Date

extension Date {
    var startOfDay: Date { Calendar.current.startOfDay(for: self) }
    var isToday: Bool { Calendar.current.isDateInToday(self) }

    func formatted(_ format: String) -> String {
        let f = DateFormatter()
        f.dateFormat = format
        return f.string(from: self)
    }

    static var mediumDate: DateFormatter {
        let f = DateFormatter(); f.dateStyle = .medium; f.timeStyle = .none; return f
    }
}

// MARK: - String

extension String {
    var initials: String {
        split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined().uppercased()
    }
}

// MARK: - Array

extension Array {
    subscript(safe i: Int) -> Element? {
        i >= 0 && i < count ? self[i] : nil
    }
}

// MARK: - UIImage save/load helper

extension UIImage {
    func saveToDocuments(name: String) -> String? {
        guard let jpegData = jpegData(compressionQuality: 0.85) else { return nil }
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(name)
        try? jpegData.write(to: url)
        return name
    }

    static func load(name: String) -> UIImage? {
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(name)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }
}

// MARK: - View helpers

extension View {
    @ViewBuilder
    func `if`<T: View>(_ condition: Bool, transform: (Self) -> T) -> some View {
        if condition { transform(self) } else { self }
    }
}

//                 MARK: - Expiry Chip

struct ExpiryChip: View {
    let status: ExpiryStatus
    let days: Int

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: status.sfSymbol)
                .font(.system(size: 10))
            Text(status == .expired ? "Expired" : "Expires in \(days)d")
                .font(.system(size: 10, weight: .bold))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Capsule().fill(status.color.opacity(0.15)))
        .foregroundStyle(status.color)
    }
}
