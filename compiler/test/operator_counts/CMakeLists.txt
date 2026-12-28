# Assignment 2.3 and 2.4: counting operators and printing the root.
foreach(COUNT_CASE operator_counts root_without_counts)
    add_test(NAME "assignment2.${COUNT_CASE}"
        COMMAND "${CMAKE_COMMAND}"
            "-DCOMPILER=$<TARGET_FILE:civicc>"
            "-DTEST_DIR=${CMAKE_CURRENT_LIST_DIR}"
            "-DCASE=${COUNT_CASE}"
            -P "${CMAKE_CURRENT_LIST_DIR}/check_operator_counts.cmake")
endforeach()
