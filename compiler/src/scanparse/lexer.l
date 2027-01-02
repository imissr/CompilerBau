%{

#include <errno.h>
#include <limits.h>
#include <math.h>
#include <stdbool.h>
#include <stdlib.h>
#include <string.h>
#include <stdio.h>

#include "ccngen/ast.h"
#include "ccngen/enum.h"
#include "parser.h"
#include "palm/str.h"
#include "global/globals.h"
#include "palm/ctinfo.h"

// Position of the next character that has not been scanned yet, both 1-based.
// for the method code
static int next_line = 1;
static int next_col = 1;

// Start of the current block comment, for the error if it is never closed.
// for the comment code
static int comment_line;
static int comment_col;

// update location for the next token
static void update_location(void);

//converts int string into numberic value
static int scan_integer(const char *digits, int base);
//same here :D
static int scan_float(void);
// error 
static void lex_error(const char *message);

// Runs before the action of every rule (but not for <<EOF>>).
// -> execute custom C code before the action of every matched rule.
#define YY_USER_ACTION update_location();

%}

%option noyywrap
%option nounput
%option noinput

/* exclusive state: inside a block comment only the <COMMENT> rules are active */
%x COMMENT

DIGIT      [0-9]
LETTER     [A-Za-z]
ID         {LETTER}({LETTER}|{DIGIT}|_)*
EXPONENT   [eE][+-]?{DIGIT}+
/* 1.5  1.  .5  1.5e3  1e3 */
FLOATNUM   ({DIGIT}+"."{DIGIT}*|"."{DIGIT}+){EXPONENT}?|{DIGIT}+{EXPONENT}

%%

 /* flex takes the longest match, and for equal lengths the first rule.
    That is why the keywords have to stand above the identifier rule. */

 /* ---- comments ---- */
"//"[^\n]*                 { /* single line comment */ }
"/*"                       { comment_line = yylloc.first_line;
                             comment_col = yylloc.first_column;
                             BEGIN(COMMENT);
                           }
<COMMENT>"*/"              { BEGIN(INITIAL); }
<COMMENT>[^*\n]+           { /* skip */ }
<COMMENT>"*"|\n            { /* a star that does not close the comment, newline */ }
<COMMENT><<EOF>>           { CTI(CTI_ERROR, false,
                                 "line %d, col %d: comment is never closed",
                                 comment_line, comment_col);
                             BEGIN(INITIAL);
                             yyterminate();
                           }

 /* ---- line markers of the C preprocessor, e.g.  # 12 "file.cvc" 2 ----
    The number belongs to the line after the marker. The newline itself is
    scanned afterwards and increments next_line, hence the - 1. */
^[ \t]*"#"[ \t]*("line"[ \t]+)?{DIGIT}+([ \t][^\n]*)? {
                             next_line = atoi(yytext + strcspn(yytext, "0123456789")) - 1;
                           }

 /* ---- punctuation ---- */
"("                        { return BRACKET_L; }
")"                        { return BRACKET_R; }
"{"                        { return CURLY_L; }
"}"                        { return CURLY_R; }
"["                        { return SQUARE_L; }
"]"                        { return SQUARE_R; }
","                        { return COMMA; }
";"                        { return SEMICOLON; }

 /* ---- operators ----
    MINUS is always its own token, otherwise a-1 would become  a  and  -1  */
"-"                        { return MINUS; }
"+"                        { return PLUS; }
"*"                        { return STAR; }
"/"                        { return SLASH; }
"%"                        { return PERCENT; }

"<="                       { return LE; }
"<"                        { return LT; }
">="                       { return GE; }
">"                        { return GT; }
"=="                       { return EQ; }
"!="                       { return NE; }
"&&"                       { return AND; }
"||"                       { return OR; }
"!"                        { return NOT; }

"="                        { return LET; }

 /* ---- keywords ---- */
"int"                      { return INTTYPE; }
"float"                    { return FLOATTYPE; }
"bool"                     { return BOOLTYPE; }
"void"                     { return VOIDTYPE; }

"if"                       { return IF; }
"else"                     { return ELSE; }
"while"                    { return WHILE; }
"do"                       { return DO; }
"for"                      { return FOR; }
"return"                   { return RETURN; }

"extern"                   { return EXTERN; }
"export"                   { return EXPORT; }

"true"                     { return TRUEVAL; }
"false"                    { return FALSEVAL; }

 /* ---- identifiers ---- */
{ID}                       { yylval.id = STRcpy(yytext);
                             return ID;
                           }

 /* ---- numbers ---- */
0[xX][0-9A-Fa-f]+          { return scan_integer(yytext + 2, 16); }
0[bB][01]+                 { return scan_integer(yytext + 2, 2); }
0[0-7]*                    { return scan_integer(yytext, 8); }
[1-9]{DIGIT}*              { return scan_integer(yytext, 10); }
{FLOATNUM}                 { return scan_float(); }

 /* Longer than every valid number: 12abc, 089, 0xZ, 0b12, 1e, 1.5f.
    A number is still returned, so scanning can go on after the error. */
{DIGIT}({LETTER}|{DIGIT}|_)*                { lex_error("invalid number");
                                              yylval.cint = 0;
                                              return NUM;
                                            }
{FLOATNUM}({LETTER}|_)({LETTER}|{DIGIT}|_)* { lex_error("invalid number");
                                              yylval.cflt = 0.0;
                                              return FLOAT;
                                            }

 /* ---- whitespace ---- */
[ \t\r\f\v]+|\n            { /* skip */ }

 /* ---- end of the file ----
    No rule matches here, so update_location has not run. */
<<EOF>>                    { yylloc.first_line = yylloc.last_line = next_line;
                             yylloc.first_column = yylloc.last_column = next_col;
                             global.line = next_line;
                             global.col = next_col;
                             yyterminate();
                           }

 /* ---- everything else ---- */
.                          { lex_error("unexpected character"); }

%%

/* Store the location of the current token and move on to the end of it. */
static void update_location(void)
{
    yylloc.first_line = yylloc.last_line = next_line;
    yylloc.first_column = yylloc.last_column = next_col;

    for (int i = 0; i < yyleng; i++) {
        yylloc.last_line = next_line;
        yylloc.last_column = next_col;
        if (yytext[i] == '\n') {
            next_line++;
            next_col = 1;
        } else {
            next_col++;
        }
    }

    // used by yyerror
    global.line = yylloc.first_line;
    global.col = yylloc.first_column;
}

static void lex_error(const char *message)
{
    CTI(CTI_ERROR, false, "line %d, col %d: %s '%s'",
        yylloc.first_line, yylloc.first_column, message, yytext);
}

/*
 * Convert an integer constant (without 0x / 0b prefix) and return its token.
 *
 * CiviC integers are 32-bit signed. The scanner does not see the minus of
 * -2147483648, so 2147483648 gets the special token NUM_MIN. The parser may
 * only accept it directly after a MINUS.
 */
static int scan_integer(const char *digits, int base)
{
    errno = 0;
    unsigned long long value = strtoull(digits, NULL, base);

    if (errno != ERANGE && value == (unsigned long long)INT_MAX + 1) {
        yylval.cint = INT_MIN;
        return NUM_MIN;
    }
    if (errno == ERANGE || value > INT_MAX) {
        lex_error("integer constant does not fit into 32 bits:");
        value = 0;
    }
    yylval.cint = (int)value;
    return NUM;
}

static int scan_float(void)
{
    yylval.cflt = strtod(yytext, NULL);
    if (isinf(yylval.cflt)) {
        lex_error("float constant is too large:");
        yylval.cflt = 0.0;
    }
    return FLOAT;
}
