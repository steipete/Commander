# Changelog

All notable changes to Commander will be documented in this file.

## Unreleased

## [0.5.0] - 2026-12-22

**Highlights:** You can now pass text that starts with a dash and a space, as in `--text "- milk"`, without joining it to the option with `=`.

### Changed
- Accept separate dash-leading option values such as `--text "- milk"` and `--since -5d`. Exact registered names, help switches, long flag spellings and the `--` terminator still end value collection.

### Compatibility

While collecting values, `singleValue` and `upToNextOption` treat a dash-leading token as a value unless it is `--`, `-h`, a registered option or flag name or alias (including `=…` forms), or a long name matching `--[A-Za-z][A-Za-z0-9-]*` before any `=` (including `--help` and typos such as `--jsn`).

With `upToNextOption`, `--text word -vj` now collects both `word` and `-vj`. To set two registered flags, write `--text word -v -j`.

## [0.4.0] - 2026-12-22

**Highlights:** Commander rejects blank option values by default. If your command uses `--title=""` to clear a title, declare `@Option(allowsEmptyValues: true)` for that option.

### Fixed
- Reject each missing option value, even on repeated and optional multi-value options. Single and multi-value options now reject blank strings by default. Use `allowsEmptyValues: true` for intentional blanks. Raw `remaining` values still pass through unchanged.

### Compatibility

As in 0.3.1, `--text "- milk"` fails for a single or multi-value option. Use `--text="- milk"` to pass the literal text. For `upToNextOption`, the parser now reports a missing value for `--text` before it tries to parse `- milk` as short flags. A negative number such as `--x -10` still works unless the command defines a matching short option or flag combination.

## [0.3.1] - 2026-11-15

**Highlights:** Inherited command fields are now included, and positional arguments retain declaration order across option groups.

### Fixed
- Include inherited command wrappers and preserve positional declaration order across option groups, including a final remaining argument. Thanks @SebTardif!

### Platform/CI
- Move macOS tests, Apple simulator builds, and release checks to Xcode 27 runners while preserving the existing deployment targets.

## [0.3.0] - 2026-09-13

**Highlights:** Command routing and argument parsing now fail closed on malformed or ambiguous input, and downstream exhaustive switches must handle the new `CommanderError` and `CommanderProgramError` cases.

### Added
- Accept attached long-option values such as `--output=-dash` and opt-in joined short values such as `-Ddebug`.
- Add explicit `Program.resolve(commandLine:)` and `resolve(arguments:)` entry points for generic executables and pre-trimmed argument tails.

### Fixed
- Command routing and argument parsing now fail closed on ambiguous spellings, duplicate semantic labels, invalid positional ordering, and malformed invocations instead of silently choosing or ignoring input.
- Reject empty and option-shaped root, nested, and default command names during registration, including malformed inactive branches.
- Reject option definitions whose names are empty, reserved by tokenization, or inconsistent with their joined-short metadata.
- Record option requiredness in command signatures and reject omitted or valueless non-optional, non-defaulted options before command code can access an unbound wrapper.
- Reject flag definitions whose names are empty or reserved by tokenization.
- Keep tokens after a bare `--` positional instead of routing them into an unselected `remaining` option.
- Validate every registered command signature and default-subcommand target before resolving any path so malformed inactive commands fail closed.
- Reject duplicate semantic labels within each argument, option, or flag category while preserving multiple aliases declared on one definition.
- Reject required positional arguments declared after optional ones, which cannot be bound unambiguously by position.
- Reject duplicate option, flag, root-command, and nested subcommand names with typed errors instead of silently overwriting definitions, choosing the first match, or trapping.
- Flatten nested option groups inside `CommandParser` so direct parsing honors grouped options and flags.
- Reject excess positional arguments unless the final argument explicitly uses the `remaining` parsing strategy.
- Treat negative numeric tokens as option values instead of misclassifying them as short flags.
- Preserve explicitly declared numeric short options and flag packs when classifying negative numeric tokens.
- Recognize numeric-looking joined short options such as `-12` when `-1` owns an attached value.
- Preserve option-looking arguments byte-for-byte when an option uses the `remaining` parsing strategy.
- Remove the Peekaboo-specific executable-name heuristic from `Program` routing.
- Reject missing required positional arguments while treating defaulted argument wrappers as optional input.
- Require sendable command metatypes instead of sendable command instances on Swift 6.2+, avoiding retroactive `Sendable` diagnostics when a command adopts `ParsableCommand` in another source file.

### Breaking
- `CommanderError` and `CommanderProgramError` gained validation cases; downstream exhaustive switches must handle the new failures.
- `CommanderProgramError` now rejects empty and option-shaped command names with `invalidCommandName`; exhaustive switches must handle the new case.
- `CommanderError` now distinguishes duplicate argument, option, and flag labels plus required-after-optional positional definitions; exhaustive switches must add the four new cases.
- `CommanderError` now rejects nameless options, empty or unreachable option spellings, and undeclared joined-short names with dedicated cases; exhaustive switches must add the four new cases.
- `CommanderError` now rejects nameless flags and empty or unreachable flag spellings with dedicated cases; exhaustive switches must add the three new cases.

### Platform/CI
- Update the pinned checkout action to 7.0.1 for upstream checkout fixes and dependency updates.

## [0.2.4] - 2026-07-15

### Platform/CI
- Update macOS CI and Apple simulator builds to macOS 26 and Xcode 26.6.

## [0.2.3] - 2026-07-02

### Highlights
- Commands that declare no positional inputs now reject stray arguments instead of accepting malformed invocations.
- CI once again verifies builds across all advertised Apple simulator platforms.

### Fixed
- Reject unexpected positional arguments when a command declares no positional inputs.
- Restore CI build coverage for the advertised iOS, tvOS, watchOS, and visionOS simulator targets.

## [0.2.2] - 2026-04-28

### Changed
- Refresh DocC build plugin dependency pins.

### Fixed
- Normalize the package copyright header.

## [0.2.1] - 2026-01-18

### Changed
- Update copyrights for 2026.
- Drop legacy agent-scripts pointer.

## [0.2.0] - 2025-12-05

### Breaking
- Commands now declare metadata via `commandDescription` (using `CommandDescription` / `MainActorCommandDescription.describe`) instead of the old ArgumentParser-style `configuration`. Update command types and any helpers that read command metadata.

### Added
- Commander-native `CommandDescription` model with support for abstracts, discussions, versions, usage examples, default subcommands, and “show help on empty invocation” behavior.
- Alias support for flag/option names (`CommanderName.aliasLong` / `aliasShort`) so you can keep compatibility spellings (e.g., `--json-output`, `--jsonOutput`) while presenting clean primary names such as `--json` / `-j`.
- Standard runtime flags now include `--log-level <trace|verbose|debug|info|warning|error|critical>` alongside `-v/--verbose` and the new JSON aliases.
- Added a DocC catalog plus multiplatform guide; README refreshed with the current platform story.

### Fixed
- Optional positional arguments no longer trap when accessed before binding; they now surface `nil` as expected for optional types.

### Platform/CI
- CI matrix trimmed to the platforms we actually exercise (macOS, Linux, Apple simulators); Windows/Android legs were removed and badges now match the supported set.

## [0.1.0] - 2025-11-11

### Highlights
- Declarative property-wrapper API (`@Option`, `@Argument`, `@Flag`, `@OptionGroup`) that builds `CommandSignature` metadata for parsing, help, and agent tooling.
- Program router (`Program.resolve`) that walks root/subcommand/default-subcommand hierarchies and returns parsed `CommandInvocation` values.
- Standard runtime flags out of the box (`-v/--verbose`, `--json-output`) with centralized parsing/validation.
- Binder APIs (`CommanderBindableCommand`, `CommanderBindableValues`) so existing command structs can hydrate from parsed values without rewriting runtime logic.
- Concurrency-safe by default with strict concurrency settings enabled across the package.
