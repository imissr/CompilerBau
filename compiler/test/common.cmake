# Helper functions shared by the check_*.cmake scripts.
# They expect COMPILER (path to civicc) and TEST_DIR (folder of the test files).

function(run_compiler source)
    execute_process(
        COMMAND "${COMPILER}" ${ARGN} "${TEST_DIR}/${source}"
        RESULT_VARIABLE result
        OUTPUT_VARIABLE output
        ERROR_VARIABLE errors
    )
    if(NOT "${result}" STREQUAL "0")
        message(FATAL_ERROR "Compiler failed (${result}):\n${output}\n${errors}")
    endif()
    set(raw_output "${output}" PARENT_SCOPE)
    string(REGEX REPLACE "// (Identifier occurrences|Identifiers and their counts:)[^\n]*\n" "" output "${output}")
    string(REGEX REPLACE "Sum of integers: [0-9-]+\n" "" output "${output}")
    string(REGEX REPLACE "// Arithmetic operators[^\n]*\n" "" output "${output}")
    string(REGEX REPLACE "[ \t\r]" "" output "${output}")
    # The parser wraps statement-only programs in this function (see parser.y).
    string(REGEX REPLACE "^void_statement_program\\(\\){\n(.*)}\n$" "\\1" output "${output}")
    set(expressions "${output}" PARENT_SCOPE)
endfunction()

function(expect_expressions expected)
    if(NOT "${expressions}" STREQUAL "${expected}")
        message(FATAL_ERROR "Unexpected expressions.\nExpected:\n${expected}\nActual:\n${expressions}")
    endif()
endfunction()

function(expect_counts plus minus multiply divide modulo)
    set(header "// Arithmetic operators (source): +: ${plus}, -: ${minus}, *: ${multiply}, /: ${divide}, %: ${modulo}\n")
    string(FIND "${raw_output}" "${header}" index)
    if(index LESS 0)
        message(FATAL_ERROR "Missing source counts:\n${header}\nActual:\n${raw_output}")
    endif()
    string(REGEX MATCHALL "Arithmetic operators" headers "${raw_output}")
    list(LENGTH headers header_count)
    if(NOT header_count EQUAL 1)
        message(FATAL_ERROR "Expected one root summary, got ${header_count}")
    endif()
endfunction()
