%{


#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include "palm/memory.h"
#include "palm/ctinfo.h"
#include "palm/dbug.h"
#include "palm/str.h"
#include "ccngen/ast.h"
#include "ccngen/enum.h"
#include "global/globals.h"

static node_st *parseresult = NULL;
// c method that generated from flex to get the next token
extern int yylex();
int yyerror(char *errname);
// pointer to the input file
extern FILE *yyin;
void AddLocToNode(node_st *node, void *begin_loc, void *end_loc);


%}

%union {
 char               *id;
 int                 cint;
 //changed that from float to double cause float are 64 bit
 double              cflt;
 enum BinOpType     cbinop;
 node_st             *node;
}

%locations
%token-table   // names of the tokens (yytname) for SPprintTokens

%token BRACKET_L BRACKET_R COMMA SEMICOLON
%token MINUS PLUS STAR SLASH PERCENT LE LT GE GT EQ NE OR AND
%token TRUEVAL FALSEVAL LET

// scanned already, but not used by the grammar yet
%token CURLY_L CURLY_R SQUARE_L SQUARE_R NOT
%token INTTYPE FLOATTYPE BOOLTYPE VOIDTYPE
%token IF ELSE WHILE DO FOR RETURN EXTERN EXPORT
// 2147483648: only valid directly after MINUS, the value is already INT_MIN
%token <cint> NUM_MIN

%token <cint> NUM
%token <cflt> FLOAT
%token <id> ID

%type <node> intval floatval boolval constant expr
%type <node> stmts stmt block assign varlet program
%type <cbinop> binop

%start program

%%

program: stmts
         {
          // added a wrapper  to our old statment only programs inside a synthetic function  so we get : Program → Decls → FunDef → FunBody → Stmts 
          // TODO : make the parser and lexer support the new ast 
           node_st *header = ASTfunheader(NULL, RT_void, STRcpy("_statement_program"));
           node_st *body = ASTfunbody(NULL, NULL, $1);
           node_st *function = ASTfundef(header, body, false);
           parseresult = ASTprogram(ASTdecls(function, NULL));
         }
         ;

stmts: stmt stmts
        {
          $$ = ASTstmts($1, $2);
        }
      | stmt
        {
          $$ = ASTstmts($1, NULL);
        }
        ;

stmt: assign
       {
         $$ = $1;
       }
     | WHILE BRACKET_L expr BRACKET_R block
       {
         $$ = ASTwhile($3, $5);
       }
       ;

// body of a loop: { ... }, { } or a single statement without braces
block: CURLY_L stmts CURLY_R
       {
         $$ = $2;
       }
     | CURLY_L CURLY_R
       {
         $$ = NULL;  // empty block
       }
     | stmt
       {
         $$ = ASTstmts($1, NULL);
       }
       ;

assign: varlet LET expr SEMICOLON
        {
          $$ = ASTassign($1, $3);
        }
        ;

varlet: ID
        {
          $$ = ASTvarlet(NULL, $1);  // NULL: no array indices
          AddLocToNode($$, &@1, &@1);
        }
        ;


expr: constant
      {
        $$ = $1;
      }
    | ID
      {
        $$ = ASTvar(NULL, $1);  // NULL: no array indices
      }
    | BRACKET_L expr[left] binop[type] expr[right] BRACKET_R
      {
        $$ = ASTbinop( $left, $right, $type);
        AddLocToNode($$, &@left, &@right);
      }
    ;

constant: floatval
          {
            $$ = $1;
          }
        | intval
          {
            $$ = $1;
          }
        | boolval
          {
            $$ = $1;
          }
        ;

floatval: FLOAT
           {
             $$ = ASTfloat($1);
           }
         ;

intval: NUM
        {
          $$ = ASTnum($1);
        }
      ;

boolval: TRUEVAL
         {
           $$ = ASTbool(true);
         }
       | FALSEVAL
         {
           $$ = ASTbool(false);
         }
       ;

binop: PLUS      { $$ = BO_add; }
     | MINUS     { $$ = BO_sub; }
     | STAR      { $$ = BO_mul; }
     | SLASH     { $$ = BO_div; }
     | PERCENT   { $$ = BO_mod; }
     | LE        { $$ = BO_le; }
     | LT        { $$ = BO_lt; }
     | GE        { $$ = BO_ge; }
     | GT        { $$ = BO_gt; }
     | EQ        { $$ = BO_eq; }
     | OR        { $$ = BO_or; }
     | AND       { $$ = BO_and; }
     ;

%%

void AddLocToNode(node_st *node, void *begin_loc, void *end_loc)
{
    // Needed because YYLTYPE unpacks later than top-level decl.
    YYLTYPE *loc_b = (YYLTYPE*)begin_loc;
    YYLTYPE *loc_e = (YYLTYPE*)end_loc;
    NODE_BLINE(node) = loc_b->first_line;
    NODE_BCOL(node) = loc_b->first_column;
    NODE_ELINE(node) = loc_e->last_line;
    NODE_ECOL(node) = loc_e->last_column;
}

int yyerror(char *error)
{
  CTI(CTI_ERROR, true, "line %d, col %d\nError parsing source code: %s\n",
            global.line, global.col, error);
  CTIabortOnError();
  return 0;
}

static void OpenInput(void)
{
    yyin = fopen(global.input_file, "r");
    if (yyin == NULL) {
        CTI(CTI_ERROR, true, "Cannot open file '%s'.", global.input_file);
        CTIabortOnError();
    }
}

// Only run the scanner and print one token per line (option --tokens).
// yylex -> flex generate that method to get the next token -> bision genrate yyparse to parse it
void SPprintTokens(void)
{
    int token;

    OpenInput();
    while ((token = yylex()) != 0) {
        printf("%d:%d %s", yylloc.first_line, yylloc.first_column,
               yytname[YYTRANSLATE(token)]);
        switch (token) {
        case ID:
            printf(" %s", yylval.id);
            MEMfree(yylval.id);
            break;
        case NUM:
        case NUM_MIN:
            printf(" %d", yylval.cint);
            break;
        case FLOAT:
            printf(" %.17g", yylval.cflt);
            break;
        default:
            break;
        }
        printf("\n");
    }
    fclose(yyin);
    CTIabortOnError();
}

node_st *SPdoScanParse(node_st *root)
{
    DBUG_ASSERT(root == NULL, "Started parsing with existing syntax tree.");
    (void)root;
    OpenInput();
    yyparse();
    fclose(yyin);
    // the scanner reports its errors and goes on, so stop here if there were any
    CTIabortOnError();
    return parseresult;
}
