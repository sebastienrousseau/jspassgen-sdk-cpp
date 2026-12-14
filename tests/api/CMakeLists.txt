# SPDX-License-Identifier: Apache-2.0 OR MIT
#
# The source-compatibility check (`make api-check`, scripts/api-check.sh):
# files from the previous release, compiled and linked against this
# tree's library, never run. JSPASSGEN_API_BASELINE is that release's
# extracted tree and JSPASSGEN_API_VERSION its version.
# JSPASSGEN_API_PROGRAMS lists its files with a main(), each built as its
# own program; JSPASSGEN_API_TESTS its GoogleTest files, built together
# with gtest_main. They see what a caller sees: jspassgen::jspassgen,
# whose src/ include directory is private, plus that release's
# tests/support. Warnings stay at the compiler's defaults and are not
# errors, so a deprecation is not counted as a break.
add_custom_target(jspassgen_api_check)

foreach(program IN LISTS JSPASSGEN_API_PROGRAMS)
  string(MAKE_C_IDENTIFIER "${program}" name)
  add_executable(jspassgen_api_${name} EXCLUDE_FROM_ALL ${JSPASSGEN_API_BASELINE}/${program})
  target_link_libraries(jspassgen_api_${name} PRIVATE jspassgen::jspassgen)
  add_dependencies(jspassgen_api_check jspassgen_api_${name})
endforeach()

if(JSPASSGEN_API_TESTS)
  list(TRANSFORM JSPASSGEN_API_TESTS PREPEND ${JSPASSGEN_API_BASELINE}/)
  add_executable(jspassgen_api_tests EXCLUDE_FROM_ALL ${JSPASSGEN_API_TESTS})
  target_include_directories(jspassgen_api_tests PRIVATE ${JSPASSGEN_API_BASELINE}/tests)
  target_link_libraries(jspassgen_api_tests PRIVATE jspassgen::jspassgen GTest::gtest_main)
  # The release's own tests/CMakeLists.txt defines this for version_test.
  target_compile_definitions(jspassgen_api_tests
                             PRIVATE JSPASSGEN_PROJECT_VERSION="${JSPASSGEN_API_VERSION}")
  add_dependencies(jspassgen_api_check jspassgen_api_tests)
endif()
