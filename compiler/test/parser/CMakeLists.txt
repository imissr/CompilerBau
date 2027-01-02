# Milestone 4: the parser accepts valid programs and rejects wrong ones.
set(PUBLIC_ERRORS "${PROJECT_SOURCE_DIR}/../tests/public/basic/check_error")

function(add_parser_test name expect file)
    add_test(NAME "milestone4.${name}"
        COMMAND "${CMAKE_COMMAND}"
            "-DCOMPILER=$<TARGET_FILE:civicc>"
            "-DEXPECT=${expect}"
            "-DFILE=${file}"
            -P "${CMAKE_CURRENT_LIST_DIR}/check_parser.cmake")
endfunction()

foreach(CASE test1 test2)
    add_parser_test("accepts_${CASE}" accept "${CMAKE_CURRENT_LIST_DIR}/${CASE}.cvc")
endforeach()

# Only the public error files with a syntax error, the others need the later checks.
foreach(CASE empty export_extern_fun global_statement invalid_for_loop_type invalid_statements)
    add_parser_test("rejects_${CASE}" reject "${PUBLIC_ERRORS}/${CASE}.cvc")
endforeach()

# The error message names the wrong token and its position: NAME.cvc, NAME.expected.
foreach(CASE missing_condition_bracket missing_semicolon end_of_file no_declaration)
    add_parser_test("error_${CASE}" message "${CMAKE_CURRENT_LIST_DIR}/errors/${CASE}.cvc")
endforeach()
