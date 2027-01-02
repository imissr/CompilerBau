include("${CMAKE_CURRENT_LIST_DIR}/../common.cmake")

if(CASE STREQUAL "super_strength_reduction")
    run_compiler(super_strength_reduction.cvc --strength-reduction-max 4)
    file(READ "${TEST_DIR}/super_strength_reduction.expected" expected)
    expect_expressions("${expected}")
    expect_counts(3 0 16 0 0)

    # Both CLI spellings include the limit and leave the next factor alone.
    run_compiler(super_strength_reduction.cvc -r 3)
    string(REPLACE "__limitLeft=(((__k+__k)+__k)+__k);" "__limitLeft=(4*__k);" expected "${expected}")
    string(REPLACE "__limitRight=(((__k+__k)+__k)+__k);" "__limitRight=(__k*4);" expected "${expected}")
    string(REPLACE "__nested=(((__k+__k)+__k)+(((__k+__k)+__k)+__k));" "__nested=(((__k+__k)+__k)+(__k*4));" expected "${expected}")
    expect_expressions("${expected}")

    run_compiler(super_strength_reduction.cvc)
    set(default_expressions "${expressions}")
    string(FIND "${expressions}" "__left=(3*__k);" index)
    if(index LESS 0)
        message(FATAL_ERROR "Default factor limit must be 2:\n${expressions}")
    endif()
    run_compiler(super_strength_reduction.cvc --strength-reduction-max=2)
    expect_expressions("${default_expressions}")
elseif(CASE STREQUAL "cli")
    foreach(limit IN ITEMS "" 0 1 -2 3.5 abc 4abc " 4" +4 2147483648 999999999999999999999999)
        execute_process(
            COMMAND "${COMPILER}" "--strength-reduction-max=${limit}" "${TEST_DIR}/../operator_counts/no_operators.cvc"
            RESULT_VARIABLE result OUTPUT_VARIABLE output ERROR_VARIABLE errors)
        if(NOT "${result}" STREQUAL "1" OR NOT errors MATCHES "strength-reduction-max")
            message(FATAL_ERROR "Invalid limit '${limit}' was not rejected clearly (${result}):\n${output}\n${errors}")
        endif()
    endforeach()

    execute_process(COMMAND "${COMPILER}" --strength-reduction-max
        RESULT_VARIABLE result OUTPUT_VARIABLE output ERROR_VARIABLE errors)
    if(NOT "${result}" STREQUAL "1")
        message(FATAL_ERROR "Missing factor limit was not rejected: ${result}")
    endif()

    # The largest representable limit is valid; it does not allocate anything
    # unless the input actually contains a matching multiplication.
    run_compiler(../operator_counts/no_operators.cvc --strength-reduction-max 2147483647)
    expect_expressions("__value=__k;\n")
    execute_process(COMMAND "${COMPILER}" -h
        RESULT_VARIABLE result OUTPUT_VARIABLE output ERROR_VARIABLE errors)
    if(NOT "${result}" STREQUAL "0" OR NOT output MATCHES "strength-reduction-max")
        message(FATAL_ERROR "Help does not document the new option:\n${output}\n${errors}")
    endif()
else()
    message(FATAL_ERROR "Unknown test case: ${CASE}")
endif()
