# Assignment 4.2 – AST Definition TODO

Extend `compiler/src/main.ccn` to cover the full CiviC language.
Submit: `main.ccn` + `ast.png` — **due Friday, November 27, 2026**.

Reference: `docs/reference/civic-language.pdf` (Fig. 1–7).

## Required – core language

### Enum
- [x] Type enum: `void`, `bool`, `int`, `float`

### Top level (Fig. 1)
- [x] `Program` holds a list of **declarations** (currently holds `Stmts`)
- [x] Declaration list node
- [x] Function definition: return type, name, params, body, `export` flag
- [x] Function declaration (`extern`): return type, name, params, no body
- [x] Global definition: type, name, optional init expr, `export` flag
- [x] Global declaration (`extern`): type, name
- [x] Parameter list
- [x] Parameter: type, name

### Function body (Fig. 2)
- [x] Function body: local var-decls, then statements (both may be empty)
- [x] Local var-decl list
- [x] Local var-decl: type, name, optional init expr

### Statements (Fig. 2)
- [x] Assignment (`Assign`)
- [x] Procedure call `foo(a, b);`
- [x] `if`: condition, then-block, optional else-block
- [x] `while`: condition, block
- [x] `do … while`: block, condition
- [x] `for`: induction var name, start, stop, optional step, block
- [x] `return`: optional expression

### Expressions (Fig. 3)
- [x] `Binop`, `Var`, `Num`, `Float`, `Bool`
- [x] Unary op node (`MonOpType` enum exists, no node uses it)
- [x] Cast `(int) e`: target type + expression
- [x] Function call `foo(a, b)`: name + argument list
- [x] Argument (expression) list

### Nodesets
- [x] Add all new statement nodes to `Stmt`, all new expression nodes to `Expr`
- [x] Rework `Link`: should cover what a variable can refer to
      (param, local var-decl, global def/dec, for-loop variable)

## Extensions (after the core)

### Ext. 1 – Nested functions (Fig. 4)
- [x] Function body gets a list of local function definitions

### Ext. 2 – Arrays (Fig. 6)
- [x] Array dimensions (identifiers) on global declarations and parameters
- [x] Array dimensions (expressions) on global definitions and local var-decls
- [x] Array literal initialiser `[e1, e2, …]`
- [x] Index expression on `Var` (read) and on `VarLet` (assignment target)

### Ext. 3 – Multi-dimensional arrays (Fig. 7)
- [x] Every dimension/index from Ext. 2 becomes a list; array literals can nest

## Cleanup
- [ ] Decide on `Program` attributes `add_count … counts_valid`
      (assignment-2 leftovers; still used by `CountOperators`)
- [ ] Update/stub `scanparse/parser.y` and traversals that break when `Program` changes

## Generate ast.png
- [x] `cmake --build build/compiler` (regenerates `ccngen/ast.dot`)
- [x] `cmake --build build/compiler --target dot` → `build/compiler/ast.png`
