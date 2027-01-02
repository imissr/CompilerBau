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
int yyerror(const char *errname);
// pointer to the input file
extern FILE *yyin;
void AddLocToNode(node_st *node, void *begin_loc, void *end_loc);
static enum RetType to_ret_type(enum BasicType type);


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
// error messages name the wrong token and, if there are only a few, the expected ones
%require "3.6"
%define parse.error detailed
// without this, some tokens that would be fine are missing in the "expecting" part
%define parse.lac full

// The text in quotes is the name of the token in error messages and for --tokens.
%token BRACKET_L "'('" BRACKET_R "')'" COMMA "','" SEMICOLON "';'"
%token CURLY_L "'{'" CURLY_R "'}'" SQUARE_L "'['" SQUARE_R "']'"
%token MINUS "'-'" PLUS "'+'" STAR "'*'" SLASH "'/'" PERCENT "'%'"
%token LE "'<='" LT "'<'" GE "'>='" GT "'>'" EQ "'=='" NE "'!='"
%token OR "'||'" AND "'&&'" NOT "'!'" LET "'='"
%token TRUEVAL "'true'" FALSEVAL "'false'"
%token INTTYPE "'int'" FLOATTYPE "'float'" BOOLTYPE "'bool'" VOIDTYPE "'void'"
%token IF "'if'" ELSE "'else'" WHILE "'while'" DO "'do'" FOR "'for'" RETURN "'return'"
%token EXTERN "'extern'" EXPORT "'export'"

// 2147483648: only valid directly after MINUS, the value is already INT_MIN
%token <cint> NUM_MIN "'2147483648'"

%token <cint> NUM "integer constant"
%token <cflt> FLOAT "float constant"
%token <id> ID "identifier"

%type <node> intval floatval boolval constant expr
%type <node> decls decl fundef funheader funbody localfundefs
%type <node> parameters params param globaldef vardecl init
%type <node> indices sizenames ids arrayinit arrayvalue arrayvalues
%type <node> stmts stmt block assign varlet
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

program: decls
         {
           parseresult = ASTprogram($1);
           AddLocToNode(parseresult, &@$, &@$);
         }
         ;

// one or more declarations: an empty file is a syntax error
decls: decl
       {
         $$ = ASTdecls($1, NULL);
         AddLocToNode($$, &@$, &@$);
       }
     | decl decls
       {
         $$ = ASTdecls($1, $2);
         AddLocToNode($$, &@$, &@$);
       }
     ;

// everything that can stand outside of a function
decl: fundef
      {
        $$ = $1;
      }
    | EXPORT fundef
      {
        $$ = $2;
        FUNDEF_EXPORT($$) = true;
        AddLocToNode($$, &@$, &@$);
      }
    | globaldef
      {
        $$ = $1;
      }
    | EXPORT globaldef
      {
        $$ = $2;
        GLOBALDEF_EXPORT($$) = true;
        AddLocToNode($$, &@$, &@$);
      }
    | EXTERN funheader SEMICOLON
      {
        $$ = ASTfundec($2);
        AddLocToNode($$, &@$, &@$);
      }
    | EXTERN basictype ID SEMICOLON
      {
        $$ = ASTglobaldec(NULL, $2, $3);  // NULL: no array sizes
        AddLocToNode($$, &@$, &@$);
      }
    | EXTERN basictype sizenames ID SEMICOLON
      {
        $$ = ASTglobaldec($3, $2, $4);
        AddLocToNode($$, &@$, &@$);
      }
    ;

// used for global and for local functions, export is added in decl
fundef: funheader CURLY_L funbody CURLY_R
        {
          $$ = ASTfundef($1, $3, false);
          AddLocToNode($$, &@$, &@$);
        }
      ;

// int f(int a, float b). There is no own rule for the return type: after "int" the
// parser would have to know already if a function or a variable follows, but it only
// sees that after the name: int f( or int x;
funheader: basictype ID BRACKET_L parameters BRACKET_R
           {
             $$ = ASTfunheader($4, to_ret_type($1), $2);
             AddLocToNode($$, &@$, &@$);
           }
         | VOIDTYPE ID BRACKET_L parameters BRACKET_R
           {
             $$ = ASTfunheader($4, RT_void, $2);
             AddLocToNode($$, &@$, &@$);
           }
         ;

// parameters of a function, can be empty: f()
parameters: %empty
            {
              $$ = NULL;
            }
          | params
            {
              $$ = $1;
            }
          ;

// one or more parameters, separated by commas
params: param
        {
          $$ = ASTparams($1, NULL);
          AddLocToNode($$, &@$, &@$);
        }
      | param COMMA params
        {
          $$ = ASTparams($1, $3);
          AddLocToNode($$, &@$, &@$);
        }
      ;

param: basictype ID
       {
         $$ = ASTparam(NULL, $1, $2);  // NULL: no array sizes
         AddLocToNode($$, &@$, &@$);
       }
     | basictype sizenames ID
       {
         $$ = ASTparam($2, $1, $3);
         AddLocToNode($$, &@$, &@$);
       }
     ;

// variables, then local functions, then statements, all optional.
// Every variable is put in front of the body that follows it. With a separate list
// for the variables there is a conflict: after "int" the parser cannot know yet if
// the list goes on (int x;) or if the local functions start (int f() { })
funbody: vardecl funbody
         {
           $$ = $2;
           FUNBODY_DECLS($$) = ASTvardecls($1, FUNBODY_DECLS($$));
           AddLocToNode(FUNBODY_DECLS($$), &@1, &@1);
           AddLocToNode($$, &@$, &@$);
         }
       | localfundefs stmts
         {
           $$ = ASTfunbody(NULL, $1, $2);
           AddLocToNode($$, &@$, &@$);
         }
       ;

localfundefs: %empty
              {
                $$ = NULL;
              }
            | fundef localfundefs
              {
                $$ = ASTfundefs($1, $2);
                AddLocToNode($$, &@$, &@$);
              }
            ;

// variable outside of a function: int x; or int x = 5; or int[3] a = [1, 2, 3];
globaldef: basictype ID init SEMICOLON
           {
             $$ = ASTglobaldef(NULL, $3, $1, $2, false);  // NULL: no array sizes
             AddLocToNode($$, &@$, &@$);
           }
         | basictype indices ID arrayinit SEMICOLON
           {
             $$ = ASTglobaldef($2, $4, $1, $3, false);
             AddLocToNode($$, &@$, &@$);
           }
         ;

// variable inside of a function, looks the same but is another node
vardecl: basictype ID init SEMICOLON
         {
           $$ = ASTvardecl(NULL, $3, $1, $2);  // NULL: no array sizes
           AddLocToNode($$, &@$, &@$);
         }
       | basictype indices ID arrayinit SEMICOLON
         {
           $$ = ASTvardecl($2, $4, $1, $3);
           AddLocToNode($$, &@$, &@$);
         }
       ;

// optional first value of a variable: the "= 5" in int x = 5;
init: %empty
      {
        $$ = NULL;
      }
    | LET expr
      {
        $$ = $2;
      }
    ;

// expressions in square brackets: the sizes in int[2, n + 1] a; and the indices in a[i, j]
indices: SQUARE_L exprs SQUARE_R
         {
           $$ = $2;
         }
       ;

// names in square brackets: int[n, m] a as a parameter or after extern. The array
// exists already, so n and m are new variables that get its sizes
sizenames: SQUARE_L ids SQUARE_R
           {
             $$ = $2;
           }
         ;

// one or more names, separated by commas
ids: ID
     {
       $$ = ASTids(NULL, $1);
       AddLocToNode($$, &@$, &@$);
     }
   | ID COMMA ids
     {
       $$ = ASTids($3, $1);
       AddLocToNode($$, &@1, &@1);
     }
   ;

// optional first value of an array: = [1, 2] or = 5 (all elements are 5)
arrayinit: %empty
           {
             $$ = NULL;
           }
         | LET arrayvalue
           {
             $$ = $2;
           }
         ;

// not part of expr: [1, 2] is only allowed here, 1 + [2] is a syntax error
arrayvalue: expr
            {
              $$ = $1;
            }
          | SQUARE_L arrayvalues SQUARE_R
            {
              $$ = ASTarrexpr($2);
              AddLocToNode($$, &@$, &@$);
            }
          ;

// one or more array values, separated by commas. They can be arrays again: [[1, 2], [3, 4]]
arrayvalues: arrayvalue
             {
               $$ = ASTinits($1, NULL);
               AddLocToNode($$, &@$, &@$);
             }
           | arrayvalue COMMA arrayvalues
             {
               $$ = ASTinits($1, $3);
               AddLocToNode($$, &@$, &@$);
             }
           ;

// zero or more statements
stmts: %empty
       {
         $$ = NULL;
       }
     | stmt stmts
       {
         $$ = ASTstmts($1, $2);
         AddLocToNode($$, &@$, &@$);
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
     | stmt
       {
         $$ = ASTstmts($1, NULL);
         AddLocToNode($$, &@$, &@$);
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
      | ID indices
        {
          $$ = ASTvarlet($2, $1);
          AddLocToNode($$, &@$, &@$);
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
    | ID indices
      {
        $$ = ASTvar($2, $1);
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
         AddLocToNode($$, &@$, &@$);
       }
     | expr COMMA exprs
       {
         $$ = ASTexprs($1, $3);
         AddLocToNode($$, &@$, &@$);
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

// The return type of a function has its own enum, because it can also be void.
static enum RetType to_ret_type(enum BasicType type)
{
    switch (type) {
    case BT_bool:
        return RT_bool;
    case BT_int:
        return RT_int;
    case BT_float:
        return RT_float;
    case BT_NULL:
        break;
    }
    DBUG_ASSERT(false, "unknown basic type detected!");
    return RT_NULL;
}

int yyerror(const char *error)
{
  // the position of the last token that was read, this is the wrong one
  CTI(CTI_ERROR, false, "line %d, col %d: %s", global.line, global.col, error);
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
               yysymbol_name(YYTRANSLATE(token)));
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
