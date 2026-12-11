import Foundation

enum TimeFormat {
    /// "9:05" or "1:02:03", rounding partial seconds up so a timer never shows 0:00 early.
    static func string(_ seconds: TimeInterval) -> String {
        let total = Int(seconds.rounded(.up))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let secs = total % 60
        return hours > 0
            ? String(format: "%d:%02d:%02d", hours, minutes, secs)
            : String(format: "%d:%02d", minutes, secs)
    }
}

enum PercentFormat {
    /// 0.8 → "80%"
    static func string(_ fraction: Double) -> String {
        "\(Int(fraction * 100))%"
    }
}
