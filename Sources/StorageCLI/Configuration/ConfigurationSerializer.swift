/// Produces stable, human-editable YAML from the flattened configuration model.
struct ConfigurationSerializer: Sendable {
    func serialize(_ document: ConfigurationDocument) -> String {
        var tree = ConfigurationNode.mapping([:])
        for key in document.values.keys.sorted(by: orderedKeys) {
            tree.insert(
                document.values[key] ?? .unsupported("value"),
                path: key.split(separator: ".").map(String.init))
        }
        guard case .mapping(let root) = tree else {
            return ""
        }
        return render(root, prefix: nil, indentation: 0).joined(separator: "\n") + "\n"
    }
}

private extension ConfigurationSerializer {
    func render(
        _ mapping: [String: ConfigurationNode],
        prefix: String?,
        indentation: Int
    ) -> [String] {
        mapping.keys.sorted { first, second in
            orderedKeys(
                [prefix, first].compactMap { $0 }.joined(separator: "."),
                [prefix, second].compactMap { $0 }.joined(separator: ".")
            )
        }.flatMap { key -> [String] in
            let fullKey = [prefix, key].compactMap { $0 }.joined(separator: ".")
            switch mapping[key] {
            case .scalar(let scalar):
                return [String(repeating: " ", count: indentation) + "\(key): \(render(scalar))"]
            case .mapping(let nested):
                return [String(repeating: " ", count: indentation) + "\(key):"]
                    + render(nested, prefix: fullKey, indentation: indentation + 2)
            case nil:
                return []
            }
        }
    }

    func render(_ scalar: ConfigurationScalar) -> String {
        switch scalar {
        case .string(let value):
            return safePlainString(value) ? value : quoted(value)
        case .boolean(let value):
            return value ? "true" : "false"
        case .integer(let value):
            return String(value)
        case .unsupported(let value):
            return quoted(value)
        }
    }

    func safePlainString(_ value: String) -> Bool {
        !value.isEmpty
            && value.allSatisfy { character in
                character.isLetter || character.isNumber || character == "-" || character == "_"
            }
    }

    func quoted(_ value: String) -> String {
        "\""
            + value
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: "\\n") + "\""
    }

    func orderedKeys(_ first: String, _ second: String) -> Bool {
        let firstRank = rank(first)
        let secondRank = rank(second)
        return firstRank == secondRank ? first < second : firstRank < secondRank
    }

    func rank(_ key: String) -> Int {
        ConfigurationDefaults.keyOrder.firstIndex { configuredKey in
            configuredKey == key || configuredKey.hasPrefix(key + ".")
        } ?? Int.max
    }
}

private indirect enum ConfigurationNode {
    case scalar(ConfigurationScalar)
    case mapping([String: ConfigurationNode])

    mutating func insert(_ value: ConfigurationScalar, path: [String]) {
        guard let head = path.first else {
            return
        }
        guard path.count > 1 else {
            guard case .mapping(var values) = self else {
                return
            }
            values[head] = .scalar(value)
            self = .mapping(values)
            return
        }
        guard case .mapping(var values) = self else {
            return
        }
        var child = values[head] ?? .mapping([:])
        child.insert(value, path: Array(path.dropFirst()))
        values[head] = child
        self = .mapping(values)
    }
}
