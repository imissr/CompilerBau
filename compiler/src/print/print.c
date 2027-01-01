/**
 * @file
 *
 * This file contains the code for the Print traversal.
 * The traversal has the uid: PRT
 *
 *
 */

#include "ccngen/ccn.h"
#include "ccngen/ast.h"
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
 * Prints a block in braces, its statements are one level deeper.
 * An empty block is NULL. There is no newline after the closing brace,
 * because do { ... } while (...); continues on the same line.
 */
static void print_block(node_st *stmts)
{
    printf("{\n");
    DATA_PRT_GET()->indent++;
    TRAVopt(stmts);
    DATA_PRT_GET()->indent--;
    print_indent();
    printf("}");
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
 * @fn PRTbinop
 */
node_st *PRTbinop(node_st *node)
{
    char *tmp = NULL;
    printf( "( ");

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

    printf( ")(%d:%d-%d)", NODE_BLINE(node), NODE_BCOL(node), NODE_ECOL(node));

    return node;
}

/**
 * @fn PRTvarlet
 */
node_st *PRTvarlet(node_st *node)
{
    printf("%s(%d:%d)", VARLET_NAME(node), NODE_BLINE(node), NODE_BCOL(node));
    return node;
}

/**
 * @fn PRTvar
 */
node_st *PRTvar(node_st *node)
{
    printf( "%s", VAR_NAME(node));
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
 */
node_st *PRTfloat(node_st *node)
{
    printf( "%f", FLOAT_VAL(node));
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
