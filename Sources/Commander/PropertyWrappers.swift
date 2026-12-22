/// Declares a named option (short/long) that can parse arbitrary value types.
@propertyWrapper
public struct Option<Value: ExpressibleFromArgument>: CommanderMetadata {
    private var storage: Value?
    private let nameSpecifications: [NameSpecification]
    private let help: String?
    private let hasDefaultValue: Bool
    private let parsing: OptionParsingStrategy
    private var allowsEmptyValues = false

    /// Accesses the parsed value, trapping when the option was never bound and
    /// does not default to an optional type.
    public var wrappedValue: Value {
        get { boundValue(self.storage, kind: "option") }
        set {
            self.storage = newValue
        }
    }

    public init(
        wrappedValue: Value,
        name: NameSpecification = .automatic,
        help: String? = nil,
        parsing: OptionParsingStrategy = .singleValue)
    {
        self.storage = wrappedValue
        self.nameSpecifications = [name]
        self.help = help
        self.hasDefaultValue = true
        self.parsing = parsing
    }

    public init(
        name: NameSpecification = .automatic,
        help: String? = nil,
        parsing: OptionParsingStrategy = .singleValue)
    {
        self.init(names: [name], help: help, parsing: parsing)
    }

    public init(
        names: [NameSpecification],
        help: String? = nil,
        parsing: OptionParsingStrategy = .singleValue)
    {
        self.storage = nil
        self.nameSpecifications = names
        self.help = help
        self.hasDefaultValue = false
        self.parsing = parsing
    }

    public init(
        wrappedValue: Value,
        name: NameSpecification = .automatic,
        help: String? = nil,
        parsing: OptionParsingStrategy = .singleValue,
        allowsEmptyValues: Bool)
    {
        self.init(wrappedValue: wrappedValue, name: name, help: help, parsing: parsing)
        self.allowsEmptyValues = allowsEmptyValues
    }

    public init(
        name: NameSpecification = .automatic,
        help: String? = nil,
        parsing: OptionParsingStrategy = .singleValue,
        allowsEmptyValues: Bool)
    {
        self.init(names: [name], help: help, parsing: parsing, allowsEmptyValues: allowsEmptyValues)
    }

    public init(
        names: [NameSpecification],
        help: String? = nil,
        parsing: OptionParsingStrategy = .singleValue,
        allowsEmptyValues: Bool)
    {
        self.init(names: names, help: help, parsing: parsing)
        self.allowsEmptyValues = allowsEmptyValues
    }

    public func register(label: String, signature: inout CommandSignature) {
        let resolvedLabel = propertyLabel(label)
        let resolvedNames = self.nameSpecifications.flatMap { $0.resolve(defaultLabel: resolvedLabel) }
        let definition = OptionDefinition(
            label: resolvedLabel,
            names: resolvedNames,
            help: help,
            isOptional: self.hasDefaultValue || Value.self is OptionalProtocol.Type,
            parsing: self.parsing,
            joinedShortNames: Set(self.nameSpecifications.compactMap(\.joinedShortName)),
            allowsEmptyValues: self.allowsEmptyValues)
        signature.append(.option(definition))
    }
}

extension Option: Sendable where Value: Sendable {}

/// Declares a positional argument.
@propertyWrapper
public struct Argument<Value: ExpressibleFromArgument>: CommanderMetadata {
    private var storage: Value?
    private let help: String?
    private let hasDefaultValue: Bool
    private let parsing: ArgumentParsingStrategy

    /// Accesses the parsed value, trapping when the argument is mandatory and
    /// was never bound.
    public var wrappedValue: Value {
        get { boundValue(self.storage, kind: "argument") }
        set {
            self.storage = newValue
        }
    }

    public init(
        wrappedValue: Value,
        help: String? = nil,
        parsing: ArgumentParsingStrategy = .singleValue)
    {
        self.storage = wrappedValue
        self.help = help
        self.hasDefaultValue = true
        self.parsing = parsing
    }

    public init(help: String? = nil, parsing: ArgumentParsingStrategy = .singleValue) {
        self.storage = nil
        self.help = help
        self.hasDefaultValue = false
        self.parsing = parsing
    }

    public init() {
        self.init(help: nil)
    }

    public func register(label: String, signature: inout CommandSignature) {
        let resolvedLabel = propertyLabel(label)
        let definition = ArgumentDefinition(
            label: resolvedLabel,
            help: help,
            isOptional: self.hasDefaultValue || Value.self is OptionalProtocol.Type,
            parsing: self.parsing)
        signature.append(.argument(definition))
    }
}

extension Argument: Sendable where Value: Sendable {}

/// Declares a boolean flag that defaults to `false` and toggles to `true` when
/// present in `argv`.
@propertyWrapper
public struct Flag: CommanderMetadata, Sendable {
    public var wrappedValue: Bool
    private let nameSpecifications: [NameSpecification]
    private let help: String?

    public init(wrappedValue: Bool = false, name: NameSpecification = .automatic, help: String? = nil) {
        self.init(wrappedValue: wrappedValue, names: [name], help: help)
    }

    public init(wrappedValue: Bool = false, names: [NameSpecification], help: String? = nil) {
        self.wrappedValue = wrappedValue
        self.nameSpecifications = names
        self.help = help
    }

    public func register(label: String, signature: inout CommandSignature) {
        let resolvedLabel = propertyLabel(label)
        let definition = FlagDefinition(
            label: resolvedLabel,
            names: nameSpecifications.flatMap { $0.resolve(defaultLabel: resolvedLabel) },
            help: self.help)
        signature.append(.flag(definition))
    }
}

/// Provides nested Commander metadata so you can keep related parameters
/// together while still registering them with the parent command.
@propertyWrapper
public struct OptionGroup<Group: CommanderParsable>: CommanderMetadata {
    public var wrappedValue: Group

    public init() {
        self.wrappedValue = Group()
    }

    public init(wrappedValue: Group) {
        self.wrappedValue = wrappedValue
    }

    public func register(label _: String, signature: inout CommandSignature) {
        let groupSignature = CommandSignature.describe(self.wrappedValue)
        signature.append(.group(groupSignature))
    }
}

extension OptionGroup: Sendable where Group: Sendable {}

private func propertyLabel(_ label: String) -> String {
    label.hasPrefix("_") ? String(label.dropFirst()) : label
}

private protocol OptionalProtocol {}
extension Optional: OptionalProtocol {}

private func boundValue<Value>(_ storage: Value?, kind: String) -> Value {
    if let storage {
        return storage
    }
    if Value.self is OptionalProtocol.Type, let empty = Any?.none as? Value {
        return empty
    }
    fatalError("Commander \(kind) '\(Value.self)' accessed before being bound")
}
