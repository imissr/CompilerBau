# Milestone 4: Syntactic Analysis (Parser) – TODO

> Extend the yacc-based parser to cover the full syntactic range of CiviC. It
> creates the AST of Milestone 2 if the program is well-formed, otherwise it
> reports a meaningful error that points to the source code. The grammar must be
> free of shift/reduce and reduce/reduce conflicts and accept exactly the
> language of the specification.

**Status: open.** Goal: every valid CiviC program is parsed, everything else is rejected.

## Where

| File | What to do |
|---|---|
| `compiler/src/scanparse/parser.y` | the grammar rules, builds the AST with `AST...()` |
| `compiler/src/print/print.c` | print function for each new node (Milestone 3) |
| `compiler/src/main.ccn` | add the node to `nodes` of `Print` |
| `compiler/test/printer/` | one `.cvc` and one `.expected` file per feature |
| `docs/reference/civic-language.pdf` | the grammar: figures 1-4, arrays in figure 7 |

**For every feature:** grammar rule, print function, test. Tick the item in
`milestone-3.md` as well.

## 0. Done so far
- [x] Assignments and simple expressions (operators only inside brackets)
- [x] `While`
- [x] `block`: `{ ... }`, `{ }` or a single statement, reusable for `if`, `do` and `for`
- [x] Test that reads a `.cvc` file, prints it and compares the output

## 1. Expressions
- [ ] Operators without brackets: `a + b * c`. Precedence and associativity as in C,
      with `%left` / `%right`, from weak to strong:
      `||`, `&&`, `== !=`, `< <= > >=`, `+ -`, `* / %`, unary `- !` and casts
- [ ] `!=`: the rule `binop` has no `NE` yet
- [ ] Brackets around any expression: `(a)`
- [ ] `Monop`: `-x`, `!b`
- [ ] `NUM_MIN` (2147483648): only valid directly after a unary minus
- [ ] `Cast`: `(int) x`
- [ ] `Exprs` and `FunCall`: `f()`, `f(a, b)`

## 2. Statements
- [ ] `ProcCall`: `f(a);`
- [ ] `Return`: with and without an expression
- [ ] `DoWhile`: `do block while (expr);`
- [ ] `IfElse`: the `else` belongs to the innermost `if`. Solve this shift/reduce
      conflict with `%prec`
- [ ] `For`: `for (int i = 0, 10, 2)`, the step is optional, only `int` is allowed

## 3. Declarations and functions
- [ ] Types: `BasicType` and `RetType` (with `void`)
- [ ] `VarDecl`: `int x = 5;`, the initialiser is optional
- [ ] `FunHeader`, `Params`, `Param`: `int f(int a, float b)`
- [ ] `FunBody`: variables, then local functions, then statements, all optional.
      Conflict risk: `int x;` and `int f() { }` start with the same tokens
- [ ] `FunDef`: with and without `export`
- [ ] `FunDec`: `extern void f(int a);`
- [ ] `GlobalDef`: `export` and initialiser are optional
- [ ] `GlobalDec`: `extern int x;`
- [ ] `Program`: one or more declarations, an empty file is an error

## 4. Arrays (figure 7)
- [ ] `VarDecl` and `GlobalDef`: `int[2, n + 1] a`, sizes are expressions
- [ ] `Param` and `GlobalDec`: `int[n, m] a`, sizes are identifiers
- [ ] `Var` and `VarLet` with indices: `a[i, j]`
- [ ] `ArrExpr`: `[[1, 2], [3, 4]]`, only as initialiser of an array.
      `1 + [0]` is a syntax error

## 5. Remove the old statement-only programs
- [ ] Remove the wrapper `_statement_program`: `a = 1;` outside of a function is a
      syntax error in CiviC
- [ ] Put the test files in `operator_counts/`, `strength_reduction/`, `parser/` and
      `printer/` inside a function and adapt the expected output
- [ ] `RenameIdentifiers` (`compiler/src/demo/`) only renames `Var` and `VarLet`, so
      declarations and uses no longer match. Extend or remove the demo
- [ ] `assignment4.parser_compatibility` tests statement-only programs and its script
      is missing. Remove the test or replace it

## 6. Errors and positions
- [ ] Better messages with `%define parse.error verbose`:
      `unexpected ';', expecting ')'` instead of only `syntax error`
- [ ] Readable token names: `%token SEMICOLON ";"`. This changes the output of
      `--tokens` and the `.expected` files in `scanner/`
- [ ] Line and column in the message point to the wrong token itself
- [ ] `AddLocToNode` for all nodes, the context analysis needs the positions

## 7. Tests
- [ ] `bison` reports no conflicts. Set `-Werror=conflicts-sr,conflicts-rr` so that
      the build fails if there are any
- [ ] All files in `tests/public/*/check_success/` are parsed (27 files)
- [ ] Also all files in `functional/` and `combined_*/`
- [ ] Rejected with a syntax error, in `tests/public/basic/check_error/`: `empty`,
      `export_extern_fun`, `global_statement`, `invalid_for_loop_type`,
      `invalid_statements`
- [ ] The scanner still rejects `integer_out_of_range` and `unterminated_comment`
- [ ] Round trip: print a program, parse the output again, print it again. Both
      outputs have to be the same

Not part of this milestone, but of the later checks: `undefined_var`,
`invalid_return_type`, `invalid_return_voidfunc`, `invalid_init`,
`shadowed_dimension`. The parser accepts these files. So the test groups `basic` and
`arrays` cannot pass completely yet.

## Suggested order
1. Expressions, then statements. Both can be tested with the statement-only programs.
2. Functions and declarations, and remove the wrapper at the same time.
3. Arrays.
4. Error messages and the public tests.

Check for conflicts after every new rule, then you know which rule caused them.
