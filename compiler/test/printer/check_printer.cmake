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

# Ignore positions such as (1:1). Spaces are kept, the indentation is tested.
string(REGEX REPLACE "\\([0-9]+:[0-9]+(-[0-9]+)?\\)" "" output "${output}")

file(READ "${TEST_DIR}/${CASE}.expected" expected)
if(NOT "${output}" STREQUAL "${expected}")
    message(FATAL_ERROR "Unexpected output.\nExpected:\n${expected}\nActual:\n${output}")
endif()
