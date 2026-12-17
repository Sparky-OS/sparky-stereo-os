# SPDX-License-Identifier: MIT
cmake_minimum_required(VERSION 3.20)
project(frames CXX)
find_package(Qt6 REQUIRED COMPONENTS Gui)
add_executable(frames frames.cpp)
target_link_libraries(frames Qt6::Gui)
