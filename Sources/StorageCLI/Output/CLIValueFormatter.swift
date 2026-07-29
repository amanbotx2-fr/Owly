import Foundation

enum CLIValueFormatter {
    private static let byteUnits = ["B", "KiB", "MiB", "GiB", "TiB", "PiB", "EiB"]
    private static let locale = Locale(identifier: "en_US_POSIX")

    static func bytes(_ bytes: UInt64) -> String {
        guard bytes >= 1_024 else {
            return "\(bytes) B"
        }

        var value = Double(bytes)
        var unitIndex = 0
        while value >= 1_024, unitIndex < byteUnits.count - 1 {
            value /= 1_024
            unitIndex += 1
        }

        return String(
            format: "%.1f %@",
            locale: locale,
            value,
            byteUnits[unitIndex]
        )
    }

    static func duration(_ seconds: TimeInterval) -> String {
        let duration = max(0, seconds)
        if duration < 1 {
            return String(
                format: "%.0f ms",
                locale: locale,
                duration * 1_000
            )
        }
        return String(
            format: "%.2f s",
            locale: locale,
            duration
        )
    }

    static func shortDuration(_ seconds: TimeInterval) -> String {
        String(
            format: "%.1f s",
            locale: locale,
            max(0, seconds)
        )
    }

    static func count<Value: BinaryInteger>(_ value: Value) -> String {
        let digits = String(value.magnitude)
        var reversedResult = ""

        for (index, character) in digits.reversed().enumerated() {
            if index > 0, index.isMultiple(of: 3) {
                reversedResult.append(",")
            }
            reversedResult.append(character)
        }

        let sign = value < 0 ? "-" : ""
        return sign + String(reversedResult.reversed())
    }

    static func percent(_ value: Double) -> String {
        String(
            format: "%.2f%%",
            locale: locale,
            min(100, max(0, value))
        )
    }
}
