/**
 * @file
 *
 * This file contains the code for the Print traversal.
 * The traversal has the uid: PRT
 *
 * It prints the AST as CiviC code again (pretty printing).
 */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "ccngen/ccn.h"
#include "ccngen/ast.h"
#include "ccngen/enum.h"
#include "ccngen/trav.h"
#include "ccngen/trav_data.h"
#include "palm/dbug.h"

// number of spaces per nesting level
#define INDENT_WIDTH 4

/**
 * @fn PRTinit
 * Runs before the traversal: we start at the outermost level.
 */
void PRTinit(void)
{
    DATA_PRT_GET()->indent = 0;
}

/**
 * @fn PRTfini
 * Runs after the traversal: nothing to clean up.
 */
void PRTfini(void)
{
}

/**
 * Prints the spaces at the start of a line, depending on the nesting level.
 */
static void print_indent(void)
{
    printf("%*s", DATA_PRT_GET()->indent * INDENT_WIDTH, "");
}

/**
 * Prints a block in braces, its content is one level deeper.
 * The content is a list of statements or a FunBody.
 * An empty block is NULL. There is no newline after the closing brace,
 * because do { ... } while (...); continues on the same line.
 */
static void print_block(node_st *content)
{
    printf("{\n");
    DATA_PRT_GET()->indent++;
    TRAVopt(content);
    DATA_PRT_GET()->indent--;
    print_indent();
    printf("}");
}

static const char *basic_type_name(enum BasicType type)
{
    switch (type) {
    case BT_bool:
        return "bool";
    case BT_int:
        return "int";
    case BT_float:
        return "float";
    case BT_NULL:
        break;
    }
    DBUG_ASSERT(false, "unknown basic type detected!");
    return "";
}

static const char *ret_type_name(enum RetType type)
{
    switch (type) {
    case RT_void:
        return "void";
    case RT_bool:
        return "bool";
    case RT_int:
        return "int";
    case RT_float:
        return "float";
    case RT_NULL:
        break;
    }
    DBUG_ASSERT(false, "unknown return type detected!");
    return "";
}

/**
 * Prints array sizes or indices in square brackets, nothing for scalars (NULL).
 */
static void print_brackets(node_st *list)
{
    if (list != NULL) {
        printf("[");
        TRAVdo(list);
        printf("]");
    }
}

/**
 * Prints the optional initialiser of a variable and the end of the line.
 */
static void print_init(node_st *init)
{
    if (init != NULL) {
        printf(" = ");
        TRAVdo(init);
    }
    printf(";\n");
}

/**
 * True if the printed expression starts with a minus.
 */
static bool starts_with_minus(node_st *expr)
{
    switch (NODE_TYPE(expr)) {
    case NT_MONOP:
        return MONOP_OP(expr) == MO_neg;
    case NT_NUM:
        return NUM_VAL(expr) < 0;
    case NT_FLOAT:
        return FLOAT_VAL(expr) < 0;
    default:
        return false;
    }
}

node_st *PRTprogram(node_st *node)
{
    if (PROGRAM_COUNTS_VALID(node)) {
        printf("// Arithmetic operators (source): +: %d, -: %d, *: %d, /: %d, %%: %d\n",
               PROGRAM_ADD_COUNT(node), PROGRAM_SUB_COUNT(node),
               PROGRAM_MUL_COUNT(node), PROGRAM_DIV_COUNT(node),
               PROGRAM_MOD_COUNT(node));
    }
    TRAVdecls(node);
    return node;
}

/**
 * @fn PRTdecls
 * Functions are separated from their neighbours by an empty line.
 */
node_st *PRTdecls(node_st *node)
{
    TRAVdecl(node);

    node_st *next = DECLS_NEXT(node);
    if (next != NULL && (NODE_TYPE(DECLS_DECL(node)) == NT_FUNDEF ||
                         NODE_TYPE(DECLS_DECL(next)) == NT_FUNDEF)) {
        printf("\n");
    }

    TRAVnext(node);
    return node;
}

/**
 * @fn PRTfunheader
 * Only the header itself: what follows depends on FunDef or FunDec.
 */
node_st *PRTfunheader(node_st *node)
{
    printf("%s %s(", ret_type_name(FUNHEADER_TYPE(node)), FUNHEADER_NAME(node));
    TRAVparams(node);
    printf(")");
    return node;
}

/**
 * @fn PRTfundef
 * Global and local functions, the latter are indented.
 */
node_st *PRTfundef(node_st *node)
{
    print_indent();
    if (FUNDEF_EXPORT(node)) {
        printf("export ");
    }
    TRAVheader(node);
    printf(" ");
    print_block(FUNDEF_BODY(node));
    printf("\n");
    return node;
}

/**
 * @fn PRTfundec
 */
node_st *PRTfundec(node_st *node)
{
    printf("extern ");
    TRAVheader(node);
    printf(";\n");
    return node;
}

/**
 * @fn PRTglobaldef
 */
node_st *PRTglobaldef(node_st *node)
{
    if (GLOBALDEF_EXPORT(node)) {
        printf("export ");
    }
    printf("%s", basic_type_name(GLOBALDEF_TYPE(node)));
    print_brackets(GLOBALDEF_DIMS(node));
    printf(" %s", GLOBALDEF_NAME(node));
    print_init(GLOBALDEF_INIT(node));
    return node;
}

/**
 * @fn PRTglobaldec
 */
node_st *PRTglobaldec(node_st *node)
{
    printf("extern %s", basic_type_name(GLOBALDEC_TYPE(node)));
    print_brackets(GLOBALDEC_DIMS(node));
    printf(" %s;\n", GLOBALDEC_NAME(node));
    return node;
}

/**
 * @fn PRTparams
 */
node_st *PRTparams(node_st *node)
{
    TRAVparam(node);
    if (PARAMS_NEXT(node) != NULL) {
        printf(", ");
    }
    TRAVnext(node);
    return node;
}

/**
 * @fn PRTparam
 */
node_st *PRTparam(node_st *node)
{
    printf("%s", basic_type_name(PARAM_TYPE(node)));
    print_brackets(PARAM_DIMS(node));
    printf(" %s", PARAM_NAME(node));
    return node;
}

/**
 * @fn PRTids
 */
node_st *PRTids(node_st *node)
{
    printf("%s", IDS_NAME(node));
    if (IDS_NEXT(node) != NULL) {
        printf(", ");
    }
    TRAVnext(node);
    return node;
}

/**
 * @fn PRTfunbody
 * Variables, local functions and statements, separated by empty lines.
 */
node_st *PRTfunbody(node_st *node)
{
    TRAVdecls(node);
    if (FUNBODY_DECLS(node) != NULL &&
        (FUNBODY_FUNDEFS(node) != NULL || FUNBODY_STMTS(node) != NULL)) {
        printf("\n");
    }
    TRAVfundefs(node);
    if (FUNBODY_FUNDEFS(node) != NULL && FUNBODY_STMTS(node) != NULL) {
        printf("\n");
    }
    TRAVstmts(node);
    return node;
}

/**
 * @fn PRTfundefs
 */
node_st *PRTfundefs(node_st *node)
{
    TRAVfundef(node);
    if (FUNDEFS_NEXT(node) != NULL) {
        printf("\n");
    }
    TRAVnext(node);
    return node;
}

/**
 * @fn PRTvardecl
 */
node_st *PRTvardecl(node_st *node)
{
    print_indent();
    printf("%s", basic_type_name(VARDECL_TYPE(node)));
    print_brackets(VARDECL_DIMS(node));
    printf(" %s", VARDECL_NAME(node));
    print_init(VARDECL_INIT(node));
    return node;
}

/**
 * @fn PRTstmts
 */
node_st *PRTstmts(node_st *node)
{
    TRAVstmt(node);
    TRAVnext(node);
    return node;
}

/**
 * @fn PRTassign
 */
node_st *PRTassign(node_st *node)
{
    print_indent();

    if (ASSIGN_LET(node) != NULL) {
        TRAVlet(node);
        printf( " = ");
    }

    TRAVexpr(node);
    printf( ";\n");


    return node;
}

/**
 * @fn PRTproccall
 */
node_st *PRTproccall(node_st *node)
{
    print_indent();
    TRAVcall(node);
    printf(";\n");
    return node;
}

/**
 * @fn PRTifelse
 * Always with braces, so an else cannot move to another if.
 */
node_st *PRTifelse(node_st *node)
{
    print_indent();
    printf("if (");
    TRAVcond(node);
    printf(") ");
    print_block(IFELSE_THEN_BLOCK(node));
    if (IFELSE_ELSE_BLOCK(node) != NULL) {
        printf(" else ");
        print_block(IFELSE_ELSE_BLOCK(node));
    }
    printf("\n");
    return node;
}

/**
 * @fn PRTwhile
 */
node_st *PRTwhile(node_st *node)
{
    print_indent();
    printf("while (");
    TRAVcond(node);
    printf(") ");
    print_block(WHILE_BLOCK(node));
    printf("\n");
    return node;
}

/**
 * @fn PRTdowhile
 */
node_st *PRTdowhile(node_st *node)
{
    print_indent();
    printf("do ");
    print_block(DOWHILE_BLOCK(node));
    printf(" while (");
    TRAVcond(node);
    printf(");\n");
    return node;
}

/**
 * @fn PRTfor
 */
node_st *PRTfor(node_st *node)
{
    print_indent();
    printf("for (int %s = ", FOR_VAR(node));
    TRAVstart_expr(node);
    printf(", ");
    TRAVstop(node);
    if (FOR_STEP(node) != NULL) {
        printf(", ");
        TRAVstep(node);
    }
    printf(") ");
    print_block(FOR_BLOCK(node));
    printf("\n");
    return node;
}

/**
 * @fn PRTreturn
 */
node_st *PRTreturn(node_st *node)
{
    print_indent();
    printf("return");
    if (RETURN_EXPR(node) != NULL) {
        printf(" ");
        TRAVexpr(node);
    }
    printf(";\n");
    return node;
}

/**
 * @fn PRTbinop
 * Always in brackets, this shows how the parser grouped the operators.
 */
node_st *PRTbinop(node_st *node)
{
    char *tmp = NULL;
    printf( "(");

    TRAVleft(node);

    switch (BINOP_OP(node)) {
    case BO_add:
      tmp = "+";
      break;
    case BO_sub:
      tmp = "-";
      break;
    case BO_mul:
      tmp = "*";
      break;
    case BO_div:
      tmp = "/";
      break;
    case BO_mod:
      tmp = "%";
      break;
    case BO_lt:
      tmp = "<";
      break;
    case BO_le:
      tmp = "<=";
      break;
    case BO_gt:
      tmp = ">";
      break;
    case BO_ge:
      tmp = ">=";
      break;
    case BO_eq:
      tmp = "==";
      break;
    case BO_ne:
      tmp = "!=";
      break;
    case BO_or:
      tmp = "||";
      break;
    case BO_and:
      tmp = "&&";
      break;
    case BO_NULL:
      DBUG_ASSERT(false, "unknown binop detected!");
    }

    printf( " %s ", tmp);

    TRAVright(node);

    printf( ")");

    return node;
}

/**
 * @fn PRTmonop
 * A nested minus is printed as -(-x), because --x is hard to read.
 */
node_st *PRTmonop(node_st *node)
{
    bool brackets = MONOP_OP(node) == MO_neg &&
                    starts_with_minus(MONOP_OPERAND(node));

    printf("%s%s", MONOP_OP(node) == MO_neg ? "-" : "!", brackets ? "(" : "");
    TRAVoperand(node);
    printf("%s", brackets ? ")" : "");
    return node;
}

/**
 * @fn PRTcast
 */
node_st *PRTcast(node_st *node)
{
    printf("(%s) ", basic_type_name(CAST_TYPE(node)));
    TRAVexpr(node);
    return node;
}

/**
 * @fn PRTfuncall
 */
node_st *PRTfuncall(node_st *node)
{
    printf("%s(", FUNCALL_NAME(node));
    TRAVarguments(node);
    printf(")");
    return node;
}

/**
 * @fn PRTexprs
 */
node_st *PRTexprs(node_st *node)
{
    TRAVexpr(node);
    if (EXPRS_NEXT(node) != NULL) {
        printf(", ");
    }
    TRAVnext(node);
    return node;
}

/**
 * @fn PRTarrexpr
 */
node_st *PRTarrexpr(node_st *node)
{
    print_brackets(ARREXPR_ELEMS(node));
    return node;
}

/**
 * @fn PRTinits
 */
node_st *PRTinits(node_st *node)
{
    TRAVinit(node);
    if (INITS_NEXT(node) != NULL) {
        printf(", ");
    }
    TRAVnext(node);
    return node;
}

/**
 * @fn PRTvarlet
 */
node_st *PRTvarlet(node_st *node)
{
    printf("%s", VARLET_NAME(node));
    print_brackets(VARLET_INDICES(node));
    return node;
}

/**
 * @fn PRTvar
 */
node_st *PRTvar(node_st *node)
{
    printf( "%s", VAR_NAME(node));
    print_brackets(VAR_INDICES(node));
    return node;
}

/**
 * @fn PRTnum
 */
node_st *PRTnum(node_st *node)
{
    printf("%d", NUM_VAL(node));
    return node;
}

/**
 * @fn PRTfloat
 * Uses as few digits as possible without changing the value: 0.1, 1e-10.
 * 17 digits are always enough for a double.
 */
node_st *PRTfloat(node_st *node)
{
    char buffer[32];
    int digits = 6;

    do {
        snprintf(buffer, sizeof(buffer), "%.*g", digits, FLOAT_VAL(node));
        digits++;
    } while (digits <= 17 && strtod(buffer, NULL) != FLOAT_VAL(node));

    // 3 would be read as an integer
    printf("%s%s", buffer, strpbrk(buffer, ".e") == NULL ? ".0" : "");
    return node;
}

/**
 * @fn PRTbool
 */
node_st *PRTbool(node_st *node)
{
    char *bool_str = BOOL_VAL(node) ? "true" : "false";
    printf("%s", bool_str);
    return node;
}
