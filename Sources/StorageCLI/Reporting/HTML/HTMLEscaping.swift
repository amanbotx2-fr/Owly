/// Escapes untrusted analysis text before it enters HTML markup or attributes.
enum HTMLEscaping {
    static func text(_ value: String) -> String {
        var escaped = ""
        escaped.reserveCapacity(value.utf8.count)

        for character in value {
            switch character {
            case "&":
                escaped += "&amp;"
            case "<":
                escaped += "&lt;"
            case ">":
                escaped += "&gt;"
            case "\"":
                escaped += "&quot;"
            case "'":
                escaped += "&#39;"
            default:
                escaped.append(character)
            }
        }
        return escaped
    }

    static func searchValue(_ values: [String]) -> String {
        text(values.joined(separator: " ").lowercased())
    }
}
