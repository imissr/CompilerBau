# Milestone 3: Visualisation of the Intermediate Representation – TODO

> Extend the existing compiler traversal that prints the intermediate
> representation of a CiviC program to cover the full syntactic range of the
> CiviC language. Ensure suitable indentation and formatting to properly
> illustrate the logical structure of the code.

**Status: printer done for all nodes.** Open: tests with real `.cvc` files and the
round trip, both need the parser of Milestone 4.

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
- [x] Helper functions for the names of `BasicType` and `RetType`

## 1. Fix what exists
- [x] `VarLet`, `Binop`: remove the positions such as `(1:1)`, they are not valid CiviC
- [x] `Var`, `VarLet`: print the indices, `a[i, j]`
- [x] `Float`: `%f` prints `1e-10` as `0.000000`. Use more digits and make sure that
      `3.0` does not become the integer `3`
- [x] `Assign`: indentation

## 2. Expressions
- [x] `Monop`: `-x`, `!b`. Avoid `--x` for a nested minus, e.g. with brackets
- [x] `Cast`: `(int) x`
- [x] `FunCall`: `f(a, b)`
- [x] `Exprs`: comma between the elements, none after the last one

## 3. Statements
- [x] `Return`: with and without an expression
- [x] `ProcCall`: `f(a);`
- [x] `While`
- [x] `DoWhile`: `do { ... } while (...);`
- [x] `IfElse`: print `else` only if there is an else block
- [x] `For`: `for (int i = 0, 10, 2)`, the step is optional

## 4. Declarations and functions
- [x] `VarDecl`: `int x = 5;`, the initialiser is optional
- [x] `GlobalDef`: `export` is optional
- [x] `GlobalDec`: `extern int x;`
- [x] `FunHeader`, `Params`, `Param`: `int f(int a, float b)`
- [x] `FunDec`: `extern` header, then `;`
- [x] `FunDef`: optional `export`, header, body in `{ }`
- [x] `FunBody`: variables, then nested functions, then statements
- [x] Empty line between functions

## 5. Arrays
- [x] `dims` of `VarDecl` and `GlobalDef`: `int[2, 3] a`
- [x] `Ids`, the `dims` of `Param` and `GlobalDec`: `int[n, m] a`
- [x] `ArrExpr`, `Inits`: `[[1, 2], [3, 4]]`

## 6. Watch out
- [x] As soon as `FunDef` is printed, `void _statement_program()` shows up in the
      output. The tests in `operator_counts/` and `strength_reduction/` compare
      the output and have to be adapted
- [x] `RenameIdentifiers` (`compiler/src/demo/`) only renames `Var` and `VarLet`.
      With declarations you get `int x;` but `__x = 5;`. Extend or remove the demo

## 7. Tests – `compiler/test/printer/`
- [x] Own `CMakeLists.txt`, plus `add_subdirectory(printer)` in `compiler/test/CMakeLists.txt`
- [x] `print_ast.c`: builds an AST with every node by hand and prints it, works without
      the parser. Expected output: `print_ast.expected`
- [x] One `.cvc` and one `.expected` file per group (expressions, statements, functions, arrays)
- [x] Round trip: print the program, compile the output again, print it again.
      Both outputs have to be the same. Use `-b SPdoScanParse`, because the names with
      `__` of the demo are not valid in CiviC
- [x] Print the AST right after parsing: `civicc -b SPdoScanParse file.cvc`

## Next
With every new grammar rule of Milestone 4, add a `.cvc` test for it here.
