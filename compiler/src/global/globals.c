#include "globals.h"

struct globals global;


/*
 * Initialize global variables from globals.mac
 */

void GLBinitializeGlobals()
{
    global.col = 0;
    global.strength_reduction_max = 2;
    global.line = 0;
    global.print_tokens = false;
    global.input_file = NULL;
    global.output_file = NULL;
}
