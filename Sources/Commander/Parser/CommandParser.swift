/// Parsed representation of `argv` after running ``CommandParser``.
public struct ParsedValues: Sendable, Equatable {
    public var positional: [String]
    public var options: [String: [String]]
    public var flags: Set<String>

    public init(positional: [String], options: [String: [String]], flags: Set<String>) {
        self.positional = positional
        self.options = options
        self.flags = flags
    }
}

/// Consumes tokenized arguments using a ``CommandSignature``.
public struct CommandParser: Sendable {
    let signature: CommandSignature

    public init(signature: CommandSignature) {
        self.signature = signature.flattened()
    }

    /// Tokenizes the supplied arguments and groups them into positional
    /// values, options, and flags.
    ///
    /// - Parameter arguments: Raw tokens (the `argv` tail after the command
    ///   path has been resolved).
    /// - Returns: A ``ParsedValues`` payload suitable for dependency injection
    ///   or validation.
    /// - Throws: ``CommanderError`` when the arguments do not satisfy the
    ///   signature (unknown option, missing value, etc.).
    public func parse(arguments: [String]) throws -> ParsedValues {
        let nameLookups = try CommandSignatureIndex(validating: self.signature)
        let joinedOptionShortNames = Set(self.signature.options.flatMap(\.joinedShortNames))
        let tokens = CommandLineTokenizer.tokenize(
            arguments,
            optionShortNames: nameLookups.optionShortNames,
            joinedOptionShortNames: joinedOptionShortNames,
            flagShortNames: nameLookups.flagShortNames)
        var positional: [String] = []
        var options: [String: [String]] = [:]
        var flags = Set<String>()

        var index = 0
        while index < tokens.count {
            let token = tokens[index]
            index += 1
            switch token {
            case let .option(name, attachedValue):
                let nameKey = CommandNameKey.long(name)
                if let definition = nameLookups.options[nameKey] {
                    let consumed = try Self.consumeOption(
                        definition,
                        displayName: "--\(name)",
                        attachedValue: attachedValue,
                        names: nameLookups,
                        tokens: tokens,
                        index: &index)
                    options[definition.label, default: []].append(contentsOf: consumed)
                } else if attachedValue == nil, let flagLabel = nameLookups.flags[nameKey] {
                    flags.insert(flagLabel)
                } else {
                    throw CommanderError.unknownOption(token.rawValue)
                }
            case let .short(body):
                if let name = body.first, let definition = nameLookups.options[.short(name)],
                   body.count == 1 || definition.joinedShortNames.contains(name)
                {
                    let suffix = body.dropFirst()
                    let value = suffix.first == "=" ? suffix.dropFirst() : suffix
                    let consumed = try Self.consumeOption(
                        definition,
                        displayName: "-\(name)",
                        attachedValue: suffix.isEmpty ? nil : String(value),
                        names: nameLookups,
                        tokens: tokens,
                        index: &index)
                    options[definition.label, default: []].append(contentsOf: consumed)
                } else {
                    for name in body {
                        guard let label = nameLookups.flags[.short(name)] else {
                            throw CommanderError.unknownOption("-\(name)")
                        }
                        flags.insert(label)
                    }
                }
            case let .argument(value):
                positional.append(value)
            case .terminator:
                positional.append(contentsOf: tokens[index...].map(\.rawValue))
                index = tokens.endIndex
            }
        }

        try self.validate(positional: positional, options: options)

        return ParsedValues(positional: positional, options: options, flags: flags)
    }

    private func validate(positional: [String], options: [String: [String]]) throws {
        let acceptsRemainingArguments = self.signature.arguments.last?.parsing == .remaining
        if !acceptsRemainingArguments, positional.count > self.signature.arguments.count {
            throw CommanderError.unexpectedArgument(positional[self.signature.arguments.count])
        }
        for (index, definition) in self.signature.arguments.enumerated()
            where !definition.isOptional && index >= positional.count
        {
            throw CommanderError.missingArgument(definition.label)
        }
        if let missing = self.signature.options.first(where: {
            !$0.isOptional && options[$0.label]?.isEmpty != false
        }) {
            throw CommanderError.missingValue(option: Self.displayName(for: missing))
        }
    }

    private static func displayName(for definition: OptionDefinition) -> String {
        let preferredName = definition.names.first(where: { !$0.isAlias }) ?? definition.names.first
        return preferredName.map { CommandNameKey($0).spelling } ?? definition.label
    }

    private static func consumeOption(
        _ definition: OptionDefinition,
        displayName: String,
        attachedValue: String?,
        names: CommandSignatureIndex,
        tokens: [Token],
        index: inout Int) throws -> [String]
    {
        var consumed = attachedValue.map { [$0] } ?? []
        switch definition.parsing {
        case .singleValue:
            if attachedValue == nil, index < tokens.count, let value = names.optionValue(tokens[index]) {
                consumed.append(value)
                index += 1
            }
        case .upToNextOption:
            while index < tokens.count, let value = names.optionValue(tokens[index]) {
                consumed.append(value)
                index += 1
            }
        case .remaining:
            consumed.append(contentsOf: tokens[index...].map(\.rawValue))
            index = tokens.endIndex
        }
        // Check each occurrence before combining it with earlier values for the same label.
        guard !consumed.isEmpty else { throw CommanderError.missingValue(option: displayName) }
        if definition.parsing != .remaining, !definition.allowsEmptyValues,
           consumed.contains(where: { $0.allSatisfy(\.isWhitespace) })
        {
            throw CommanderError.missingValue(option: displayName)
        }
        return consumed
    }
}

extension CommandSignatureIndex {
    fileprivate func optionValue(_ token: Token) -> String? {
        switch token {
        case .terminator:
            return nil
        case let .argument(value):
            return value
        case let .short(body):
            guard body != "h" else { return nil }
            if let name = body.first, body.count == 1 || body.dropFirst().first == "=",
               self.optionShortNames.contains(name) || self.flagShortNames.contains(name)
            {
                return nil
            }
        case let .option(name, _):
            guard self.options[.long(name)] == nil, self.flags[.long(name)] == nil,
                  name.wholeMatch(of: /[A-Za-z][A-Za-z0-9-]*/) == nil else { return nil }
        }
        return token.rawValue
    }
}
