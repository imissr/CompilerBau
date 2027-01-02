# Milestone 5: Context Analysis – TODO

> Connect every use of a name (variables in expressions, variables on the left of an
> assignment, function names in calls) with its declaration, according to the scoping
> rules. Report an error if the declaration is missing or exists twice, or if the
> number of arguments is wrong. Report as many errors as possible in one run, then
> stop. Print the symbol tables. Turn the variables of for loops into normal local
> variables.

**Status: open.** Goal: every `Var`, `VarLet` and `FunCall` knows its declaration, so
later milestones never have to search for a name again.

**Not part of this milestone:** types. `int x = true;` or a wrong `return` is checked in
Milestone 7.

## Where

| File | What to do |
|---|---|
| `compiler/src/main.ccn` | symbol table nodes, new traversals, links in `Var`, `VarLet`, `FunCall` |
| `compiler/src/analysis/` | new: the code of the traversals, e.g. `context_analysis.c` |
| `compiler/CMakeLists.txt` | add every new `.c` file |
| `compiler/src/print/print.c` | print the symbol tables and the scope of a variable |
| `compiler/test/context/` | new: tests, plus `add_subdirectory(context)` in `compiler/test/CMakeLists.txt` |
| `docs/reference/civic-language.pdf` | rules: sections 2, 3, 5 and 7 (figure 5) |
| `course/milestones/milestones.pdf` | the task, pages 2-4 |

**Warm-up on paper:** Assignment 6.1 (`course/assignments/`): arrows from every variable
to its declaration, one symbol table per scope, scope distances. The compiler has to do
exactly this.

## 0. Our design

The table
- Every scope gets its own symbol table. There is one for the whole program and one for each function.
- Each table points to the table of the scope around it. The global table has no parent.
- Each table knows its level. Global is 0 and every nested function is one higher.
- Variables and functions go into the same table like in the lecture.
- Parameters and local variables also share that table. This is why `void f(int a) { int a; }` is an error.
- A simple list is enough for the entries. We can switch to a hash table later if it gets slow.

What an entry stores
- The name as it is written in the program.
- The kind. It says if the entry is a variable or a function.
- The type. Variables and functions share the enum `Type`. Only a function can be void.
- The level of the table it belongs to.
- The offset. We only count variables here so that functions leave no gaps.
- The number of array dimensions. It is 0 for a normal variable.
- The number of parameters. Only functions need it.
- A link to the declaration in the tree.
- The next entry in the list.

How we use it
- Store puts a new entry into the current table. If the same name with the same kind is already there we report an error.
- Lookup starts in the current table and then goes from parent to parent. If nothing is found we report an error.
- Both compare the name and the kind. That way `int f;` and `void f() { }` can live side by side.
- `Var` and `VarLet` and `FunCall` link straight to their entry. This replaces the old `decl` link.
- The distance from the lecture is not saved. It is the current level minus the level of the entry.

Changes in `main.ccn`
- [x] Add the nodes `SymbolTable` and `Entry` to `main.ccn`
- [x] Give `Program` and `FunDef` a symbol table as a child
- [x] Change the links in `Var` and `VarLet` and `FunCall`

## 1. Functions
The order does not matter: a function can be called above its definition. So **first**
enter all functions of a scope, **then** go into the bodies.
- [ ] Enter all `FunDef` and `FunDec` of the global scope
- [ ] Enter the local functions of a `FunBody` before its variables are visited:
      `int b = g(); int g() { ... }` is valid
- [ ] `FunCall`: search from the inside to the outside, set the link to the entry
- [ ] A local function may have the same name as an outer one, the inner one wins
- [ ] A local function is not visible outside of its parent function (figure 5)
- [ ] Number of arguments = number of parameters

## 2. Variables
Here the order matters, but not for globals that are used inside of functions.
- [ ] Enter all global variables before the function bodies are visited:
      `void f() { x = 1; } int x;` is valid
- [ ] Initialiser of a global variable: only the globals **above** are visible,
      `int a = b; int b = 1;` is an error
- [ ] `Param` and `VarDecl`: enter them in the table of the function
- [ ] `VarDecl`: visit initialiser and array sizes **first**, then enter the name.
      `int x = x;` means the outer `x`
- [ ] `Ids`: `n` and `m` in `int[n, m] a` are new `int` variables, for `Param` and for
      `GlobalDec`
- [ ] `Var` and `VarLet`: search from the inside to the outside, set the link. Visit the
      array indices too
- [ ] Local functions see the variables and parameters of the functions around them

## 3. For loops
- [ ] The variable is only visible in the body: `i = 1;` after the loop is an error
- [ ] Start, stop and step are evaluated before the loop, so an `i` in them is an
      **outer** `i`. The reference compiler accepts `for (int i = i, 3)` even without an
      outer `i`, the manual does not allow that
- [ ] Nested loops with the same variable are valid, the inner one wins
- [ ] Assigning to the variable inside of the loop is an error
- [ ] Create a local variable in the innermost function for every loop and remove the
      declaration from `For`. Rename it, because the name can exist several times. Users
      cannot write names that start with `_`, so for example `_i_1` is always free

## 4. Errors
- [ ] Not declared: variable, function
- [ ] Declared twice in the same scope: globals (also `extern int a; int a;`), functions
      (also with different parameters), parameters, local variables. A parameter and a
      local variable are in the **same** scope: `void f(int a) { int a; }` is an error
- [ ] Also for array sizes: `f(int[a] a)`, `f(int n, int[n] a)`, `f(int[n] a, int[n] b)`
- [ ] Wrong number of arguments, with the expected and the actual number
- [ ] Assignment to a loop variable
- [ ] Position and name in every message, same style as the parser:
      `line 3, col 5: variable 'x' is not declared`. Use `NODE_BLINE` and `NODE_BCOL`
- [ ] Report all errors in one run: use `CTI(CTI_ERROR, ...)` and go on, call
      `CTIabortOnError()` only at the end. The link stays `NULL` after an error, so the
      rest of the analysis must not crash on it

## 5. Printing
- [ ] Print the symbol table as a comment at the start of the function (and of the
      program for the globals): name, type, level
- [ ] Show which declaration a name belongs to, for example with the level: `x` of level 1
      and `x` of level 0 must look different
- [ ] Printing at `-b SPdoScanParse` still has to work, there are no tables yet

## 6. What breaks in the existing code
- [ ] Where in `main.ccn`: right after `SPdoScanParse`, before the demo and the optimisations
- [ ] `RenameIdentifiers` (`compiler/src/demo/`): remove the demo, otherwise the names in
      the tree and in the symbol tables differ. This changes the expected output in
      `operator_counts/` and `strength_reduction/`
- [ ] The programs in `operator_counts/` and `strength_reduction/` use variables without a
      declaration and will be rejected. Declare them
- [ ] The optimisations copy `Var` nodes with `CCNcopy`: check that the copies keep the link
- [ ] `print_ast.c` builds its tree by hand, without tables. It must still print

## 7. Tests
- [ ] Every valid and invalid example in this file as a small test
- [ ] Accepted: everything in `tests/public/*/check_success/`, most important
      `arrays/check_success/scopes.cvc`
- [ ] Accepted: `functional/`, `combined_*/` and the programs of Assignment 1 (after `cpp`)
- [ ] Rejected: `basic/check_error/undefined_var`, `arrays/check_error/shadowed_dimension`
- [ ] One program with several errors: all of them are reported
- [ ] Compare unclear cases with the reference compiler:
      `vendor/civic-toolchain-linux-static/civicc -o /dev/null file.cvc`

Still accepted until Milestone 7: `invalid_return_type`, `invalid_return_voidfunc`,
`invalid_init`.

## Suggested order
1. Assignment 6.1 on paper, then the design (section 0).
2. Global variables and simple functions, without local functions and for loops.
3. Error messages and printing. Then you can see what the tables contain.
4. Local functions.
5. For loops last, they change the tree.
