add_executable(execModelTests main.cpp)

set(AVAILABLE_ID "12345")
set(AVAILABLE_ID2 "67890")
set(GEOTRANS_DATA_DIR "${CTestIntegration_SOURCE_DIR}/data")
# run_dual_exec_test(
#   TEST_NAME        <name>
#   EXEC_A           <target_or_path>
#   EXEC_B           <target_or_path>
#   [ARGS_A          <arg1> <arg2> ...]
#   [ARGS_B          <arg1> <arg2> ...]
#   [CMAKE_VARS      <VAR=value> ...]
#   [WORKING_DIR     <dir>]
#   [TIMEOUT         <seconds>]
#   [FILES           <file1> <file2> ...]  # Optionnel : fichiers à copier dans WORKING_DIR avant le test
#   [RESOURCE_GROUPS  <group1> <group2> ...]  # Optionnel : groupes de ressources à utiliser pour ce test
# )
macro(run_dual_exec_test)
    cmake_parse_arguments(
        RDE_ARG
        ""
        "TEST_NAME;EXEC_A;EXEC_B;WORKING_DIR;TIMEOUT"
        "ARGS_A;ARGS_B;CMAKE_VARS;FILES;RESOURCE_GROUPS"
        ${ARGN}
    )

    # --- Validation ---
    if(NOT RDE_ARG_TEST_NAME)
        message(FATAL_ERROR "run_dual_exec_test: TEST_NAME is required")
    endif()
    if(NOT RDE_ARG_EXEC_A)
        message(FATAL_ERROR "run_dual_exec_test: EXEC_A is required")
    endif()
    if(NOT RDE_ARG_EXEC_B)
        message(FATAL_ERROR "run_dual_exec_test: EXEC_B is required")
    endif()

    # --- Résolution des chemins ---
    # Si c'est une target CMake connue, on récupère son chemin via LOCATION
    if(TARGET ${RDE_ARG_EXEC_A})
        set(_exec_a "$<TARGET_FILE:${RDE_ARG_EXEC_A}>")
    else()
        set(_exec_a "${RDE_ARG_EXEC_A}")
    endif()

    if(TARGET ${RDE_ARG_EXEC_B})
        set(_exec_b "$<TARGET_FILE:${RDE_ARG_EXEC_B}>")
    else()
        set(_exec_b "${RDE_ARG_EXEC_B}")
    endif()

    # --- Sérialisation des arguments pour le script bash ---
    string(JOIN ";" _args_a_str ${RDE_ARG_ARGS_A})
    string(JOIN ";" _args_b_str ${RDE_ARG_ARGS_B})

    # --- Capture des variables CMake passées via -D ---
    # Ex : CMAKE_VARS "TEST_STRATEGY=FILE" "LOG_LEVEL=DEBUG"
    set(_cmake_vars_str "")
    foreach(_var ${RDE_ARG_CMAKE_VARS})
        string(APPEND _cmake_vars_str "${_var};")
    endforeach()

    foreach(_file ${RDE_ARG_FILES})
        get_filename_component(_file_name ${_file} NAME)
        string(REGEX REPLACE "\.in$" "" _output_name ${_file_name})
        if(_file_name STREQUAL _output_name)
            message(FATAL_ERROR "run_dual_exec_test: FILES entry '${_file}' must end with '.in'")
        endif()
        configure_file(${_file} ${RDE_ARG_WORKING_DIR}/${_output_name})
    endforeach()

    # --- Chemin du script bash ---
    set(_script "${CTestIntegration_SOURCE_DIR}/script/run_integration.sh")

    if(NOT EXISTS "${_script}")
        message(FATAL_ERROR "run_dual_exec_test: script not found at ${_script}")
    endif()

    # --- Enregistrement CTest ---
    add_test(
        NAME    "${RDE_ARG_TEST_NAME}"
        COMMAND bash "${_script}"
                    "${_exec_a}"
                    "${_exec_b}"
                    "${_args_a_str}"
                    "${_args_b_str}"
                    "${_cmake_vars_str}"
        WORKING_DIRECTORY "${RDE_ARG_WORKING_DIR}"
    )

    # --- Propriétés du test ---
    if(RDE_ARG_TIMEOUT)
        set_tests_properties("${RDE_ARG_TEST_NAME}" PROPERTIES
            TIMEOUT "${RDE_ARG_TIMEOUT}"
        )
    endif()

    list(APPEND RDE_ARG_CMAKE_VARS "MSPCCS_DATA=${GEOTRANS_DATA_DIR}")
    list(APPEND RDE_ARG_CMAKE_VARS "NDDS_QOS_PROFILES=PATH_TO_QOS_PROFILES")

    # --- Injection des variables -D dans l'environnement du test ---
    foreach(_var ${RDE_ARG_CMAKE_VARS})
        string(REGEX MATCH "^([^=]+)=(.*)$" _match "${_var}")
        if(_match)
            set_property(TEST "${RDE_ARG_TEST_NAME}" APPEND PROPERTY
                ENVIRONMENT "${CMAKE_MATCH_1}=${CMAKE_MATCH_2}"
            )
        endif()
    endforeach()

    # if(RDE_ARG_RESOURCE_GROUPS)
    #     message(STATUS "Assigning test '${RDE_ARG_TEST_NAME}' to resource groups: ${RDE_ARG_RESOURCE_GROUPS}")
    #     set_property(TEST "${RDE_ARG_TEST_NAME}" APPEND PROPERTY
    #         RESOURCE_GROUPS "${RDE_ARG_RESOURCE_GROUPS}"
    #     )
    # endif()

    # Nettoyage des variables locales (bonne pratique dans une macro)
    unset(_exec_a)
    unset(_exec_b)
    unset(_args_a_str)
    unset(_args_b_str)
    unset(_cmake_vars_str)
    unset(_script)
    unset(_var)
    unset(_match)
endmacro()

# set(CTEST_RESOURCE_SPEC_FILE "${CTestIntegration_SOURCE_DIR}/exec/resources.json" CACHE STRING "Path to the resource specification file for CTest"  FORCE)

run_dual_exec_test(
    TEST_NAME       my_integration_test
    EXEC_A          execModel          # target CMake
    EXEC_B          execModelTests          # target CMake
    ARGS_A          --port 5000 --mode server
    ARGS_B          --port 5000 --mode client
    CMAKE_VARS      TEST_STRATEGY=FILE
                    LOG_LEVEL=DEBUG
    WORKING_DIR     ${CTestIntegration_SOURCE_DIR}/exec/
    TIMEOUT         30
    FILES           ${CTestIntegration_SOURCE_DIR}/exec/Test.ini.in
)

# set_property(TEST "my_integration_test" PROPERTY RESOURCE_GROUPS
#     "2,gpus:2"
#     "gpus:4,crypto_chips:2"
# )