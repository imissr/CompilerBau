include("${CMAKE_CURRENT_LIST_DIR}/../common.cmake")

if(CASE STREQUAL "operator_counts")
    run_compiler(operator_counts.cvc)
    expect_counts(2 3 2 1 1)
    expect_expressions("__plus=(__a+__b);\n__minus=(__a-__b);\n__multiply=(__k+__k);\n__divide=(__a/__b);\n__modulo=(__a%__b);\n__nested=((__a+__b)*(__c-__d));\n__removed=0;\n__relation=(__a<__b);\n__logic=((__a<__b)&&(__c==__d));\n")

    # Stop after counting: values must already be on the root before optimisation.
    run_compiler(operator_counts.cvc --breakpoint CountOperators)
    expect_counts(2 3 2 1 1)
    string(FIND "${expressions}" "multiply=(2*k);" index)
    if(index LESS 0)
        message(FATAL_ERROR "Counting unexpectedly changed the source:\n${expressions}")
    endif()

    run_compiler(no_operators.cvc)
    expect_counts(0 0 0 0 0)
    expect_expressions("__value=__k;\n")
elseif(CASE STREQUAL "root_without_counts")
    # Breakpoint printing must work before the counting pass has run.
    run_compiler(no_operators.cvc --breakpoint SPdoScanParse)
    string(FIND "${raw_output}" "Arithmetic operators" index)
    if(NOT index EQUAL -1)
        message(FATAL_ERROR "Unavailable counts were printed:\n${raw_output}")
    endif()
    expect_expressions("value=k;\n")
else()
    message(FATAL_ERROR "Unknown test case: ${CASE}")
endif()
