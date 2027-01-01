# Parses FILE and stops. EXPECT is "accept" or "reject" (with a syntax error).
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
elseif(NOT "${result}" STREQUAL "1" OR NOT errors MATCHES "syntax error")
    message(FATAL_ERROR "Expected a syntax error, got (${result}):\n${output}\n${errors}")
endif()
