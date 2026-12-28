# Milestone 1: Lexicographic Analysis – TODO

> Extend the lex-based scanner coming with the compiler framework towards a
> fully-fledged lexicographic analysis for the full range of the CiviC language.

**Status: done.** Details: [milestone-1-scanner.md](../../development/milestone-1-scanner.md)

## Scanner – `compiler/src/scanparse/lexer.l`
- [x] Type keywords: `int`, `float`, `bool`, `void`
- [x] Control flow keywords: `if`, `else`, `while`, `do`, `for`, `return`
- [x] `extern`, `export`
- [x] Symbols: `{ }`, `!`, `[ ]`
- [x] Integers: decimal, hexadecimal, octal, binary, with a 32-bit range check
- [x] Floats: `1.5`, `1.`, `.5`, `1e10`, `2.5E-3`
- [x] Comments: `// ...` and `/* ... */`, error if never closed
- [x] Errors with line and column for invalid numbers and unknown characters
- [x] Line markers of the C preprocessor (`# 12 "file.cvc"`)

## Tokens – `compiler/src/scanparse/parser.y`
- [x] `%token` line for every new token
- [x] `cflt` is a `double` (CiviC floats are 64-bit)
- [x] `SPprintTokens` for the `--tokens` option

## Tests – `compiler/test/scanner/`
- [x] All tokens, error messages, unclosed comment
- [x] All public test programs scanned after `cpp`

