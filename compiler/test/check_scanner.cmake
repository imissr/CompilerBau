# Run the scanner (--tokens) on scanner_<CASE>.cvc and compare the output
# (tokens and error messages) with scanner_<CASE>.expected.
execute_process(
    COMMAND "${COMPILER}" --tokens "${TEST_DIR}/scanner_${CASE}.cvc"
    RESULT_VARIABLE status
    OUTPUT_VARIABLE tokens
    ERROR_VARIABLE errors)

if(CASE STREQUAL "tokens")
    set(expected_status 0)
else()
    set(expected_status 1)
endif()
if(NOT "${status}" STREQUAL "${expected_status}")
    message(FATAL_ERROR "Expected exit status ${expected_status}, got ${status}\n${errors}")
endif()

file(READ "${TEST_DIR}/scanner_${CASE}.expected" expected)
if(NOT "${tokens}${errors}" STREQUAL "${expected}")
    message(FATAL_ERROR "Expected:\n${expected}\nActual:\n${tokens}${errors}")
endif()
