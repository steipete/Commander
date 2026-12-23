# Commander

<p align="center">
  <img src="assets/commander.png" alt="Commander overview" width="1100">
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Swift-6.0+-FA7343?style=for-the-badge&logo=swift&logoColor=white" alt="Swift 6.0+">
  <img src="https://img.shields.io/badge/platforms-macOS%20%7C%20Linux%20%7C%20iOS%20%7C%20tvOS%20%7C%20watchOS%20%7C%20visionOS-blue?style=for-the-badge" alt="Platforms">
  <a href="https://github.com/steipete/Commander/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/steipete/Commander/ci.yml?style=for-the-badge&label=tests" alt="CI Status"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-green?style=for-the-badge" alt="MIT License"></a>
</p>

Commander is a Swift library for describing commands, routing subcommands and parsing arguments. It returns `ParsedValues` with raw strings and flag labels. Your executable handles help, converts values, binds them to command instances and runs the command.

## Getting started

With a local Commander checkout next to your Swift package, add `.package(path: "../Commander")` to the package dependencies and `.product(name: "Commander", package: "Commander")` to your executable target's dependencies.

For example, put this in the `main.swift` of an executable named `capture`.

```swift
import Commander
import Foundation

struct Capture {
    @Argument(help: "Output path") var path: String
    @Option(help: "Target display index") var display: Int?
    @Flag(help: "Emit JSON") var json = false
}

let arguments = Array(CommandLine.arguments.dropFirst())
if arguments.prefix(while: { $0 != "--" }).contains(where: { $0 == "--help" || $0 == "-h" }) {
    print("Usage: capture [--display INDEX] [--json] PATH")
} else {
    let parser = CommandParser(signature: .describe(Capture()))
    do {
        let values = try parser.parse(arguments: arguments)
        print(values.positional, values.options, values.flags.sorted())
    } catch {
        FileHandle.standardError.write(Data("error: \(error)\n".utf8))
        exit(2)
    }
}
```

```sh
swift run capture --display 1 --json screen.png
# ["screen.png"] ["display": ["1"]] ["json"]
```

To route several commands, build `CommandDescriptor` values and pass them to `Program(descriptors:)`. Use `resolve(commandLine:)` for the full process command line or `resolve(arguments:)` when you have already removed the executable name. See [Building CLIs](Sources/Commander/Commander.docc/BuildingCLIs.md) for an example.

## Options and flags

| Wrapper | Description | Notable Parameters |
| --- | --- | --- |
| `@Argument` | Positional values. Commander automatically enforces optionals/non-optionals and rejects excess values. | `help`, `parsing` (`singleValue`, `remaining`) |
| `@Option` | Named options (supports short, long, and custom spellings). Non-optional values without a default are required. | `name`, `names`, `parsing` (`singleValue`, `upToNextOption`, `remaining`) |
| `@Flag` | A Boolean switch. Defaults to a long name. Use `.shortAndLong` for both spellings. | `name`, `names`, `help` |
| `@OptionGroup` | Reusable sets of options/flags (e.g., focus/window option structs). | – |

Call `signature.withStandardRuntimeFlags()` to add `-v`/`--verbose`, `-j`/`--json` (aliases `--json-output` and `--jsonOutput`), and `--log-level` (alias `--logLevel`). Avoid registering the same spellings twice.

When rendering help, filter names with `isAlias` to display only the primary spellings. All names on the same definition parse into one label.

```swift
let jsonFlag = FlagDefinition.make(
    label: "jsonOutput",
    names: [
        .short("j"),
        .long("json"),
        .aliasLong("json-output"),
        .aliasLong("jsonOutput")
    ],
    help: "Emit machine-readable JSON output"
)
```

`OptionParsingStrategy` mirrors the most common CLI behaviors:

- `singleValue`: exactly one argument follows the option (default).
- `upToNextOption`: consume all values until the next option/flag (e.g. `--include foo bar`).
- `remaining`: consume every raw token after the option, including option-looking values and `--`.

An optional option can be omitted. Once supplied, each occurrence needs a value, even when the same option appeared earlier. The `singleValue` and `upToNextOption` strategies reject empty and whitespace-only values, including `--file=`. Nonblank strings keep their original whitespace. For a command where a blank string has a defined meaning, such as clearing a title, use `@Option(allowsEmptyValues: true)` or set `allowsEmptyValues: true` on the option definition. The `remaining` strategy preserves raw strings, including blanks, for forwarding.

Positional arguments consume one token by default. Declare every required positional before the first optional positional so omitted values remain unambiguous. The final positional can opt into `@Argument(parsing: .remaining)` when a command intentionally accepts multiple values; all other commands reject trailing arguments instead of silently ignoring them.

Reflected class commands include inherited wrappers before subclass wrappers. Positional arguments inside option groups keep the group's declaration position, including before a final `remaining` argument. Explicitly constructed `CommandSignature` values keep their direct arguments before the supplied option groups.

For `singleValue` and `upToNextOption`, separate values can start with a dash, including `--text "- milk"`, `--since -5d` and `--x -10`. Exact registered names and aliases (including `=…` forms), long flag spellings such as `--jsn`, help switches and the `--` terminator end value collection. Attach a literal with `=` to avoid ambiguity, as in `--text=--help`. A short flag pack such as `-vj` following a value option is a value. Outside value collection, short flags and positional arguments keep their usual parsing.

Short options only accept joined values when they opt in explicitly. For example, `@Option(name: .customShort("D", allowingJoined: true)) var define: String?` accepts `-Ddebug`.
Direct `OptionDefinition` and `FlagDefinition` values must declare at least one non-empty name, and every entry in
`joinedShortNames` must refer to a short spelling on that same option. Signature validation rejects unreachable metadata
before parsing, including long names containing `=` and the short name `-`, which are reserved for attached values and the
bare option terminator.

## Development

See [platform support](docs/multiplatform.md) for deployment targets and CI coverage. Run tests and generate the [DocC catalog](Sources/Commander/Commander.docc) from the repository root.

```sh
swift test
swift package --disable-sandbox generate-documentation --target Commander --output-path .build/Commander.doccarchive
```

## License

[MIT](LICENSE)
