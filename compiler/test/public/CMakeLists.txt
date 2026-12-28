# Public CiviC suites from tests/public, run through the compiler-aware runner.
foreach(TEST_GROUP basic nested_funs arrays)
    add_test(NAME "${TEST_GROUP}"
        COMMAND bash "${CMAKE_CURRENT_LIST_DIR}/run.bash" "$<TARGET_FILE:civicc>" "${TEST_GROUP}"
        WORKING_DIRECTORY "${PROJECT_SOURCE_DIR}/../tests/public")
endforeach()
