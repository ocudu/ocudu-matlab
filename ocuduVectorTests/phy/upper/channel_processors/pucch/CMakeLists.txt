# SPDX-FileCopyrightText: Copyright (C) 2021-2026 Software Radio Systems Limited
# SPDX-License-Identifier: BSD-3-Clause-Open-MPI

file(MAKE_DIRECTORY ${CMAKE_CURRENT_BINARY_DIR}/test_data)
set(TEST_DATA_DIR ${CMAKE_CURRENT_BINARY_DIR}/test_data)

set_directory_properties(PROPERTIES LABELS "phy")

include_directories(
    ${CMAKE_SOURCE_DIR}/tests/unittests/phy/support
    ${CMAKE_SOURCE_DIR}/tests/unittests/phy/upper/channel_processors/pucch)

add_executable(pucch_demodulator_format2_vectortest pucch_demodulator_format2_vectortest.cpp)
target_link_libraries(pucch_demodulator_format2_vectortest
        ocudu_channel_equalizer
        ocudu_channel_processors
        ocudu_dft
        ocudu_phy_support
        ocudu_transform_precoding
        ocudu_upper_phy_support
        ocudulog
        gtest
        gtest_main)
add_test_vector(pucch_demodulator_format2_vectortest pucch_demodulator_format2_test_data.tar.gz "")

add_executable(pucch_demodulator_format3_vectortest pucch_demodulator_format3_vectortest.cpp)
target_link_libraries(pucch_demodulator_format3_vectortest
        ocudu_channel_equalizer
        ocudu_channel_processors
        ocudu_dft
        ocudu_phy_support
        ocudu_transform_precoding
        ocudu_upper_phy_support
        ocudulog
        gtest
        gtest_main)
add_test_vector(pucch_demodulator_format3_vectortest pucch_demodulator_format3_test_data.tar.gz "")

add_executable(pucch_demodulator_format4_vectortest pucch_demodulator_format4_vectortest.cpp)
target_link_libraries(pucch_demodulator_format4_vectortest
        ocudu_channel_equalizer
        ocudu_channel_processors
        ocudu_dft
        ocudu_phy_support
        ocudu_transform_precoding
        ocudu_upper_phy_support
        ocudulog
        gtest
        gtest_main)
add_test_vector(pucch_demodulator_format4_vectortest pucch_demodulator_format4_test_data.tar.gz "")

add_executable(pucch_processor_format0_vectortest pucch_processor_format0_vectortest.cpp)
target_link_libraries(pucch_processor_format0_vectortest
        ocudu_channel_equalizer
        ocudu_channel_processors
        ocudu_dft
        ocudu_phy_support
        ocudu_transform_precoding
        ocudulog
        gtest
        gtest_main)
add_test_vector(pucch_processor_format0_vectortest pucch_processor_format0_test_data.tar.gz "" "DU-GEN-3;DU-PHY-1")

add_executable(pucch_processor_format1_vectortest pucch_processor_format1_vectortest.cpp)
target_link_libraries(pucch_processor_format1_vectortest
        ocudu_channel_equalizer
        ocudu_channel_processors
        ocudu_dft
        ocudu_phy_support
        ocudu_transform_precoding
        ocudulog
        gtest
        gtest_main)
add_test_vector(pucch_processor_format1_vectortest pucch_processor_format1_test_data.tar.gz "" "DU-GEN-3;DU-PHY-1")

add_executable(pucch_processor_format2_vectortest pucch_processor_format2_vectortest.cpp)
target_link_libraries(pucch_processor_format2_vectortest
        ocudu_channel_processors
        ocudu_channel_equalizer
        ocudu_dft
        ocudu_phy_support
        ocudu_transform_precoding
        gtest
        gtest_main)
add_test(pucch_processor_format2_vectortest pucch_processor_format2_vectortest)
add_test_vector(pucch_processor_format2_vectortest pucch_processor_format2_test_data.tar.gz "" "DU-GEN-3;DU-PHY-1")

add_executable(pucch_processor_format3_vectortest pucch_processor_format3_vectortest.cpp)
target_include_directories(pucch_processor_format3_vectortest PRIVATE ${CMAKE_SOURCE_DIR}/tests/test_doubles/utils)
target_link_libraries(pucch_processor_format3_vectortest
        ocudu_channel_processors
        ocudu_channel_equalizer
        ocudu_dft
        ocudu_phy_support
        ocudu_transform_precoding
        gtest
        gtest_main)
add_test(pucch_processor_format3_vectortest pucch_processor_format3_vectortest)
add_test_vector(pucch_processor_format3_vectortest pucch_processor_format3_test_data.tar.gz "" "DU-GEN-3;DU-PHY-1;DU-PHY-3")

add_executable(pucch_processor_format4_vectortest pucch_processor_format4_vectortest.cpp)
target_link_libraries(pucch_processor_format4_vectortest
        ocudu_channel_processors
        ocudu_channel_equalizer
        ocudu_dft
        ocudu_phy_support
        ocudu_transform_precoding
        gtest
        gtest_main)
add_test(pucch_processor_format4_vectortest pucch_processor_format4_vectortest)
add_test_vector(pucch_processor_format4_vectortest pucch_processor_format4_test_data.tar.gz "" "DU-GEN-3;DU-PHY-1;DU-PHY-4")
