# Compiles CASE.cvc, prints the AST and compares the output with CASE.expected.
# "-b SPdoScanParse" stops right after parsing, so that the output shows the
# program as it was read, without the changes of later traversals.
execute_process(
    COMMAND "${COMPILER}" -b SPdoScanParse "${TEST_DIR}/${CASE}.cvc"
    RESULT_VARIABLE result
    OUTPUT_VARIABLE output
    ERROR_VARIABLE errors
)
if(NOT "${result}" STREQUAL "0")
    message(FATAL_ERROR "Compiler failed (${result}):\n${output}\n${errors}")
endif()

# Spaces are compared as well, the indentation is tested.
file(READ "${TEST_DIR}/${CASE}.expected" expected)
if(NOT "${output}" STREQUAL "${expected}")
    message(FATAL_ERROR "Unexpected output.\nExpected:\n${expected}\nActual:\n${output}")
endif()
