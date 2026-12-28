# Milestone 1: Lexikalische Analyse

## Aufgabe

> Extend the lex-based scanner coming with the compiler framework towards a
> fully-fledged lexicographic analysis for the full range of the CiviC language.

Der Scanner zerlegt den Quelltext in Tokens. Ob die Tokens zusammen ein gültiges
Programm ergeben, prüft erst der Parser (Milestone 4).

```text
x = 0xFF;   →   ID x   LET   NUM 255   SEMICOLON
```

## Ausgangslage

Der Scanner aus dem Framework kannte nur `( ) , ;`, die arithmetischen,
vergleichenden und logischen Operatoren (ohne `!`), `=`, `true`/`false`,
Bezeichner und Dezimalzahlen. Unbekannte Zeichen wurden nicht als Fehler gemeldet.

## Was wir ergänzt haben

Die Regeln stehen in `compiler/src/scanparse/lexer.l`, die Token-Deklarationen
in `compiler/src/scanparse/parser.y`.

| Bereich | Ergänzung |
|---|---|
| Typen | `int`, `float`, `bool`, `void` |
| Kontrollfluss | `if`, `else`, `while`, `do`, `for`, `return` |
| Weitere Schlüsselwörter | `extern`, `export` |
| Symbole | `{ }`, `!` und `[ ]` für die Array-Erweiterung |
| Ganzzahlen | hexadezimal `0xFF`, oktal `017`, binär `0b101` |
| Gleitkommazahlen | `1.5`, `1.`, `.5`, `1e10`, `2.5E-3` |
| Kommentare | `// ...` und `/* ... */` |
| Präprozessor | Zeilenmarker wie `# 12 "file.cvc"` setzen die Zeilennummer |

### Fehlermeldungen

Der Scanner meldet Fehler mit Zeile und Spalte und macht danach weiter, damit
alle lexikalischen Fehler auf einmal sichtbar sind:

- ungültige Zahlen, z. B. `089`, `12abc`, `0b12`
- Ganzzahlen, die nicht in 32 Bit passen, und zu große Gleitkommazahlen
- unbekannte Zeichen, z. B. `&` oder `_` am Wortanfang
- nicht geschlossene Kommentare (gemeldet wird die Stelle, an der sie beginnen)

## Entscheidungen

- **Schlüsselwörter stehen vor der Regel für Bezeichner.** Flex nimmt den
  längsten Treffer und bei gleicher Länge die erste Regel. Sonst würde `int` als
  Bezeichner erkannt. `integer` bleibt ein Bezeichner, weil der Treffer länger ist.
- **`-` ist immer ein eigenes Token.** Sonst würde `a-1` als `a` und `-1` gelesen.
- **`2147483648` bekommt das eigene Token `NUM_MIN`.** Die Zahl ist nur als
  `-2147483648` gültig, der Scanner sieht das Minus aber getrennt. Der Parser darf
  `NUM_MIN` deshalb nur direkt nach `MINUS` erlauben.
- **Gleitkommazahlen werden als `double` gespeichert**, weil CiviC 64 Bit vorgibt.
- **Blockkommentare nutzen einen eigenen Zustand (`COMMENT`).** So lässt sich
  erkennen, wenn die Datei vor dem `*/` endet.

## Tokens ansehen

Da die Grammatik die neuen Tokens noch nicht verwendet, gibt es die Option
`--tokens` (kurz `-t`). Sie führt nur den Scanner aus und gibt pro Zeile ein
Token mit Position aus. Vom Wurzelverzeichnis des Repositorys aus:

```bash
make -C compiler debug
./build/compiler/civicc --tokens compiler/test/scanner/scanner_tokens.cvc
```

## Tests

```bash
ctest --test-dir build/compiler -R '^milestone1\.' --output-on-failure
```

| Test | Prüft |
|---|---|
| `milestone1.tokens` | alle Tokens, Kommentare, Zahlenformate, Zeilenmarker |
| `milestone1.errors` | Fehlermeldungen und Exit-Status |
| `milestone1.unclosed_comment` | nicht geschlossener Kommentar |

Die Eingaben und erwarteten Ausgaben liegen als `scanner_*.cvc` und
`scanner_*.expected` in `compiler/test/scanner/`.

Zusätzlich lief der Scanner einmalig über die 64 `.cvc`-Dateien aus `tests/public`
und `course`, jeweils nach `cpp`. Der einzige Scannerfehler trat in
`integer_out_of_range.cvc` auf und ist dort beabsichtigt.
`unterminated_comment.cvc` lehnt schon `cpp` ab, deshalb gibt es dafür den
eigenen Test.

## Noch offen

- Der Parser versteht weiterhin nur Zuweisungen. Vollständige Programme folgen
  mit Milestone 4.
- Der Compiler ruft den C-Präprozessor noch nicht selbst auf. Dateien mit
  `#include` müssen vorher durch `cpp` laufen.
