import SwiftUI

struct DurationField: View {
    @Binding var duration: TimeInterval

    /// Large enough for any item, small enough that `minutes * 60` can't overflow.
    private static let maxMinutes = 99_999

    var body: some View {
        HStack(spacing: 4) {
            TextField("", value: minutes, format: .number)
                .frame(width: 52)
                .multilineTextAlignment(.trailing)
            Text(tr(.minutesUnit))
            TextField("", value: seconds, format: .number)
                .frame(width: 40)
                .multilineTextAlignment(.trailing)
            Text(tr(.secondsUnit))
        }
        .labelsHidden()
    }

    private var minutes: Binding<Int> {
        Binding(
            get: { Int(duration) / 60 },
            set: { duration = Self.duration(duration, settingMinutes: $0) }
        )
    }

    private var seconds: Binding<Int> {
        Binding(
            get: { Int(duration) % 60 },
            set: { duration = Self.duration(duration, settingSeconds: $0) }
        )
    }

    /// `duration` with its whole minutes replaced (0…99 999) and its seconds kept.
    static func duration(_ duration: TimeInterval, settingMinutes minutes: Int) -> TimeInterval {
        TimeInterval(minutes.clamped(to: 0...maxMinutes) * 60 + Int(duration) % 60)
    }

    /// `duration` with its seconds replaced (0…59) and its minutes kept.
    static func duration(_ duration: TimeInterval, settingSeconds seconds: Int) -> TimeInterval {
        TimeInterval(Int(duration) / 60 * 60 + seconds.clamped(to: 0...59))
    }
}
