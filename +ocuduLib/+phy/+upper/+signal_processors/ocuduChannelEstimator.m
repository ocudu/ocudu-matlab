%ocuduChannelEstimator channel estimation.
%   [CHANNELESTRG, NOISEEST, RSRP, EPRE, TIMEALIGNMENT, CFO] = ocuduChannelEstimator(RECEIVEDRG, PILOTS, BETADMRS, HOP1, HOP2, CONFIG)
%   estimates the channel coefficients for the REs resulting from the provided
%   configuration (see below) from the observations in the resource grid RECEIVEDRG.
%   The estimator supports up to four transmission layers.
%
%   Inputs:
%   RECEIVEDRG - Observed signal samples organized in a resource grid
%   PILOTS     - Multidimensional array of DM-RS pilots (each column represents the pilots carried
%                by a single OFDM symbol, for each layer)
%   BETADMRS   - DM-RS-to-information linear amplitude gain
%   HOP1       - Configuration of the first intraSlot frequency hop (see below)
%   HOP2       - Configuration of the second intraSlot frequency hop (see below)
%   CONFIG     - General configuration (struct with fields scs, subcarrier spacing
%                in hertz, CyclicPrefixDurations, the duration of the CPs in milliseconds,
%                Smoothing, the smoothing strategy, and CFOCompensate, a boolean flag
%                to activate or not the CFO compensation).
%
%   Each hop is configured by a struct with fields
%   DMRSsymbols       - OFDM symbols carrying DM-RS in the first hop (logical mask)
%   DMRSREmask        - REs carrying DM-RS in a dedicated PRB (one logical mask for CDM group)
%   PRBstart          - First PRB dedicated to DM-RS (0-based indexing)
%   nPRBs             - Number of PRBs dedicated to DM-RS
%   maskPRBs          - PRBs dedicated to DM-RS (logical mask)
%   startSymbol       - Index of the OFDM symbol (0-based) corresponding to the
%                       start of the hop
%   nAllocatedSymbols - Number of OFDM symbols allocated to the PUxCH transmission
%                       in the hop
%
%   Outputs:
%   CHANNELESTRG   - Estimated channel coefficients organized in a resource grid
%   NOISEEST       - Estimated noise variance
%   RSRP           - Estimated reference-signal received power
%   EPRE           - Average receive-side energy per reference-signal resource
%                    element (including noise)
%   TIMEALIGNMENT  - Time alignment estimation (delay of the strongest tap)
%   CFO            - Carrier Frequency Offset

% SPDX-FileCopyrightText: Copyright (C) 2021-2026 Software Radio Systems Limited
% SPDX-License-Identifier: BSD-3-Clause-Open-MPI
% Portions of this file may implement 3GPP specifications, which may be subject
% to additional licensing requirements.

function [channelEstRG, noiseEst, rsrp, epre, timeAlignment, cfo] = ...
    ocuduChannelEstimator(receivedRG, pilots, betaDMRS, hop1, hop2, config)

    if (~isfield(config, 'Version') || isequal(config.Version, 1))
        [channelEstRG, noiseEst, rsrp, epre, timeAlignment, cfo] = ...
            channelestimator_v1(receivedRG, pilots, betaDMRS, hop1, hop2, config);
    else
        error('ocudu_matlab:ocuduChannelEstimator', 'Unknown channel estimator version %d', config.Version);
    end
