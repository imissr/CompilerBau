# Milestone 2: Intermediate Representation – TODO

> Refine your intermediate representation (abstract syntax tree) for your CiviC
> compiler reflecting upon the discussions during the labs. Extend it to cover
> the entire language including extensions.

**Status: AST complete, two small steps open.**

## AST – `compiler/src/main.ccn`
- [x] Functions and globals: `FunHeader`, `FunDef`, `FunDec`, `GlobalDef`, `GlobalDec`, `Param`
- [x] Statements: `Assign`, `ProcCall`, `IfElse`, `While`, `DoWhile`, `For`, `Return`
- [x] Expressions: `Binop`, `Monop`, `Cast`, `FunCall`, `Var`, `Num`, `Float`, `Bool`
- [x] Extension 1, nested functions: `FunDefs` inside `FunBody`
- [x] Extensions 2 and 3, arrays: `dims`, `indices`, `Ids`, `ArrExpr`
- [x] Types: `BasicType`, `RetType`

## Comparison with the lab solution – `course/assignments/4/ast.ccn`
- [x] `FunCall` has a `Link decl`, and `Link` includes `FunDef` and `FunDec`
- [x] Checked that no language feature is missing


