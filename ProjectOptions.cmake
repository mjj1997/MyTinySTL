include(cmake/SystemLink.cmake)
include(cmake/LibFuzzer.cmake)
include(CMakeDependentOption)
include(CheckCXXCompilerFlag)


include(CheckCXXSourceCompiles)


macro(MyTinySTL_supports_sanitizers)
  if((CMAKE_CXX_COMPILER_ID MATCHES ".*Clang.*" OR CMAKE_CXX_COMPILER_ID MATCHES ".*GNU.*") AND NOT WIN32)

    message(STATUS "Sanity checking UndefinedBehaviorSanitizer, it should be supported on this platform")
    set(TEST_PROGRAM "int main() { return 0; }")

    # Check if UndefinedBehaviorSanitizer works at link time
    set(CMAKE_REQUIRED_FLAGS "-fsanitize=undefined")
    set(CMAKE_REQUIRED_LINK_OPTIONS "-fsanitize=undefined")
    check_cxx_source_compiles("${TEST_PROGRAM}" HAS_UBSAN_LINK_SUPPORT)

    if(HAS_UBSAN_LINK_SUPPORT)
      message(STATUS "UndefinedBehaviorSanitizer is supported at both compile and link time.")
      set(SUPPORTS_UBSAN ON)
    else()
      message(WARNING "UndefinedBehaviorSanitizer is NOT supported at link time.")
      set(SUPPORTS_UBSAN OFF)
    endif()
  else()
    set(SUPPORTS_UBSAN OFF)
  endif()

  if((CMAKE_CXX_COMPILER_ID MATCHES ".*Clang.*" OR CMAKE_CXX_COMPILER_ID MATCHES ".*GNU.*") AND WIN32)
    set(SUPPORTS_ASAN OFF)
  else()
    if (NOT WIN32)
      message(STATUS "Sanity checking AddressSanitizer, it should be supported on this platform")
      set(TEST_PROGRAM "int main() { return 0; }")

      # Check if AddressSanitizer works at link time
      set(CMAKE_REQUIRED_FLAGS "-fsanitize=address")
      set(CMAKE_REQUIRED_LINK_OPTIONS "-fsanitize=address")
      check_cxx_source_compiles("${TEST_PROGRAM}" HAS_ASAN_LINK_SUPPORT)

      if(HAS_ASAN_LINK_SUPPORT)
        message(STATUS "AddressSanitizer is supported at both compile and link time.")
        set(SUPPORTS_ASAN ON)
      else()
        message(WARNING "AddressSanitizer is NOT supported at link time.")
        set(SUPPORTS_ASAN OFF)
      endif()
    else()
      set(SUPPORTS_ASAN ON)
    endif()
  endif()
endmacro()

macro(MyTinySTL_setup_options)
  option(MyTinySTL_ENABLE_HARDENING "Enable hardening" ON)
  option(MyTinySTL_ENABLE_COVERAGE "Enable coverage reporting" OFF)
  cmake_dependent_option(
    MyTinySTL_ENABLE_GLOBAL_HARDENING
    "Attempt to push hardening options to built dependencies"
    ON
    MyTinySTL_ENABLE_HARDENING
    OFF)

  MyTinySTL_supports_sanitizers()

  if(NOT PROJECT_IS_TOP_LEVEL OR MyTinySTL_PACKAGING_MAINTAINER_MODE)
    option(MyTinySTL_ENABLE_IPO "Enable IPO/LTO" OFF)
    option(MyTinySTL_WARNINGS_AS_ERRORS "Treat Warnings As Errors" OFF)
    option(MyTinySTL_ENABLE_USER_LINKER "Enable user-selected linker" OFF)
    option(MyTinySTL_ENABLE_SANITIZER_ADDRESS "Enable address sanitizer" OFF)
    option(MyTinySTL_ENABLE_SANITIZER_LEAK "Enable leak sanitizer" OFF)
    option(MyTinySTL_ENABLE_SANITIZER_UNDEFINED "Enable undefined sanitizer" OFF)
    option(MyTinySTL_ENABLE_SANITIZER_THREAD "Enable thread sanitizer" OFF)
    option(MyTinySTL_ENABLE_SANITIZER_MEMORY "Enable memory sanitizer" OFF)
    option(MyTinySTL_ENABLE_UNITY_BUILD "Enable unity builds" OFF)
    option(MyTinySTL_ENABLE_CLANG_TIDY "Enable clang-tidy" OFF)
    option(MyTinySTL_ENABLE_CPPCHECK "Enable cpp-check analysis" OFF)
    option(MyTinySTL_ENABLE_PCH "Enable precompiled headers" OFF)
    option(MyTinySTL_ENABLE_CACHE "Enable ccache" OFF)
  else()
    option(MyTinySTL_ENABLE_IPO "Enable IPO/LTO" ON)
    option(MyTinySTL_WARNINGS_AS_ERRORS "Treat Warnings As Errors" ON)
    option(MyTinySTL_ENABLE_USER_LINKER "Enable user-selected linker" OFF)
    option(MyTinySTL_ENABLE_SANITIZER_ADDRESS "Enable address sanitizer" ${SUPPORTS_ASAN})
    option(MyTinySTL_ENABLE_SANITIZER_LEAK "Enable leak sanitizer" OFF)
    option(MyTinySTL_ENABLE_SANITIZER_UNDEFINED "Enable undefined sanitizer" ${SUPPORTS_UBSAN})
    option(MyTinySTL_ENABLE_SANITIZER_THREAD "Enable thread sanitizer" OFF)
    option(MyTinySTL_ENABLE_SANITIZER_MEMORY "Enable memory sanitizer" OFF)
    option(MyTinySTL_ENABLE_UNITY_BUILD "Enable unity builds" OFF)
    option(MyTinySTL_ENABLE_CLANG_TIDY "Enable clang-tidy" ON)
    option(MyTinySTL_ENABLE_CPPCHECK "Enable cpp-check analysis" ON)
    option(MyTinySTL_ENABLE_PCH "Enable precompiled headers" OFF)
    option(MyTinySTL_ENABLE_CACHE "Enable ccache" ON)
  endif()

  if(NOT PROJECT_IS_TOP_LEVEL)
    mark_as_advanced(
      MyTinySTL_ENABLE_IPO
      MyTinySTL_WARNINGS_AS_ERRORS
      MyTinySTL_ENABLE_USER_LINKER
      MyTinySTL_ENABLE_SANITIZER_ADDRESS
      MyTinySTL_ENABLE_SANITIZER_LEAK
      MyTinySTL_ENABLE_SANITIZER_UNDEFINED
      MyTinySTL_ENABLE_SANITIZER_THREAD
      MyTinySTL_ENABLE_SANITIZER_MEMORY
      MyTinySTL_ENABLE_UNITY_BUILD
      MyTinySTL_ENABLE_CLANG_TIDY
      MyTinySTL_ENABLE_CPPCHECK
      MyTinySTL_ENABLE_COVERAGE
      MyTinySTL_ENABLE_PCH
      MyTinySTL_ENABLE_CACHE)
  endif()

  MyTinySTL_check_libfuzzer_support(LIBFUZZER_SUPPORTED)
  if(LIBFUZZER_SUPPORTED AND (MyTinySTL_ENABLE_SANITIZER_ADDRESS OR MyTinySTL_ENABLE_SANITIZER_THREAD OR MyTinySTL_ENABLE_SANITIZER_UNDEFINED))
    set(DEFAULT_FUZZER ON)
  else()
    set(DEFAULT_FUZZER OFF)
  endif()

  option(MyTinySTL_BUILD_FUZZ_TESTS "Enable fuzz testing executable" ${DEFAULT_FUZZER})

endmacro()

macro(MyTinySTL_global_options)
  if(MyTinySTL_ENABLE_IPO)
    include(cmake/InterproceduralOptimization.cmake)
    MyTinySTL_enable_ipo()
  endif()

  MyTinySTL_supports_sanitizers()

  if(MyTinySTL_ENABLE_HARDENING AND MyTinySTL_ENABLE_GLOBAL_HARDENING)
    include(cmake/Hardening.cmake)
    if(NOT SUPPORTS_UBSAN 
       OR MyTinySTL_ENABLE_SANITIZER_UNDEFINED
       OR MyTinySTL_ENABLE_SANITIZER_ADDRESS
       OR MyTinySTL_ENABLE_SANITIZER_THREAD
       OR MyTinySTL_ENABLE_SANITIZER_LEAK)
      set(ENABLE_UBSAN_MINIMAL_RUNTIME FALSE)
    else()
      set(ENABLE_UBSAN_MINIMAL_RUNTIME TRUE)
    endif()
    message("${MyTinySTL_ENABLE_HARDENING} ${ENABLE_UBSAN_MINIMAL_RUNTIME} ${MyTinySTL_ENABLE_SANITIZER_UNDEFINED}")
    MyTinySTL_enable_hardening(MyTinySTL_options ON ${ENABLE_UBSAN_MINIMAL_RUNTIME})
  endif()
endmacro()

macro(MyTinySTL_local_options)
  if(PROJECT_IS_TOP_LEVEL)
    include(cmake/StandardProjectSettings.cmake)
  endif()

  add_library(MyTinySTL_warnings INTERFACE)
  add_library(MyTinySTL_options INTERFACE)

  include(cmake/CompilerWarnings.cmake)
  MyTinySTL_set_project_warnings(
    MyTinySTL_warnings
    ${MyTinySTL_WARNINGS_AS_ERRORS}
    ""
    ""
    ""
    "")

  if(MyTinySTL_ENABLE_USER_LINKER)
    include(cmake/Linker.cmake)
    MyTinySTL_configure_linker(MyTinySTL_options)
  endif()

  include(cmake/Sanitizers.cmake)
  MyTinySTL_enable_sanitizers(
    MyTinySTL_options
    ${MyTinySTL_ENABLE_SANITIZER_ADDRESS}
    ${MyTinySTL_ENABLE_SANITIZER_LEAK}
    ${MyTinySTL_ENABLE_SANITIZER_UNDEFINED}
    ${MyTinySTL_ENABLE_SANITIZER_THREAD}
    ${MyTinySTL_ENABLE_SANITIZER_MEMORY})

  set_target_properties(MyTinySTL_options PROPERTIES UNITY_BUILD ${MyTinySTL_ENABLE_UNITY_BUILD})

  if(MyTinySTL_ENABLE_PCH)
    target_precompile_headers(
      MyTinySTL_options
      INTERFACE
      <vector>
      <string>
      <utility>)
  endif()

  if(MyTinySTL_ENABLE_CACHE)
    include(cmake/Cache.cmake)
    MyTinySTL_enable_cache()
  endif()

  include(cmake/StaticAnalyzers.cmake)
  if(MyTinySTL_ENABLE_CLANG_TIDY)
    MyTinySTL_enable_clang_tidy(MyTinySTL_options ${MyTinySTL_WARNINGS_AS_ERRORS})
  endif()

  if(MyTinySTL_ENABLE_CPPCHECK)
    MyTinySTL_enable_cppcheck(${MyTinySTL_WARNINGS_AS_ERRORS} "" # override cppcheck options
    )
  endif()

  if(MyTinySTL_ENABLE_COVERAGE)
    include(cmake/Tests.cmake)
    MyTinySTL_enable_coverage(MyTinySTL_options)
  endif()

  if(MyTinySTL_WARNINGS_AS_ERRORS)
    check_cxx_compiler_flag("-Wl,--fatal-warnings" LINKER_FATAL_WARNINGS)
    if(LINKER_FATAL_WARNINGS)
      # This is not working consistently, so disabling for now
      # target_link_options(MyTinySTL_options INTERFACE -Wl,--fatal-warnings)
    endif()
  endif()

  if(MyTinySTL_ENABLE_HARDENING AND NOT MyTinySTL_ENABLE_GLOBAL_HARDENING)
    include(cmake/Hardening.cmake)
    if(NOT SUPPORTS_UBSAN 
       OR MyTinySTL_ENABLE_SANITIZER_UNDEFINED
       OR MyTinySTL_ENABLE_SANITIZER_ADDRESS
       OR MyTinySTL_ENABLE_SANITIZER_THREAD
       OR MyTinySTL_ENABLE_SANITIZER_LEAK)
      set(ENABLE_UBSAN_MINIMAL_RUNTIME FALSE)
    else()
      set(ENABLE_UBSAN_MINIMAL_RUNTIME TRUE)
    endif()
    MyTinySTL_enable_hardening(MyTinySTL_options OFF ${ENABLE_UBSAN_MINIMAL_RUNTIME})
  endif()

endmacro()
