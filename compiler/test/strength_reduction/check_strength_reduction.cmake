include("${CMAKE_CURRENT_LIST_DIR}/../common.cmake")

run_compiler(strength_reduction.cvc)
file(READ "${TEST_DIR}/strength_reduction.expected" expected)
expect_expressions("${expected}")
