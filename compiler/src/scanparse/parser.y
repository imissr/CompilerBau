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
 enum BasicType      cbasictype;
 node_st             *node;
}

%locations
%token-table   // names of the tokens (yytname) for SPprintTokens

%token BRACKET_L BRACKET_R COMMA SEMICOLON
%token MINUS PLUS STAR SLASH PERCENT LE LT GE GT EQ NE OR AND
%token TRUEVAL FALSEVAL LET

%token CURLY_L CURLY_R NOT WHILE IF ELSE DO FOR RETURN
%token INTTYPE FLOATTYPE BOOLTYPE

// scanned already, but not used by the grammar yet
%token SQUARE_L SQUARE_R VOIDTYPE
%token EXTERN EXPORT
// 2147483648: only valid directly after MINUS, the value is already INT_MIN
%token <cint> NUM_MIN

%token <cint> NUM
%token <cflt> FLOAT
%token <id> ID

%type <node> intval floatval boolval constant expr
%type <node> stmts stmt block assign varlet program
%type <node> arguments exprs funcall step
%type <cbasictype> basictype

// Precedence and associativity as in C: every line is stronger than the one above.
// %left: a - b - c is (a - b) - c
%left OR
%left AND
%left EQ NE
%left LT LE GT GE
%left PLUS MINUS
%left STAR SLASH PERCENT
%right UNARY   // no real token, only the level for the unary and ! and for casts

// if (a) if (b) x = 1; else x = 2;   ELSE is stronger than THEN, so the parser takes
// the else for the inner if instead of finishing that if without an else
// nonassoc = non-associative
%nonassoc THEN   // no real token, only the level for an if without else
%nonassoc ELSE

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
     | funcall SEMICOLON
       {
         $$ = ASTproccall($1);  // the result of the call is not used
         AddLocToNode($$, &@$, &@$);
       }
     | IF BRACKET_L expr BRACKET_R block %prec THEN
       {
         $$ = ASTifelse($3, $5, NULL);  // NULL: no else
         AddLocToNode($$, &@$, &@$);
       }
     | IF BRACKET_L expr BRACKET_R block ELSE block
       {
         $$ = ASTifelse($3, $5, $7);
         AddLocToNode($$, &@$, &@$);
       }
     | WHILE BRACKET_L expr BRACKET_R block
       {
         $$ = ASTwhile($3, $5);
         AddLocToNode($$, &@$, &@$);
       }
     | DO block WHILE BRACKET_L expr BRACKET_R SEMICOLON
       {
         $$ = ASTdowhile($2, $5);
         AddLocToNode($$, &@$, &@$);
       }
     | FOR BRACKET_L INTTYPE ID LET expr COMMA expr step BRACKET_R block
       {
         $$ = ASTfor($6, $8, $9, $11, $4);  // start, stop, step, block, variable
         AddLocToNode($$, &@$, &@$);
       }
     | RETURN SEMICOLON
       {
         $$ = ASTreturn(NULL);
         AddLocToNode($$, &@$, &@$);
       }
     | RETURN expr SEMICOLON
       {
         $$ = ASTreturn($2);
         AddLocToNode($$, &@$, &@$);
       }
       ;

// optional step of a for loop: the ", 2" in for (int i = 0, 10, 2)
step: %empty
      {
        $$ = NULL;
      }
    | COMMA expr
      {
        $$ = $2;
      }
    ;

// body of a loop or an if: { ... }, { } or a single statement without braces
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
          AddLocToNode($$, &@$, &@$);
        }
        ;

varlet: ID
        {
          $$ = ASTvarlet(NULL, $1);  // NULL: no array indices
          AddLocToNode($$, &@1, &@1);
        }
        ;


// bison resolves the grouping with the precedence list above. The operators have to
// stand directly in these rules, in a separate rule they would have no precedence.
expr: constant
      {
        $$ = $1;
      }
    | ID
      {
        $$ = ASTvar(NULL, $1);  // NULL: no array indices
        AddLocToNode($$, &@$, &@$);
      }
    | funcall
      {
        $$ = $1;
      }
    | BRACKET_L expr BRACKET_R
      {
        $$ = $2;  // the brackets are not needed in the tree it shows the grouping itself
      }
      //%prec = give a rank for the else if !!
    | BRACKET_L basictype BRACKET_R expr %prec UNARY
      {
        $$ = ASTcast($4, $2);
        AddLocToNode($$, &@$, &@$);
      }
    | MINUS expr %prec UNARY
      {
        $$ = ASTmonop($2, MO_neg);
        AddLocToNode($$, &@$, &@$);
      }
    | MINUS NUM_MIN
      {
        $$ = ASTnum($2);  // -2147483648, the value is negative already
        AddLocToNode($$, &@$, &@$);
      }
    | NOT expr %prec UNARY
      {
        $$ = ASTmonop($2, MO_not);
        AddLocToNode($$, &@$, &@$);
      }
    | expr OR expr
      {
        $$ = ASTbinop($1, $3, BO_or);
        AddLocToNode($$, &@$, &@$);
      }
    | expr AND expr
      {
        $$ = ASTbinop($1, $3, BO_and);
        AddLocToNode($$, &@$, &@$);
      }
    | expr EQ expr
      {
        $$ = ASTbinop($1, $3, BO_eq);
        AddLocToNode($$, &@$, &@$);
      }
    | expr NE expr
      {
        $$ = ASTbinop($1, $3, BO_ne);
        AddLocToNode($$, &@$, &@$);
      }
    | expr LT expr
      {
        $$ = ASTbinop($1, $3, BO_lt);
        AddLocToNode($$, &@$, &@$);
      }
    | expr LE expr
      {
        $$ = ASTbinop($1, $3, BO_le);
        AddLocToNode($$, &@$, &@$);
      }
    | expr GT expr
      {
        $$ = ASTbinop($1, $3, BO_gt);
        AddLocToNode($$, &@$, &@$);
      }
    | expr GE expr
      {
        $$ = ASTbinop($1, $3, BO_ge);
        AddLocToNode($$, &@$, &@$);
      }
    | expr PLUS expr
      {
        $$ = ASTbinop($1, $3, BO_add);
        AddLocToNode($$, &@$, &@$);
      }
    | expr MINUS expr
      {
        $$ = ASTbinop($1, $3, BO_sub);
        AddLocToNode($$, &@$, &@$);
      }
    | expr STAR expr
      {
        $$ = ASTbinop($1, $3, BO_mul);
        AddLocToNode($$, &@$, &@$);
      }
    | expr SLASH expr
      {
        $$ = ASTbinop($1, $3, BO_div);
        AddLocToNode($$, &@$, &@$);
      }
    | expr PERCENT expr
      {
        $$ = ASTbinop($1, $3, BO_mod);
        AddLocToNode($$, &@$, &@$);
      }
    ;

// f(a, b): inside an expression (x = f(a, b);) or as a statement (f(a, b);)
// function like ASTvarare generated from cocunut. It creates the node for a function call, like f(a, b) arguemtns starts at 3 and 1 is the id 
funcall: ID BRACKET_L arguments BRACKET_R
         {
           $$ = ASTfuncall($3, $1);
           AddLocToNode($$, &@$, &@$);
         }
       ;

// arguments of a function call, can be empty: f()
arguments: %empty
           {
             $$ = NULL;
           }
         | exprs
           {
             $$ = $1;
           }
         ;

// one or more expressions, separated by commas
exprs: expr
       {
         $$ = ASTexprs($1, NULL);
       }
     | expr COMMA exprs
       {
         $$ = ASTexprs($1, $3);
       }
     ;

basictype: BOOLTYPE   { $$ = BT_bool; }
         | INTTYPE    { $$ = BT_int; }
         | FLOATTYPE  { $$ = BT_float; }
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
             AddLocToNode($$, &@$, &@$);
           }
         ;

intval: NUM
        {
          $$ = ASTnum($1);
          AddLocToNode($$, &@$, &@$);
        }
      ;

boolval: TRUEVAL
         {
           $$ = ASTbool(true);
           AddLocToNode($$, &@$, &@$);
         }
       | FALSEVAL
         {
           $$ = ASTbool(false);
           AddLocToNode($$, &@$, &@$);
         }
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
