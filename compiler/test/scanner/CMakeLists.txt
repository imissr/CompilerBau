# Milestone 1: tokens and error messages of the scanner.
foreach(SCANNER_CASE tokens errors unclosed_comment)
    add_test(NAME "milestone1.${SCANNER_CASE}"
        COMMAND "${CMAKE_COMMAND}"
            "-DCOMPILER=$<TARGET_FILE:civicc>"
            "-DTEST_DIR=${CMAKE_CURRENT_LIST_DIR}"
            "-DCASE=${SCANNER_CASE}"
            -P "${CMAKE_CURRENT_LIST_DIR}/check_scanner.cmake")
endforeach()
