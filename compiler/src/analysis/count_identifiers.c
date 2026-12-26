#include "ccngen/ccn.h"
#include "ccngen/ast.h"
#include "ccngen/trav.h"
#include "ccngen/trav_data.h"
#include "palm/memory.h"
#include "stdio.h"
#include "palm/str.h" // for STRcpy

void CIinit(void) {
    // creat a hashtable where we can store names and their counters
    // Data_ci_get data structure of the running traversal data -> id 
    // HTnew_String creates a new hash table with the specified size (64 in this case) 
    // short wrapper provided by coconut to create a new hash table for storing identifiers and their counters.
    DATA_CI_GET()->ids = HTnew_String(64);

}

// CountName is a function that takes a variable name as input and updates its count in the hash table.
static void CountName( char *name){
    htable_stptr ids = DATA_CI_GET()->ids;
    int *count = HTlookup(ids, name);
    if(count == NULL){
        // first occurrence: MEMmalloc wrapper provided by coconut to allocate memory.
        count = MEMmalloc(sizeof(int));
        *count = 1;
        HTinsert(ids, STRcpy(name), count);
    } else {
        (*count)++;
    }
}

// free the memory! 
void CIfini(void)
{
    htable_st *ids = DATA_CI_GET()->ids;

    for (htable_iter_st *it = HTiterate(ids); it != NULL; it = HTiterateNext(it)) {
        MEMfree(HTiterKey(it));
        MEMfree(HTiterValue(it));
    }
    HTdelete(ids);
}



node_st *CIprogram(node_st *node) {
    // traverse the childern (which run functions below for every identifier)
    TRAVchildren(node);

    printf("// Identifiers and their counts:");
    htable_stptr ids = DATA_CI_GET()->ids;



    for(htable_iter_st *iterator = HTiterate(ids); iterator != NULL; iterator = HTiterateNext(iterator)) {
      
        printf(" %s: %d ", (char *)HTiterKey(iterator), *(int *)HTiterValue(iterator));

        
    }
    printf("\n");
    return node;

}

// Var: Id or Id [ Expr, ... ] -> the indices can contain identifiers too
node_st *CIvar(node_st *node) {
    // VAR_NAME(node) is a macro that retrieves the name of the variable from the node structure.
    CountName(VAR_NAME(node));
    TRAVchildren(node);
    return node;
}

// VarLet: left hand side of an assignment, the indices can contain identifiers too
node_st *CIvarlet(node_st *node) {
    // VARLET_NAME(node) is a macro that retrieves the name of the variable from the node structure.
    CountName(VARLET_NAME(node));
    TRAVchildren(node);
    return node;
}

// function name of a definition / extern declaration, then the parameters
node_st *CIfunheader(node_st *node) {
    CountName(FUNHEADER_NAME(node));
    TRAVchildren(node);
    return node;
}

// global variable definition, dims and initialiser can contain identifiers
node_st *CIglobaldef(node_st *node) {
    CountName(GLOBALDEF_NAME(node));
    TRAVchildren(node);
    return node;
}

// extern global variable declaration, dims are Ids
node_st *CIglobaldec(node_st *node) {
    CountName(GLOBALDEC_NAME(node));
    TRAVchildren(node);
    return node;
}

// function parameter, dims are Ids
node_st *CIparam(node_st *node) {
    CountName(PARAM_NAME(node));
    TRAVchildren(node);
    return node;
}

// array dimension identifiers ( int[n, m] a ), one node per identifier
node_st *CIids(node_st *node) {
    CountName(IDS_NAME(node));
    TRAVchildren(node);
    return node;
}

// local variable declaration, dims and initialiser can contain identifiers
node_st *CIvardecl(node_st *node) {
    CountName(VARDECL_NAME(node));
    TRAVchildren(node);
    return node;
}

// for ( int i = ... ) -> induction variable, then start/stop/step and block
node_st *CIfor(node_st *node) {
    CountName(FOR_VAR(node));
    TRAVchildren(node);
    return node;
}

// function call, the arguments can contain identifiers
node_st *CIfuncall(node_st *node) {
    CountName(FUNCALL_NAME(node));
    TRAVchildren(node);
    return node;
}
