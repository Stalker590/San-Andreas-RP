cmake_minimum_required(VERSION 3.20)
project(sarp_bridge VERSION 1.2.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

add_compile_options(
    -Wall
    -Wextra
    -Werror
    -Wpedantic
    -fPIC
)

find_package(Threads REQUIRED)
find_package(CURL REQUIRED)

set(SARP_BRIDGE_SOURCES
    src/cp1251_transcoder.cpp
    src/sa_mapping_registry.cpp
    src/http_worker_pool.cpp
    src/sarp_bridge_component.cpp
)

add_library(sarp_bridge SHARED ${SARP_BRIDGE_SOURCES})

target_include_directories(sarp_bridge PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}/include
    ${CMAKE_CURRENT_SOURCE_DIR}/src
)

target_link_libraries(sarp_bridge PRIVATE
    Threads::Threads
    CURL::libcurl
)
