# Parses FILE and stops. EXPECT is "accept", "reject" (with a syntax error) or
# "message" (the error output starts with the content of the .expected file).
execute_process(
    COMMAND "${COMPILER}" -b SPdoScanParse "${FILE}"
    RESULT_VARIABLE result
    OUTPUT_VARIABLE output
    ERROR_VARIABLE errors
)
if(EXPECT STREQUAL "accept")
    if(NOT "${result}" STREQUAL "0")
        message(FATAL_ERROR "Valid program was rejected (${result}):\n${errors}")
    endif()
elseif(EXPECT STREQUAL "message")
    string(REGEX REPLACE "\\.cvc$" ".expected" expected_file "${FILE}")
    file(READ "${expected_file}" expected)
    string(FIND "${errors}" "${expected}" index)
    if(NOT "${result}" STREQUAL "1" OR NOT index EQUAL 0)
        message(FATAL_ERROR "Unexpected message (${result}).\nExpected:\n${expected}\nActual:\n${errors}")
    endif()
elseif(NOT "${result}" STREQUAL "1" OR NOT errors MATCHES "syntax error")
    message(FATAL_ERROR "Expected a syntax error, got (${result}):\n${output}\n${errors}")
endif()
