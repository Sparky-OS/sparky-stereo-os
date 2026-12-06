# SPDX-License-Identifier: MIT
cmake_minimum_required(VERSION 3.20)
project(media-probe CXX)
find_package(ECM REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})
find_package(Qt6 REQUIRED COMPONENTS Core Gui)
find_package(KF6 REQUIRED COMPONENTS KIO Service FileMetaData CoreAddons)
add_executable(media-probe probe.cpp)
target_link_libraries(media-probe Qt6::Gui KF6::KIOCore KF6::KIOGui KF6::Service KF6::FileMetaData KF6::CoreAddons)
