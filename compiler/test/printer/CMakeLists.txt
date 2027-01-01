# Milestone 3: print a program and compare it with the expected output.
# New test: add NAME.cvc and NAME.expected, then add NAME to this list.
foreach(PRINTER_CASE while)
    add_test(NAME "milestone3.${PRINTER_CASE}"
        COMMAND "${CMAKE_COMMAND}"
            "-DCOMPILER=$<TARGET_FILE:civicc>"
            "-DTEST_DIR=${CMAKE_CURRENT_LIST_DIR}"
            "-DCASE=${PRINTER_CASE}"
            -P "${CMAKE_CURRENT_LIST_DIR}/check_printer.cmake")
endforeach()
