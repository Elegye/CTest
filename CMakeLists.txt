cmake_minimum_required(VERSION 3.10)
project(CTestIntegration)

include(CTest)

add_subdirectory(code/execModel)
add_subdirectory(code/execModelTests)