# Assignment 2.1 and 2.2: strength reduction and super strength reduction.
add_test(NAME strength_reduction
    COMMAND "${CMAKE_COMMAND}"
        "-DCOMPILER=$<TARGET_FILE:civicc>"
        "-DTEST_DIR=${CMAKE_CURRENT_LIST_DIR}"
        -P "${CMAKE_CURRENT_LIST_DIR}/check_strength_reduction.cmake")

foreach(REDUCTION_CASE super_strength_reduction cli)
    add_test(NAME "assignment2.${REDUCTION_CASE}"
        COMMAND "${CMAKE_COMMAND}"
            "-DCOMPILER=$<TARGET_FILE:civicc>"
            "-DTEST_DIR=${CMAKE_CURRENT_LIST_DIR}"
            "-DCASE=${REDUCTION_CASE}"
            -P "${CMAKE_CURRENT_LIST_DIR}/check_super_strength_reduction.cmake")
endforeach()
