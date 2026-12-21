import Foundation

/// Represents a specific flag/option name (short or long).
public enum CommanderName: Equatable, Sendable {
    case short(Character)
    case long(String)
    case aliasShort(Character)
    case aliasLong(String)
}

extension CommanderName {
    public var isAlias: Bool {
        switch self {
        case .aliasShort, .aliasLong:
            true
        default:
            false
        }
    }
}

/// Mimics ArgumentParser's name specification convenience API.
public enum NameSpecification: Sendable {
    case automatic
    case short(Character)
    case longName(String)
    case shortAndLong
    case customShort(Character, allowingJoined: Bool)
    case customLong(String)

    public static var long: NameSpecification {
        .automatic
    }

    public static func long(_ value: String) -> NameSpecification {
        .longName(value)
    }

    func resolve(defaultLabel: String) -> [CommanderName] {
        switch self {
        case .automatic:
            [.long(Self.normalize(defaultLabel))]
        case let .short(char), let .customShort(char, _):
            [.short(char)]
        case let .longName(name), let .customLong(name):
            [.long(name)]
        case .shortAndLong:
            [.short(defaultLabel.first ?? "x"), .long(Self.normalize(defaultLabel))]
        }
    }

    var joinedShortName: Character? {
        if case let .customShort(name, allowingJoined: true) = self {
            return name
        }
        return nil
    }

    private static func normalize(_ label: String) -> String {
        guard !label.isEmpty else { return label }

        let scalars = Array(label.unicodeScalars)
        let uppercase = CharacterSet.uppercaseLetters
        let lowercase = CharacterSet.lowercaseLetters
        let digits = CharacterSet.decimalDigits
        let separators = CharacterSet(charactersIn: "-_ ")

        var output = ""

        func appendHyphenIfNeeded() {
            if output.last != "-", !output.isEmpty {
                output.append("-")
            }
        }

        for index in scalars.indices {
            let scalar = scalars[index]

            if separators.contains(scalar) {
                appendHyphenIfNeeded()
                continue
            }

            if uppercase.contains(scalar), index > 0 {
                let previous = scalars[index - 1]
                let endsAcronym = uppercase.contains(previous) && index + 1 < scalars.count
                    && lowercase.contains(scalars[index + 1])
                if lowercase.contains(previous) || digits.contains(previous) || endsAcronym {
                    appendHyphenIfNeeded()
                }
            }
            output.append(contentsOf: String(scalar).lowercased())
        }

        return output.trimmingCharacters(in: CharacterSet(charactersIn: "-"))
    }
}
