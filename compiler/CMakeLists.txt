cmake_minimum_required(VERSION 3.13)

project(civicc VERSION 1.0 LANGUAGES C)

set(PALM_LINK_STATIC OFF)

option(DISABLE_ASAN "Disable address sanitizer")

# The tests are registered in test/CMakeLists.txt and its subfolders.
enable_testing()
add_subdirectory(test)

find_package(BISON 3.6 REQUIRED)  # parser.y uses parse.error detailed
find_package(FLEX REQUIRED)
find_package(coconut QUIET CONFIG)
if(NOT coconut_FOUND)
    set(COCONUT_SOURCE_DIR "${CMAKE_CURRENT_LIST_DIR}/../vendor/coconut" CACHE PATH
        "Path to a CoCoNut source checkout with coconut.cmake")
    set(COCONUT_BUILD_DIR "${CMAKE_CURRENT_LIST_DIR}/../build/coconut" CACHE PATH
        "Path to the CoCoNut build directory")
    if(NOT EXISTS "${COCONUT_SOURCE_DIR}/coconut.cmake")
        message(FATAL_ERROR
            "CoCoNut was not found. Set coconut_DIR to an installed package, "
            "or set COCONUT_SOURCE_DIR to a built CoCoNut source checkout.")
    endif()
    message(STATUS "Using CoCoNut source checkout: ${COCONUT_SOURCE_DIR}")
    include("${COCONUT_SOURCE_DIR}/coconut.cmake")
endif()

bison_target(
    CivicParser
    src/scanparse/parser.y
    "${CMAKE_CURRENT_BINARY_DIR}/parser.c"
    DEFINES_FILE "${CMAKE_CURRENT_BINARY_DIR}/parser.h"
    VERBOSE
    # a conflict in the grammar is an error, not only a warning
    COMPILE_FLAGS "-Werror=conflicts-sr -Werror=conflicts-rr"
)

flex_target(
    CivicLexer
    src/scanparse/lexer.l
    "${CMAKE_CURRENT_BINARY_DIR}/lexer.c"
    DEFINES_FILE "${CMAKE_CURRENT_BINARY_DIR}/lexer.h"
)

ADD_FLEX_BISON_DEPENDENCY(CivicLexer CivicParser)


# Whenever you add a file, add it here too.
add_executable(
    civicc
    ${FLEX_CivicLexer_OUTPUTS}
    ${BISON_CivicParser_OUTPUTS}
    src/main.c
    src/print/print.c
    src/scanparse/scanParse.c
    src/global/globals.c
    src/analysis/count_operators.c
    src/analysis/count_identifiers.c

    # Demo traversals
    src/demo/sum_ints.c
    src/demo/rename_identifiers.c

    # Optimisation traversals
    src/optimisations/opt_sub.c
    src/optimisations/strength_reduction.c
    src/optimisations/super_strength_reduction.c
)

target_compile_options(civicc PRIVATE
    $<$<NOT:$<CXX_COMPILER_ID:MSVC>>:-Wall -Wextra -pedantic -Wno-unused-function>
)

# Enable address sanitizer
if(NOT DISABLE_ASAN)
    target_compile_options(civicc PRIVATE
        $<$<NOT:$<CXX_COMPILER_ID:MSVC>>:$<$<CONFIG:Debug>:-fsanitize=address>>
    )

    target_link_options(civicc PRIVATE
        $<$<NOT:$<CXX_COMPILER_ID:MSVC>>:$<$<CONFIG:Debug>:-fsanitize=address>>
    )
endif()

coconut_target_generate(civicc "${CMAKE_CURRENT_LIST_DIR}/src/main.ccn" dynamic ${PALM_LINK_STATIC})
# Older source checkouts expose the runtime header as ccn/ccn.h.
if(NOT coconut_FOUND AND EXISTS "${COCONUT_SOURCE_DIR}/copra/ccn/ccn.h")
    file(WRITE "${CMAKE_CURRENT_BINARY_DIR}/coconut-compat/ccngen/ccn.h"
        "#include <ccn/ccn.h>\n")
    target_include_directories(civicc PRIVATE "${CMAKE_CURRENT_BINARY_DIR}/coconut-compat")
endif()
target_include_directories(civicc
    PUBLIC "${CMAKE_CURRENT_LIST_DIR}/src"
)

add_custom_target(dot
    dot -Tpng ccngen/ast.dot > ast.png
    COMMENT "Generate a png of your ast based on the generated dot diagram."
)
