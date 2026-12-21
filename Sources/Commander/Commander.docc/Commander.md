# ``Commander``

Describe command inputs with property wrappers and parse them into ``ParsedValues``.
Use ``CommandParser`` for a single command or ``Program`` to resolve a command tree.
The calling application binds the parsed strings and flags and executes the command.

## Topics

### Getting Started

- <doc:BuildingCLIs>

### Runtime Entry Points

- ``ParsableCommand``
- ``CommandDescription``
- ``Program``
- ``CommandInvocation``

### Signature Building

- ``CommandSignature``
- ``OptionDefinition``
- ``FlagDefinition``
- ``ArgumentDefinition``

### Parsing

- ``CommandParser``
- ``ParsedValues``
- ``CommanderError``

### Property Wrappers

- ``Option``
- ``Argument``
- ``Flag``
- ``OptionGroup``

### Supporting Types

- ``NameSpecification``
- ``CommanderName``
- ``ExpressibleFromArgument``
- ``OptionParsingStrategy``
- ``ValidationError``
- ``ExitCode``
