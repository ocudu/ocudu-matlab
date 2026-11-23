# SPDX-FileCopyrightText: Copyright (C) 2021-2026 Software Radio Systems Limited
# SPDX-License-Identifier: BSD-3-Clause-Open-MPI

file(MAKE_DIRECTORY ${CMAKE_CURRENT_BINARY_DIR}/test_data)
set(TEST_DATA_DIR ${CMAKE_CURRENT_BINARY_DIR}/test_data)

set_directory_properties(PROPERTIES LABELS "phy")

include_directories(${CMAKE_SOURCE_DIR}/tests/unittests/phy/support)

add_executable(ofdm_modulator_vectortest ofdm_modulator_vectortest.cpp)
target_link_libraries(ofdm_modulator_vectortest ocudulog
        ocudu_lower_phy_modulation
        ocudu_dft
        gtest
        gtest_main)
add_test_vector(ofdm_modulator_vectortest ofdm_modulator_test_data.tar.gz "")
target_include_directories(ofdm_modulator_vectortest PRIVATE ${CMAKE_SOURCE_DIR}/tests/test_doubles/utils)

add_executable(ofdm_demodulator_vectortest ofdm_demodulator_vectortest.cpp)
target_link_libraries(ofdm_demodulator_vectortest ocudulog
        ocudu_lower_phy_modulation
        ocudu_dft
        gtest
        gtest_main)
add_test_vector(ofdm_demodulator_vectortest ofdm_demodulator_test_data.tar.gz "")
target_include_directories(ofdm_demodulator_vectortest PRIVATE ${CMAKE_SOURCE_DIR}/tests/test_doubles/utils)

add_executable(ofdm_prach_demodulator_vectortest ofdm_prach_demodulator_vectortest.cpp)
target_link_libraries(ofdm_prach_demodulator_vectortest ocudulog
        ocudu_lower_phy_modulation
        ocudu_dft
        ocudu_phy_support
        gtest
        gtest_main)
add_test_vector(ofdm_prach_demodulator_vectortest ofdm_prach_demodulator_test_data.tar.gz "" "MVP-FUNC-PHY-16-2")
target_include_directories(ofdm_prach_demodulator_vectortest PRIVATE ${CMAKE_SOURCE_DIR}/tests/test_doubles/utils)
