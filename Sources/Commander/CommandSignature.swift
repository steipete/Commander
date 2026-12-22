/// Declarative description of all options, flags, and positional arguments
/// associated with a command or reusable option group.
public struct CommandSignature: Sendable {
    public private(set) var arguments: [ArgumentDefinition]
    public private(set) var options: [OptionDefinition]
    public private(set) var flags: [FlagDefinition]
    public private(set) var optionGroups: [CommandSignature]

    /// `arguments` and `optionGroups` are separate arrays. This list records
    /// the index each `append` registered so ``flattened()`` keeps declaration order.
    private var argumentOrder: [RegisteredArgument]

    private enum RegisteredArgument: Sendable {
        case direct(Int)
        case group(Int)
    }

    public init(
        arguments: [ArgumentDefinition] = [],
        options: [OptionDefinition] = [],
        flags: [FlagDefinition] = [],
        optionGroups: [CommandSignature] = [])
    {
        self.arguments = arguments
        self.options = options
        self.flags = flags
        self.optionGroups = optionGroups
        self.argumentOrder = arguments.indices.map { .direct($0) } + optionGroups.indices.map { .group($0) }
    }

    mutating func append(_ component: CommandComponent) {
        switch component {
        case let .argument(definition):
            self.argumentOrder.append(.direct(self.arguments.count))
            self.arguments.append(definition)
        case let .option(definition):
            self.options.append(definition)
        case let .flag(definition):
            self.flags.append(definition)
        case let .group(signature):
            self.argumentOrder.append(.group(self.optionGroups.count))
            self.optionGroups.append(signature)
        }
    }

    /// Uses reflection to discover Commander property wrappers and build a
    /// signature without manually enumerating each argument. Wrappers stored
    /// on a superclass are included before wrappers stored on the subclass.
    public static func describe(_ command: some Any) -> CommandSignature {
        var signature = CommandSignature()

        // Mirror.children lists only stored properties declared on that class.
        // Inherited wrappers are on superclassMirror, from the root type down.
        var hierarchy: [Mirror] = []
        var current: Mirror? = Mirror(reflecting: command)
        while let mirror = current {
            hierarchy.append(mirror)
            current = mirror.superclassMirror
        }

        for mirror in hierarchy.reversed() {
            for child in mirror.children {
                guard let label = child.label, let metadata = child.value as? CommanderMetadata else { continue }
                metadata.register(label: label, signature: &signature)
            }
        }
        return signature
    }
}

extension CommandSignature {
    /// Returns a copy where nested option groups are merged into a single
    /// signature. Useful when building help output or agent metadata;
    /// ``CommandParser`` applies this normalization automatically.
    public func flattened() -> CommandSignature {
        guard !self.optionGroups.isEmpty else { return self }
        var combinedArguments: [ArgumentDefinition] = []
        var combinedOptions = self.options
        var combinedFlags = self.flags
        for placement in self.argumentOrder {
            switch placement {
            case let .direct(index):
                combinedArguments.append(self.arguments[index])
            case let .group(index):
                let flattenedGroup = self.optionGroups[index].flattened()
                combinedArguments.append(contentsOf: flattenedGroup.arguments)
                combinedOptions.append(contentsOf: flattenedGroup.options)
                combinedFlags.append(contentsOf: flattenedGroup.flags)
            }
        }
        return CommandSignature(
            arguments: combinedArguments,
            options: combinedOptions,
            flags: combinedFlags)
    }

    /// Appends the flags/options Commander expects across every Peekaboo CLI
    /// (verbose logging, JSON output, and explicit log level).
    public func withStandardRuntimeFlags() -> CommandSignature {
        var copy = self
        let verboseFlag = FlagDefinition(
            label: "verbose",
            names: [.short("v"), .long("verbose")],
            help: "Enable verbose logging")
        let jsonFlag = FlagDefinition(
            label: "jsonOutput",
            names: [
                .long("json"),
                .short("j"),
                .aliasLong("json-output"),
                .aliasLong("jsonOutput"),
            ],
            help: "Emit machine-readable JSON output")
        let logLevelOption = OptionDefinition(
            label: "logLevel",
            names: [.long("log-level"), .aliasLong("logLevel")],
            help: "Set log level (trace|verbose|debug|info|warning|error|critical)",
            parsing: .singleValue)
        copy.flags.append(contentsOf: [verboseFlag, jsonFlag])
        copy.options.append(logLevelOption)
        return copy
    }
}

/// Internal helper used by property wrappers when registering themselves with a
/// ``CommandSignature``.
public enum CommandComponent: Sendable {
    case argument(ArgumentDefinition)
    case option(OptionDefinition)
    case flag(FlagDefinition)
    case group(CommandSignature)
}

/// Canonical description of an option gathered from Commander property wrappers.
public struct OptionDefinition: Sendable, Equatable {
    public let label: String
    public let names: [CommanderName]
    public let help: String?
    /// Whether callers may omit this option entirely.
    public let isOptional: Bool
    public let parsing: OptionParsingStrategy
    /// Short spellings that may carry their value in the same token, such as `-Ddebug`.
    public let joinedShortNames: Set<Character>
    /// Accept explicit blank strings. The remaining strategy always forwards raw arguments.
    public let allowsEmptyValues: Bool

    public init(
        label: String,
        names: [CommanderName],
        help: String? = nil,
        isOptional: Bool = true,
        parsing: OptionParsingStrategy = .singleValue,
        joinedShortNames: Set<Character> = [])
    {
        self.init(
            label: label, names: names, help: help, isOptional: isOptional, parsing: parsing,
            joinedShortNames: joinedShortNames, allowsEmptyValues: false)
    }

    public init(
        label: String,
        names: [CommanderName],
        help: String? = nil,
        isOptional: Bool = true,
        parsing: OptionParsingStrategy = .singleValue,
        joinedShortNames: Set<Character> = [],
        allowsEmptyValues: Bool)
    {
        self.allowsEmptyValues = allowsEmptyValues
        self.label = label
        self.names = names
        self.help = help
        self.isOptional = isOptional
        self.parsing = parsing
        self.joinedShortNames = joinedShortNames
    }
}

/// Canonical description of a positional argument.
public struct ArgumentDefinition: Sendable, Equatable {
    public let label: String
    public let help: String?
    public let isOptional: Bool
    public let parsing: ArgumentParsingStrategy

    public init(
        label: String,
        help: String? = nil,
        isOptional: Bool = false,
        parsing: ArgumentParsingStrategy = .singleValue)
    {
        self.label = label
        self.help = help
        self.isOptional = isOptional
        self.parsing = parsing
    }
}

/// Canonical description of a boolean flag.
public struct FlagDefinition: Sendable, Equatable {
    public let label: String
    public let names: [CommanderName]
    public let help: String?
}

extension OptionDefinition {
    public static func make(
        label: String,
        names: [CommanderName],
        help: String? = nil,
        isOptional: Bool = true,
        parsing: OptionParsingStrategy = .singleValue,
        joinedShortNames: Set<Character> = []) -> OptionDefinition
    {
        OptionDefinition(
            label: label,
            names: names,
            help: help,
            isOptional: isOptional,
            parsing: parsing,
            joinedShortNames: joinedShortNames)
    }
}

extension FlagDefinition {
    public static func make(
        label: String,
        names: [CommanderName],
        help: String? = nil) -> FlagDefinition
    {
        FlagDefinition(label: label, names: names, help: help)
    }
}

extension ArgumentDefinition {
    public static func make(
        label: String,
        help: String? = nil,
        isOptional: Bool = false,
        parsing: ArgumentParsingStrategy = .singleValue) -> ArgumentDefinition
    {
        ArgumentDefinition(label: label, help: help, isOptional: isOptional, parsing: parsing)
    }
}

/// Describes how the parser should consume tokens for an option.
public enum OptionParsingStrategy: Sendable, Equatable {
    case singleValue
    case upToNextOption
    case remaining
}

/// Describes how many positional tokens an argument may consume.
public enum ArgumentParsingStrategy: Sendable, Equatable {
    case singleValue
    case remaining
}

protocol CommanderMetadata {
    func register(label: String, signature: inout CommandSignature)
}

/// Marker protocol adopted by option-group structs to allow Commander to
/// instantiate nested groups automatically.
public protocol CommanderParsable {
    init()
}
