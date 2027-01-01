/**
 * @file
 *
 * This file contains the code for the RenameIdentifiers traversal.
 * The traversal has the uid: RI
 *
 * @brief This module implements a demo traversal of the abstract syntax tree that
 * prefixes any variable found by two underscores. Declarations are renamed as well,
 * so that they still match their uses. Function names stay as they are.
 */

#include "ccngen/ccn.h"
#include "ccngen/ast.h"
#include "palm/str.h"
#include "palm/memory.h"


static char *add_prefix(char *name)
{
    char *prefixed = STRfmt("__%s", name);
    MEMfree(name);
    return prefixed;
}

/**
 * @fn RIvarlet
 */
node_st *RIvarlet(node_st *node)
{
    VARLET_NAME(node) = add_prefix(VARLET_NAME(node));
    TRAVchildren(node);  // the indices can contain variables too
    return node;
}

/**
 * @fn RIvar
 */
node_st *RIvar(node_st *node)
{
    VAR_NAME(node) = add_prefix(VAR_NAME(node));
    TRAVchildren(node);  // the indices can contain variables too
    return node;
}

/**
 * @fn RIvardecl
 */
node_st *RIvardecl(node_st *node)
{
    VARDECL_NAME(node) = add_prefix(VARDECL_NAME(node));
    TRAVchildren(node);
    return node;
}

/**
 * @fn RIglobaldef
 */
node_st *RIglobaldef(node_st *node)
{
    GLOBALDEF_NAME(node) = add_prefix(GLOBALDEF_NAME(node));
    TRAVchildren(node);
    return node;
}

/**
 * @fn RIglobaldec
 */
node_st *RIglobaldec(node_st *node)
{
    GLOBALDEC_NAME(node) = add_prefix(GLOBALDEC_NAME(node));
    TRAVchildren(node);
    return node;
}

/**
 * @fn RIparam
 */
node_st *RIparam(node_st *node)
{
    PARAM_NAME(node) = add_prefix(PARAM_NAME(node));
    TRAVchildren(node);
    return node;
}

/**
 * @fn RIids
 */
node_st *RIids(node_st *node)
{
    IDS_NAME(node) = add_prefix(IDS_NAME(node));
    TRAVchildren(node);
    return node;
}

/**
 * @fn RIfor
 */
node_st *RIfor(node_st *node)
{
    FOR_VAR(node) = add_prefix(FOR_VAR(node));
    TRAVchildren(node);
    return node;
}
