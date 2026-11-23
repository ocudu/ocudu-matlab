# SPDX-FileCopyrightText: Copyright (C) 2021-2026 Software Radio Systems Limited
# SPDX-License-Identifier: BSD-3-Clause-Open-MPI

file(MAKE_DIRECTORY ${CMAKE_CURRENT_BINARY_DIR}/test_data)
set(TEST_DATA_DIR ${CMAKE_CURRENT_BINARY_DIR}/test_data)

set_directory_properties(PROPERTIES LABELS "phy")

include_directories(
    ${CMAKE_SOURCE_DIR}/tests/unittests/phy/upper/channel_processors/pusch
    ${CMAKE_SOURCE_DIR}/tests/unittests/phy/support)

add_executable(pusch_decoder_vectortest pusch_decoder_vectortest.cpp)
set(PUSCH_DECODER_LIBRARIES ocudu_channel_processors ocudulog ocudu_upper_phy_support)

if (ENABLE_PUSCH_HWACC)
    set_source_files_properties(pusch_decoder_vectortest.cpp PROPERTIES COMPILE_DEFINITIONS "HWACC_PUSCH_ENABLED")
    list(APPEND PUSCH_DECODER_LIBRARIES ocudu_hal_pusch)
endif (ENABLE_PUSCH_HWACC)

target_link_libraries(pusch_decoder_vectortest ${PUSCH_DECODER_LIBRARIES})
add_test_vector(pusch_decoder_vectortest pusch_decoder_test_data.tar.gz "-e0 -i2")
add_test(pusch_decoder_early_stop_vectortest pusch_decoder_vectortest -e1 -i6)

add_executable(pusch_demodulator_vectortest pusch_demodulator_vectortest.cpp)
target_include_directories(pusch_demodulator_vectortest PRIVATE ${CMAKE_SOURCE_DIR}/tests/test_doubles/utils)
target_link_libraries(pusch_demodulator_vectortest
        ocudu_pusch_demodulator
        ocudu_channel_equalizer
        ocudu_channel_modulation
        ocudu_dft
        ocudu_phy_support
        ocudulog
        ocudu_upper_phy_support
        ocudu_sequence_generators
        ocudu_transform_precoding
        gtest
        gtest_main)
add_test_vector(pusch_demodulator_vectortest pusch_demodulator_test_data.tar.gz "" "MVP-FUNC-PHY-16-15")

add_executable(pusch_processor_vectortest pusch_processor_vectortest.cpp)
set(PUSCH_PROCESSOR_LIBRARIES ocudu_channel_equalizer
        ocudu_channel_processors
        ocudu_phy_support
        ocudulog
        ocudu_upper_phy_support
        ocudu_transform_precoding
        gtest
        gtest_main)

if (ENABLE_PUSCH_HWACC)
    set_source_files_properties(pusch_processor_vectortest.cpp PROPERTIES COMPILE_DEFINITIONS "HWACC_PUSCH_ENABLED")
    list(APPEND PUSCH_PROCESSOR_LIBRARIES ocudu_hal_pusch)
endif (ENABLE_PUSCH_HWACC)

target_link_libraries(pusch_processor_vectortest ${PUSCH_PROCESSOR_LIBRARIES})
add_test_vector(pusch_processor_vectortest pusch_processor_test_data.tar.gz "" "MVP-FUNC-MIMO-16-4;MVP-FUNC-MIMO-16-5")

add_executable(ulsch_demultiplex_vectortest ulsch_demultiplex_vectortest.cpp)
target_link_libraries(ulsch_demultiplex_vectortest ocudu_channel_processors ocudu_channel_coding gtest gtest_main)
add_test_vector(ulsch_demultiplex_vectortest ulsch_demultiplex_test_data.tar.gz "")
