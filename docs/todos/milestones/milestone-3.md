# Milestone 3: Visualisation of the Intermediate Representation – TODO

> Extend the existing compiler traversal that prints the intermediate
> representation of a CiviC program to cover the full syntactic range of the
> CiviC language. Ensure suitable indentation and formatting to properly
> illustrate the logical structure of the code.

**Status: open.** Goal: the printed program is valid, readable CiviC code.

## Where

| File | What to do |
|---|---|
| `compiler/src/main.ccn` | `traversal Print`: add the nodes and the `travdata` |
| `compiler/src/print/print.c` | one `PRT...` function per node |
| `compiler/src/scanparse/parser.y` | grammar rules, to test with real files (Milestone 4) |
| `compiler/test/` | new folder `printer/` with tests |

**For every node:** add it to `nodes = { ... }`, write the function, rebuild, test.
A node that is not in the list is passed through and its function is never called.

## 0. Preparation
- [x] Get the new test folder structure, it is only on `milestone_1` so far:
      `git merge --ff-only milestone_1`
- [x] Add `travdata { int indent }` to `Print`, plus `PRTinit` and `PRTfini` in `print.c`
- [x] Helper function that prints the indentation of a line
- [x] Helper function for a block: `{`, indent + 1, statements, indent - 1, `}`.
      It has to work for an empty block (`NULL`) too
- [ ] Helper functions for the names of `BasicType` and `RetType`

## 1. Fix what exists
- [ ] `VarLet`, `Binop`: remove the positions such as `(1:1)`, they are not valid CiviC
- [ ] `Var`, `VarLet`: print the indices, `a[i, j]`
- [ ] `Float`: `%f` prints `1e-10` as `0.000000`. Use more digits and make sure that
      `3.0` does not become the integer `3`
- [x] `Assign`: indentation

## 2. Expressions
- [ ] `Monop`: `-x`, `!b`. Avoid `--x` for a nested minus, e.g. with brackets
- [ ] `Cast`: `(int) x`
- [ ] `FunCall`: `f(a, b)`
- [ ] `Exprs`: comma between the elements, none after the last one

## 3. Statements
- [ ] `Return`: with and without an expression
- [ ] `ProcCall`: `f(a);`
- [x] `While`
- [ ] `DoWhile`: `do { ... } while (...);`
- [ ] `IfElse`: print `else` only if there is an else block
- [ ] `For`: `for (int i = 0, 10, 2)`, the step is optional

## 4. Declarations and functions
- [ ] `VarDecl`: `int x = 5;`, the initialiser is optional
- [ ] `GlobalDef`: `export` is optional
- [ ] `GlobalDec`: `extern int x;`
- [ ] `FunHeader`, `Params`, `Param`: `int f(int a, float b)`
- [ ] `FunDec`: `extern` header, then `;`
- [ ] `FunDef`: optional `export`, header, body in `{ }`
- [ ] `FunBody`: variables, then nested functions, then statements
- [ ] Empty line between functions

## 5. Arrays
- [ ] `dims` of `VarDecl` and `GlobalDef`: `int[2, 3] a`
- [ ] `Ids`, the `dims` of `Param` and `GlobalDec`: `int[n, m] a`
- [ ] `ArrExpr`, `Inits`: `[[1, 2], [3, 4]]`

## 6. Watch out
- [ ] As soon as `FunDef` is printed, `void _statement_program()` shows up in the
      output. The tests in `operator_counts/` and `strength_reduction/` compare
      the output and have to be adapted
- [ ] `RenameIdentifiers` (`compiler/src/demo/`) only renames `Var` and `VarLet`.
      With declarations you get `int x;` but `__x = 5;`. Extend or remove the demo

## 7. Tests – `compiler/test/printer/`
- [x] Own `CMakeLists.txt`, plus `add_subdirectory(printer)` in `compiler/test/CMakeLists.txt`
- [ ] One `.cvc` and one `.expected` file per group (expressions, statements, functions, arrays)
- [ ] Round trip: print the program, compile the output again, print it again.
      Both outputs have to be the same
- [ ] Print the AST right after parsing: `civicc -b SPdoScanParse file.cvc`

## Suggested order
The parser only understands assignments so far, so nothing else can be tested with
a real file. Do Milestones 3 and 4 together: grammar rule, print function, test,
next node. Start with `Return` and `While`.
