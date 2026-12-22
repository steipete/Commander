# Building CLIs with Commander

Use a command instance to describe inputs, then route arguments to the matching signature.

## Define the command

```swift
import Commander
import Foundation

struct Screenshot {
    @Option(help: "App name") var app: String
    @Flag(help: "Emit JSON") var json = false
}
```

A non-optional `@Option` without a default value is required. Use an optional value
or provide a default when callers may omit the option; Commander records that
distinction in ``OptionDefinition/isOptional`` and rejects missing required options
before command code can access an unbound wrapper. Each occurrence needs a value.
Single and multi-value options reject blank strings unless the command declares
`allowsEmptyValues: true`. The `remaining` strategy passes raw strings through.

``CommandParser`` flattens nested ``OptionGroup`` signatures automatically. Direct
parser callers can pass `CommandSignature.describe(command)` without separately
normalizing reusable groups first.

Reflection includes superclass wrappers before subclass wrappers. A positional
inside an option group stays at the group's declaration position, so a group
can precede a final `remaining` positional. When constructing a signature with
arrays explicitly, direct arguments precede the supplied groups.

## Route subcommands

For an invocation such as `tool screenshot --app Finder`, register the command name and signature together.

```swift
let signature = CommandSignature.describe(Screenshot())
let screenshot = CommandDescriptor(
    name: "screenshot",
    abstract: "Capture an app window",
    discussion: nil,
    signature: signature)
let program = Program(descriptors: [screenshot])
let arguments = Array(CommandLine.arguments.dropFirst())
if arguments == ["--help"] || arguments == ["screenshot", "--help"] {
    print("Usage: tool screenshot --app NAME [--json]")
} else {
    do {
        let invocation = try program.resolve(arguments: arguments)
        print(invocation.path)
    } catch {
        FileHandle.standardError.write(Data("error: \(error)\n".utf8))
        exit(2)
    }
}
```

An invocation contains the resolved descriptor, raw ``ParsedValues``, and the
command path so you can print breadcrumbs or analytics.

When an embedding application has already removed its executable name, use
`resolve(arguments:)` with the remaining argument tail instead.

`Program` validates the entire descriptor tree before resolving any command.
Duplicate command names, invalid default-subcommand targets, and malformed
signatures therefore fail even when the invalid command is not selected. Direct
signature consumers can run the same definition checks without parsing values:

```swift
try signature.validate()
```

Labels must be unique within each category of arguments, options or flags.
Put compatibility spellings on one option or flag definition with `aliasLong` or
`aliasShort`; declaring a second definition with the same label is rejected even
when its spelling differs. Required positional arguments must precede optional
ones, and a positional using the `remaining` strategy must be last. Every option
and flag must declare at least one non-empty name, and joined-short metadata must
refer to a short spelling on the same option. Long names containing `=` and the
short name `-` are rejected because tokenization reserves those spellings for
attached values and the bare option terminator.

When validation runs through `Program`, an invalid signature is reported as an
`invalidCommandSignature` error with the complete nested command path. Direct
signature and parser callers receive the same typed `CommanderError` reason.
