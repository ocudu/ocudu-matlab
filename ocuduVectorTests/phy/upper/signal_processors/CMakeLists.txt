# SPDX-FileCopyrightText: Copyright (C) 2021-2026 Software Radio Systems Limited
# SPDX-License-Identifier: BSD-3-Clause-Open-MPI

file(MAKE_DIRECTORY ${CMAKE_CURRENT_BINARY_DIR}/test_data)
set(TEST_DATA_DIR ${CMAKE_CURRENT_BINARY_DIR}/test_data)

set_directory_properties(PROPERTIES LABELS "phy")

include_directories(${CMAKE_SOURCE_DIR}/tests/unittests/phy/support)

add_executable(prs_generator_vectortest prs/prs_generator_vectortest.cpp)
target_link_libraries(prs_generator_vectortest ocudu_prs_generator ocudu_ran ocuduvec ocudu_sequence_generators ocudu_channel_precoder ocudulog gtest gtest_main)
add_test_vector(prs_generator_vectortest prs/prs_generator_test_data.tar.gz "")

add_executable(ptrs_pdsch_generator_vectortest ptrs/ptrs_pdsch_generator_vectortest.cpp)
target_link_libraries(ptrs_pdsch_generator_vectortest ocudu_ptrs_generator ocudu_ran ocudu_phy_support
        ocuduvec ocudu_sequence_generators ocudu_channel_precoder ocudulog gtest gtest_main)
add_test_vector(ptrs_pdsch_generator_vectortest ptrs/ptrs_pdsch_generator_test_data.tar.gz "")

add_executable(srs_estimator_vectortest
        srs/srs_estimator_logger_test.cpp
        srs/srs_estimator_vectortest.cpp)
target_link_libraries(srs_estimator_vectortest ocudu_srs_estimator ocudu_dft ocudu_phy_support ocuduvec ocudu_sequence_generators ocudulog gtest gtest_main)
add_test_vector(srs_estimator_vectortest srs/srs_estimator_test_data.tar.gz "" "MVP-FUNC-PHY-16-3;MVP-FUNC-PHY-16-4;MVP-FUNC-PHY-16-5")
target_include_directories(srs_estimator_vectortest PRIVATE ${CMAKE_SOURCE_DIR}/tests/unittests/phy/upper/signal_processors/srs ${CMAKE_SOURCE_DIR}/tests/test_doubles/utils)

add_executable(dmrs_pbch_processor_vectortest ssb/dmrs_pbch_processor_vectortest.cpp)
target_link_libraries(dmrs_pbch_processor_vectortest ocudu_ssb_generators ocuduvec ocudu_sequence_generators ocudulog gtest gtest_main)
add_test_vector(dmrs_pbch_processor_vectortest ssb/dmrs_pbch_processor_test_data.tar.gz "")

add_executable(dmrs_pdcch_processor_vectortest pdcch/dmrs_pdcch_processor_vectortest.cpp)
target_link_libraries(dmrs_pdcch_processor_vectortest
        ocudu_dmrs_pdcch
        ocudu_ran
        ocudu_phy_support
        ocuduvec
        ocudu_sequence_generators
        ocudu_channel_precoder
        ocudulog
        gtest
        gtest_main)
add_test_vector(dmrs_pdcch_processor_vectortest pdcch/dmrs_pdcch_processor_test_data.tar.gz "")

add_executable(dmrs_pdsch_processor_vectortest pdsch/dmrs_pdsch_processor_vectortest.cpp)
target_link_libraries(dmrs_pdsch_processor_vectortest
        ocudu_dmrs_pdsch
        ocudu_ran
        ocudu_phy_support
        ocuduvec
        ocudu_sequence_generators
        ocudu_channel_precoder
        ocudulog
        gtest
        gtest_main)
add_test_vector(dmrs_pdsch_processor_vectortest pdsch/dmrs_pdsch_processor_test_data.tar.gz "" "DU-PHY-5")

add_executable(dmrs_pucch_estimator_vectortest pucch/dmrs_pucch_estimator_vectortest.cpp)
target_link_libraries(dmrs_pucch_estimator_vectortest ocudu_dmrs_pucch ocudu_channel_estimator ocudu_dft ocuduvec
    ocudu_sequence_generators ocudulog ocudu_support gtest gtest_main)
add_test_vector(dmrs_pucch_estimator_vectortest pucch/dmrs_pucch_estimator_test_data.tar.gz "" "DU-PHY-3")

add_executable(dmrs_pusch_estimator_vectortest pusch/dmrs_pusch_estimator_vectortest.cpp)
target_link_libraries(dmrs_pusch_estimator_vectortest
    ocudu_dmrs_pusch
    ocudu_channel_estimator
    ocudu_dft
    ocudu_sequence_generators
    ocudu_phy_support
    ocuduvec
    ocudulog
    gtest
    gtest_main
)
add_test_vector(dmrs_pusch_estimator_vectortest pusch/dmrs_pusch_estimator_test_data.tar.gz "" "DU-PHY-6")

add_executable(nzp_csi_rs_generator_vectortest nzp_csi_rs/nzp_csi_rs_generator_vectortest.cpp)
target_link_libraries(nzp_csi_rs_generator_vectortest ocudu_nzp_csi_rs_generator ocuduvec ocudu_sequence_generators ocudulog
        ocudu_upper_phy_support ocudu_phy_support gtest gtest_main ocudu_channel_precoder)
add_test_vector(nzp_csi_rs_generator_vectortest nzp_csi_rs/nzp_csi_rs_generator_test_data.tar.gz "")

add_executable(port_channel_estimator_vectortest channel_estimator/port_channel_estimator_vectortest.cpp)
target_link_libraries(port_channel_estimator_vectortest ocudu_channel_estimator ocudu_dft ocudulog gtest gtest_main)
add_test_vector(port_channel_estimator_vectortest channel_estimator/port_channel_estimator_test_data.tar.gz "")

if (TARGET Eigen3::Eigen)
    add_executable(doa_estimator_vectortest srs/doa_estimator_vectortest.cpp)
    target_include_directories(doa_estimator_vectortest PRIVATE ${CMAKE_SOURCE_DIR}/lib/phy/upper/signal_processors/srs)
    target_link_libraries(doa_estimator_vectortest ocudu_doa_estimator ocudulog gtest gtest_main)
    add_test_vector(doa_estimator_vectortest srs/doa_estimator_test_data.tar.gz "" "MVP-FUNC-POS-16-3-c")
endif (TARGET Eigen3::Eigen)
