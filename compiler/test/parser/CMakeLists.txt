# Assignment 4.1: statement-only programs still parse with the new AST.
add_test(NAME assignment4.parser_compatibility
    COMMAND "${CMAKE_COMMAND}"
        "-DCOMPILER=$<TARGET_FILE:civicc>"
        "-DTEST_DIR=${CMAKE_CURRENT_LIST_DIR}"
        -P "${CMAKE_CURRENT_LIST_DIR}/check_parser_compatibility.cmake")
