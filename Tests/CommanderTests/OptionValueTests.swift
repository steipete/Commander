import Commander
import Testing

@Test(arguments: [OptionParsingStrategy.singleValue, .upToNextOption])
func `dash leading values`(strategy: OptionParsingStrategy) throws {
    let parser = CommandParser(signature: CommandSignature(
        options: [
            .make(label: "text", names: [.long("text"), .short("t")], parsing: strategy),
            .make(label: "output", names: [.short("o"), .aliasLong("out_file")]),
        ],
        flags: [.make(label: "json", names: [.long("json"), .aliasShort("j")])]))
    for spelling in ["--text", "-t"] {
        for value in ["- milk", "-foo bar", "-5d", "-1.5", "-1001234567", "-a\nb", "--a b", "-jj", "--9"] {
            let result = try parser.parse(arguments: [spelling, value, "-j"])
            #expect(result.options["text"] == [value])
            #expect(result.flags == ["json"])
        }
        for boundary in ["-h", "--help", "--jsn", "--typo-2=x", "-j", "-j=x", "-o", "-o=x", "--out_file=x", "--"] {
            #expect(throws: CommanderError.missingValue(option: spelling)) {
                _ = try parser.parse(arguments: [spelling, boundary])
            }
        }
    }
    let attached = try parser.parse(arguments: ["--text=--help"])
    #expect(attached.options["text"] == ["--help"])
}
