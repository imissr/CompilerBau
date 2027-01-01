/*
 * Builds an AST by hand and prints it. It contains every node and every optional
 * child with and without a value. The parser cannot create most of them yet.
 * The output is compared with print_ast.expected.
 */

#include <limits.h>
#include <stdbool.h>
#include <stddef.h>

#include "ccngen/ast.h"
#include "ccngen/enum.h"
#include "ccngen/trav.h"
#include "ccngen/ccn.h"
#include "palm/str.h"

// Normally in main.c, the CoCoNut runtime needs it.
void BreakpointHandler(node_st *root)
{
    (void)root;
}

/* ---- short names ---- */
static node_st *num(int val) { return ASTnum(val); }
static node_st *var(char *name) { return ASTvar(NULL, STRcpy(name)); }
static node_st *bin(node_st *l, enum BinOpType op, node_st *r) { return ASTbinop(l, r, op); }
static node_st *neg(node_st *expr) { return ASTmonop(expr, MO_neg); }
static node_st *expr2(node_st *a, node_st *b) { return ASTexprs(a, ASTexprs(b, NULL)); }
static node_st *init2(node_st *a, node_st *b) { return ASTarrexpr(ASTinits(a, ASTinits(b, NULL))); }
static node_st *ids2(char *a, char *b) { return ASTids(ASTids(NULL, STRcpy(b)), STRcpy(a)); }
static node_st *call(char *name, node_st *args) { return ASTfuncall(args, STRcpy(name)); }
static node_st *set(char *name, node_st *expr) { return ASTassign(ASTvarlet(NULL, STRcpy(name)), expr); }
static node_st *header(enum RetType type, char *name, node_st *params)
{
    return ASTfunheader(params, type, STRcpy(name));
}

/* ---- lists: new elements are added at the end ---- */
static node_st *stmts(size_t count, node_st **elems)
{
    node_st *list = NULL;
    while (count > 0) {
        list = ASTstmts(elems[--count], list);
    }
    return list;
}
static node_st *vardecls(size_t count, node_st **elems)
{
    node_st *list = NULL;
    while (count > 0) {
        list = ASTvardecls(elems[--count], list);
    }
    return list;
}
static node_st *decls(size_t count, node_st **elems)
{
    node_st *list = NULL;
    while (count > 0) {
        list = ASTdecls(elems[--count], list);
    }
    return list;
}
#define LIST(fun, ...) \
    fun(sizeof((node_st *[]){__VA_ARGS__}) / sizeof(node_st *), (node_st *[]){__VA_ARGS__})

static node_st *expressions(void)
{
    node_st *vars = LIST(vardecls,
        ASTvardecl(NULL, num(5), BT_int, STRcpy("i")),
        ASTvardecl(NULL, ASTfloat(3.0), BT_float, STRcpy("f")),
        ASTvardecl(NULL, NULL, BT_bool, STRcpy("b")));
    node_st *body = LIST(stmts,
        set("i", bin(num(1), BO_add, bin(num(2), BO_mul, num(3)))),
        set("i", bin(bin(var("i"), BO_sub, num(1)), BO_sub, num(-2))),
        set("i", bin(bin(var("i"), BO_div, num(2)), BO_mod, num(7))),
        set("i", neg(var("i"))),
        set("i", neg(neg(var("i")))),
        set("i", neg(num(-5))),
        set("i", neg(bin(var("i"), BO_add, num(1)))),
        set("i", num(INT_MIN)),
        set("b", ASTmonop(ASTmonop(var("b"), MO_not), MO_not)),
        set("b", bin(bin(var("i"), BO_lt, num(1)), BO_or, bin(var("i"), BO_ge, num(2)))),
        set("b", bin(bin(var("i"), BO_le, num(1)), BO_and, bin(var("i"), BO_gt, num(2)))),
        set("b", bin(bin(var("i"), BO_eq, num(1)), BO_ne, ASTbool(false))),
        set("i", ASTcast(bin(var("f"), BO_add, ASTfloat(0.1)), BT_int)),
        set("b", ASTcast(num(1), BT_bool)),
        set("f", ASTcast(var("i"), BT_float)),
        set("f", ASTfloat(1e-10)),
        set("f", ASTfloat(1e20)),
        set("f", ASTfloat(123456789.0)),
        set("f", ASTfloat(1.0 / 3.0)),
        set("f", neg(ASTfloat(-2.5))),
        set("i", call("add", expr2(num(1), call("zero", NULL)))));
    return ASTfundef(header(RT_void, "expressions", NULL), ASTfunbody(vars, NULL, body), false);
}

static node_st *statements(void)
{
    node_st *inner_if = ASTifelse(ASTbool(true), ASTstmts(set("i", num(1)), NULL), NULL);
    node_st *body = LIST(stmts,
        ASTifelse(bin(var("i"), BO_eq, num(0)), ASTstmts(inner_if, NULL),
                  ASTstmts(set("i", num(2)), NULL)),
        ASTifelse(ASTbool(true), NULL, NULL),
        ASTwhile(ASTbool(false), NULL),
        ASTdowhile(ASTstmts(set("i", num(3)), NULL), ASTbool(false)),
        ASTdowhile(NULL, ASTbool(false)),
        ASTfor(num(0), num(10), NULL,
               ASTstmts(ASTfor(var("j"), num(0), num(-1),
                               ASTstmts(ASTproccall(call("zero", NULL)), NULL), STRcpy("k")), NULL),
               STRcpy("j")),
        ASTproccall(call("add", expr2(var("i"), num(1)))),
        ASTreturn(NULL));
    return ASTfundef(header(RT_void, "statements", ASTparams(ASTparam(NULL, BT_int, STRcpy("i")), NULL)),
                     ASTfunbody(NULL, NULL, body), false);
}

static node_st *arrays(void)
{
    node_st *params = ASTparams(ASTparam(ids2("n", "m"), BT_float, STRcpy("a")),
                                ASTparams(ASTparam(NULL, BT_bool, STRcpy("b")), NULL));
    node_st *vars = LIST(vardecls,
        ASTvardecl(expr2(num(2), bin(var("n"), BO_add, num(1))), NULL, BT_int, STRcpy("x")),
        ASTvardecl(expr2(num(2), num(2)), init2(init2(num(1), num(2)), init2(num(3), num(4))),
                   BT_int, STRcpy("y")),
        ASTvardecl(ASTexprs(num(3), NULL), num(7), BT_int, STRcpy("z")));
    node_st *body = LIST(stmts,
        ASTassign(ASTvarlet(expr2(num(0), var("m")), STRcpy("x")),
                  ASTvar(ASTexprs(ASTvar(ASTexprs(num(1), NULL), STRcpy("z")), NULL), STRcpy("z"))),
        ASTreturn(ASTvar(expr2(num(0), num(0)), STRcpy("a"))));
    return ASTfundef(header(RT_float, "arrays", params), ASTfunbody(vars, NULL, body), true);
}

static node_st *nested(void)
{
    node_st *innermost = ASTfundef(header(RT_void, "innermost", NULL), ASTfunbody(NULL, NULL, NULL), false);
    node_st *first = ASTfundef(header(RT_bool, "first", NULL),
                               ASTfunbody(NULL, ASTfundefs(innermost, NULL),
                                          ASTstmts(ASTreturn(ASTbool(true)), NULL)), false);
    node_st *second = ASTfundef(header(RT_void, "second", NULL), ASTfunbody(NULL, NULL, NULL), false);
    node_st *vars = ASTvardecls(ASTvardecl(NULL, NULL, BT_int, STRcpy("x")), NULL);
    return ASTfundef(header(RT_int, "main", NULL),
                     ASTfunbody(vars, ASTfundefs(first, ASTfundefs(second, NULL)),
                                ASTstmts(ASTreturn(num(0)), NULL)), true);
}

int main(void)
{
    node_st *add_params = ASTparams(ASTparam(NULL, BT_int, STRcpy("a")),
                                    ASTparams(ASTparam(NULL, BT_int, STRcpy("b")), NULL));
    node_st *program = ASTprogram(LIST(decls,
        ASTfundec(header(RT_int, "add", add_params)),
        ASTfundec(header(RT_int, "zero", NULL)),
        ASTglobaldec(NULL, BT_int, STRcpy("ext")),
        ASTglobaldec(ids2("rows", "cols"), BT_float, STRcpy("matrix")),
        ASTglobaldef(NULL, NULL, BT_bool, STRcpy("flag"), false),
        ASTglobaldef(NULL, num(42), BT_int, STRcpy("answer"), true),
        ASTglobaldef(ASTexprs(num(2), NULL), init2(num(1), num(2)), BT_int, STRcpy("vec"), true),
        expressions(),
        statements(),
        arrays(),
        nested()));

    TRAVstart(program, TRAV_PRT);
    CCNfree(program);
    return 0;
}
