# Milestone 3: print a program and compare it with the expected output.
# New test: add NAME.cvc and NAME.expected, then add NAME to this list.
foreach(PRINTER_CASE while expressions statements functions arrays)
    add_test(NAME "milestone3.${PRINTER_CASE}"
        COMMAND "${CMAKE_COMMAND}"
            "-DCOMPILER=$<TARGET_FILE:civicc>"
            "-DTEST_DIR=${CMAKE_CURRENT_LIST_DIR}"
            "-DCASE=${PRINTER_CASE}"
            -P "${CMAKE_CURRENT_LIST_DIR}/check_printer.cmake")
endforeach()

# Every node, printed from an AST that is built by hand in print_ast.c. The
# program consists of all files of civicc except main.c.
# $<FILTER:...> needs CMake 3.15.
if(NOT CMAKE_VERSION VERSION_LESS 3.15)
    add_executable(print_ast print_ast.c
        "$<FILTER:$<TARGET_OBJECTS:civicc>,EXCLUDE,/src/main\\.c\\.>")
    target_include_directories(print_ast PRIVATE
        "$<TARGET_PROPERTY:civicc,INCLUDE_DIRECTORIES>")
    target_link_libraries(print_ast PRIVATE coconut::palm)
    target_link_options(print_ast PRIVATE "$<TARGET_PROPERTY:civicc,LINK_OPTIONS>")

    add_test(NAME milestone3.all_nodes
        COMMAND "${CMAKE_COMMAND}"
            "-DCOMPILER=$<TARGET_FILE:print_ast>"
            "-DTEST_DIR=${CMAKE_CURRENT_LIST_DIR}"
            -DCASE=print_ast
            -P "${CMAKE_CURRENT_LIST_DIR}/check_printer.cmake")
endif()
