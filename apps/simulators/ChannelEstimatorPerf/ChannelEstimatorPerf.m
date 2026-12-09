%ChannelEstimatorPerf PUSCH channel estimator performance bench.
%   CEPSIM = ChannelEstimatorPerf creates a bench object CEPSIM that simulates PUSCH
%   transmissions (one or more UEs, MU-MIMO included) over a fading channel and
%   evaluates a set of channel estimators against the true channel.
%
%   CEPSIM = ChannelEstimatorPerf(NAME, VALUE, ...) also sets the configuration
%   properties (see below).
%
%   Step method syntax
%
%   step(CEPSIM, SNRS, NTRIALS) simulates NTRIALS slots (one independent channel
%   realization per slot) and, for each slot, evaluates all estimators at all the
%   SNR values (dB) in SNRS. The same channel and noise realizations are used for
%   all SNR values and all estimators. Being a MATLAB system object, CEPSIM may be
%   called directly as a function: CEPSIM(SNRS, NTRIALS).
%
%   Note: Successive calls of the step method result in a combined set of results
%   spanning all the provided SNR values (SNR values already simulated are simulated
%   again and overwritten). The random generator is reset to Seed at each call, so
%   the results of an SNR point do not depend on how the SNR values are split among
%   calls. Call the reset method to clear the results without changing the
%   configuration.
%
%   Note: Calling the step method locks the object: the configuration cannot be changed
%   (except for Verbose) until the release method is called, which also clears the
%   results. Saving a locked object also stores the results.
%
%   ChannelEstimatorPerf methods:
%
%   step        - Runs the simulation (see above).
%   release     - Allows property value changes (clears the results).
%   reset       - Clears the results.
%   summary     - Table with the main metrics per estimator and SNR.
%   plot        - Plots the main metrics.
%
%   Transmission model: each UE transmits its layers directly on its antenna ports,
%   with precoding matrix eye(L)/sqrt(L), L being the number of layers of the UE, so
%   that the total transmit power of each UE is one (as in the MU-MIMO tutorial
%   ocuduMUMIMO). All channels are thus effective channels (propagation channel times
%   1/sqrt(L)), which is what a DM-RS-based estimator estimates. The UE power offset
%   UEPowerOffset scales the received power of each UE.
%
%   SNR definition (see SNRDefinition):
%   'total' - SNR per receive antenna with respect to the total received power, i.e.,
%             the sum over the UEs of the nominal received powers 10^(UEPowerOffset/10).
%   'layer' - SNR per receive antenna with respect to the nominal received power of
%             one layer of the first UE, i.e., 10^(UEPowerOffset(1)/10) / L(1).
%   Nominal powers are averages over the fading: the noise variance does not depend
%   on the channel realization.
%
%   ChannelEstimatorPerf properties (nontunable):
%
%   SubcarrierSpacing       - Subcarrier spacing in kHz (15, 30).
%   NSizeGrid               - Resource grid size (and BWP size) in PRBs.
%   PRBSet                  - Allocated PRBs (0-based, any pattern unless TransformPrecoding).
%   SymbolAllocation        - First allocated OFDM symbol and number of allocated symbols.
%   Modulation              - Data modulation ('pi/2-BPSK', 'QPSK', '16QAM', '64QAM', '256QAM').
%   DMRSTypeAPosition       - Position of the first DM-RS symbol (2, 3).
%   DMRSAdditionalPosition  - Number of additional DM-RS positions (0...3).
%   DMRSLength              - DM-RS length (1 single-symbol, 2 double-symbol).
%   NumCDMGroupsWithoutData - Number of DM-RS CDM groups without data (1, 2). It
%                             also sets the DM-RS amplitude gain sqrt(NumCDMGroupsWithoutData).
%   TransformPrecoding      - Transform precoding flag (single UE, single layer only).
%   FrequencyHopping        - Frequency hopping ('neither', 'intraSlot').
%   SecondHopStartPRB       - First PRB of the second hop.
%   EnablePTRS              - PT-RS flag.
%   PTRSTimeDensity         - PT-RS time density (1, 2, 4), CP-OFDM only.
%   PTRSFrequencyDensity    - PT-RS frequency density (2, 4), CP-OFDM only.
%   DMRSPorts               - Cell array with the DM-RS ports of each UE, e.g., {0:3} for
%                             a single UE with 4 layers or {[0 2], [1 3]} for two UEs
%                             with two layers each, sharing both CDM groups.
%   UEDelay                 - Residual delay of each UE in seconds (scalar or one per UE).
%   UECFO                   - CFO of each UE in hertz (scalar or one per UE).
%   UEPowerOffset           - Received power offset of each UE in dB (scalar or one per UE).
%   MaximumDopplerShift     - Maximum Doppler shift of each UE in hertz (scalar or one per UE).
%   NRxAnts                 - Number of receive antennas.
%   DelayProfile            - Channel delay profile ('Flat', 'TDL-A', ..., 'TDL-E',
%                             'TDLA30', 'TDLB100', 'TDLC300', 'TDLC60').
%   DelaySpread             - Delay spread in seconds (TDL-A...TDL-E only).
%   SNRDefinition           - SNR definition ('total', 'layer'), see above.
%   Estimators              - Estimators to test: a cell array of built-in names and/or structs
%                             with fields Name and Function (see below).
%   ToolboxAveragingWindow  - AveragingWindow of the 'nrChannelEstimate' estimator ([] for
%                             the automatic choice of the toolbox).
%   Seed                    - Random generator seed.
%
%   ChannelEstimatorPerf properties (tunable):
%
%   Verbose                 - Print progress information.
%
%   Built-in estimators:
%   'v1-matlab'         - MATLAB reference (ocuduMultiPortChannelEstimator, 'noMEX').
%   'ocudu-average'     - OCUDU C++ estimator via MEX, time-domain strategy 'average'.
%   'ocudu-interpolate' - OCUDU C++ estimator via MEX, time-domain strategy 'interpolate'.
%   'nrChannelEstimate' - 5G Toolbox practical estimator (no TA/CFO/RSRP outputs).
%   The first three support up to 4 layers on ports 0...N-1, single-symbol DM-RS and
%   contiguous PRBs only; they are skipped (with a warning) otherwise.
%
%   Custom estimators: OUT = FCN(RXGRID, CTX), where RXGRID is the K x 14 x NRxAnts
%   received grid and CTX is a struct with fields
%     Carrier   - nrCarrierConfig of the current slot.
%     PUSCH     - Joint nrPUSCHConfig with all the layers of all the UEs: DMRSPortSet lists
%                 all DM-RS ports in increasing order, and the layers are in the same order.
%                 The DM-RS of all the layers are given by nrPUSCHDMRSIndices(Carrier, PUSCH)
%                 and nrPUSCHDMRS(Carrier, PUSCH), the CDM lengths by PUSCH.DMRS.CDMLengths.
%     UEs       - Struct array, one entry per UE, with fields DMRSPorts, RNTI, PTRSPort
%                 (PT-RS port, [] if no PT-RS) and BetaPTRS (PT-RS amplitude gain). The
%                 PT-RS of a UE are those of a copy of PUSCH with NumLayers, NumAntennaPorts,
%                 DMRS.DMRSPortSet, RNTI and PTRS.PTRSPortSet set to the values of the UE
%                 (the PT-RS subcarriers depend on the RNTI).
%     BetaDMRS  - DM-RS amplitude gain (common to all UEs).
%
%   OUT is a struct with fields (missing fields are treated as not estimated: without H,
%   the NMSE and post-equalization SINR metrics are NaN)
%     H             - Channel estimate, K x 14 x NRxAnts x number of layers.
%     NoiseVar      - Noise variance (scalar or one per Rx antenna).
%     RSRP          - RSRP, average per layer and Rx antenna, including BetaDMRS^2.
%     EPRE          - DM-RS EPRE.
%     TimeAlignment - Time alignment in seconds (scalar or one per UE).
%     CFO           - CFO in hertz (scalar or one per UE).
%
%   ChannelEstimatorPerf properties (results, read-only):
%
%   SNRs         - Simulated SNR values (dB), in increasing order.
%   NumTrials    - Number of simulated slots for each SNR value.
%   Results      - Struct array, one entry per estimator, with fields Name, Supported and
%                  the following statistics, accumulated over the trials (see below):
%                  NMSE (nLayers columns, averaged over Rx antennas; MSE normalized by the
%                  nominal channel power of the layer, not by the realization),
%                  NMSEvsSubcarrier (nAllocatedSubcarriers columns, position within the
%                  allocation), NMSEvsSymbol (14 columns),
%                  SINRLoss (nLayers columns, dB): genie minus estimate post-equalization
%                  SINR (MMSE with the true noise variance) in the same realization,
%                  NoiseVar (1 column, estimate),
%                  RSRPError, EPREError (1 column, dB): estimate over true (EPRE measured on
%                  the received DM-RS) in the same realization,
%                  TimeAlignmentError (nUEs columns, s): estimate minus residual delay plus
%                  delay of the strongest path in the realization,
%                  CFOError (nUEs columns, Hz).
%   Truth        - Struct with the true values: NoiseVar (nSNR x 1), CFO (1 x nUEs) and the
%                  statistics GeniePostEqSINR (nLayers columns, dB) and RSRP (1 column).
%   ReferenceMSE - CP-limited reference per-RE MSE for the layers of the first UE
%                  (nSNR x 1), normalized as NMSE. Not a strict bound, see computeReferenceMSE.
%
%   Statistics are structs with fields Sum, SumSq (sum of squares) and Count, each with one
%   row per SNR value: the mean is Sum ./ Count and the RMS value sqrt(SumSq ./ Count).
%   Count only includes the trials in which the quantity was available (e.g., 0 for the
%   channel metrics of an estimator that returns no H, or for non-allocated symbols).

% SPDX-FileCopyrightText: Copyright (C) 2021-2026 Software Radio Systems Limited
% SPDX-License-Identifier: BSD-3-Clause-Open-MPI

classdef ChannelEstimatorPerf < matlab.System
    properties (Constant, Hidden)
        %Number of subcarriers per PRB.
        NRE = 12
        %Number of OFDM symbols per slot.
        NSymb = 14
        %Fraction of the cyclic prefix at which the demodulator FFT window starts.
        CyclicPrefixFraction = 0.5
        %Names of the built-in estimators.
        BuiltInEstimators = {'v1-matlab', 'ocudu-average', 'ocudu-interpolate', 'nrChannelEstimate'}
    end

    properties (Nontunable)
        %Subcarrier spacing in kHz (15, 30).
        SubcarrierSpacing (1, 1) double {mustBeMember(SubcarrierSpacing, [15, 30])} = 30
        %Resource grid size (and BWP size) in PRBs.
        NSizeGrid (1, 1) double {mustBeInteger, mustBeInRange(NSizeGrid, 1, 275)} = 52
        %Allocated PRBs (0-based).
        PRBSet (1, :) double {mustBeInteger, mustBeNonnegative} = 0:51
        %First allocated OFDM symbol and number of allocated OFDM symbols.
        SymbolAllocation (1, 2) double {mustBeInteger, mustBeNonnegative} = [0, 14]
        %Data modulation.
        Modulation (1, :) char {mustBeMember(Modulation, {'pi/2-BPSK', 'QPSK', '16QAM', '64QAM', '256QAM'})} = 'QPSK'
        %Position of the first DM-RS symbol (2, 3).
        DMRSTypeAPosition (1, 1) double {mustBeMember(DMRSTypeAPosition, [2, 3])} = 2
        %Number of additional DM-RS positions (0...3).
        DMRSAdditionalPosition (1, 1) double {mustBeMember(DMRSAdditionalPosition, 0:3)} = 1
        %DM-RS length (1, 2).
        DMRSLength (1, 1) double {mustBeMember(DMRSLength, [1, 2])} = 1
        %Number of DM-RS CDM groups without data (1, 2).
        NumCDMGroupsWithoutData (1, 1) double {mustBeMember(NumCDMGroupsWithoutData, [1, 2])} = 2
        %Transform precoding flag.
        TransformPrecoding (1, 1) logical = false
        %Frequency hopping ('neither', 'intraSlot').
        FrequencyHopping (1, :) char {mustBeMember(FrequencyHopping, {'neither', 'intraSlot'})} = 'neither'
        %First PRB of the second hop.
        SecondHopStartPRB (1, 1) double {mustBeInteger, mustBeNonnegative} = 0
        %PT-RS flag.
        EnablePTRS (1, 1) logical = false
        %PT-RS time density (1, 2, 4).
        PTRSTimeDensity (1, 1) double {mustBeMember(PTRSTimeDensity, [1, 2, 4])} = 1
        %PT-RS frequency density (2, 4).
        PTRSFrequencyDensity (1, 1) double {mustBeMember(PTRSFrequencyDensity, [2, 4])} = 2
        %DM-RS ports of each UE (cell array, one entry per UE).
        DMRSPorts (1, :) cell = {0}
        %Residual delay of each UE in seconds.
        UEDelay (1, :) double {mustBeReal, mustBeFinite} = 0
        %CFO of each UE in hertz.
        UECFO (1, :) double {mustBeReal, mustBeFinite} = 0
        %Received power offset of each UE in dB.
        UEPowerOffset (1, :) double {mustBeReal, mustBeFinite} = 0
        %Maximum Doppler shift of each UE in hertz.
        MaximumDopplerShift (1, :) double {mustBeReal, mustBeNonnegative} = 0
        %Number of receive antennas.
        NRxAnts (1, 1) double {mustBeInteger, mustBePositive} = 1
        %Channel delay profile.
        DelayProfile (1, :) char {mustBeMember(DelayProfile, {'Flat', 'TDL-A', 'TDL-B', 'TDL-C', 'TDL-D', 'TDL-E', ...
            'TDLA30', 'TDLB100', 'TDLC300', 'TDLC60'})} = 'Flat'
        %Delay spread in seconds (TDL-A...TDL-E only).
        DelaySpread (1, 1) double {mustBeReal, mustBeNonnegative} = 30e-9
        %SNR definition ('total', 'layer').
        SNRDefinition (1, :) char {mustBeMember(SNRDefinition, {'total', 'layer'})} = 'total'
        %Estimators to test (built-in names and/or structs with fields Name and Function).
        Estimators (1, :) cell = {'v1-matlab', 'ocudu-average', 'ocudu-interpolate'}
        %AveragingWindow of the 'nrChannelEstimate' estimator ([] for automatic).
        ToolboxAveragingWindow double = []
        %Random generator seed.
        Seed (1, 1) double {mustBeInteger, mustBeNonnegative} = 0
    end % of properties (Nontunable)

    properties
        %Print progress information.
        Verbose (1, 1) logical = true
    end % of properties (tunable)

    properties (SetAccess = private)
        %Simulated SNR values (dB).
        SNRs = []
        %Number of simulated slots for each SNR value.
        NumTrials = []
        %Per-estimator results.
        Results = []
        %True values of the estimated quantities.
        Truth = []
        %CP-limited reference per-RE MSE (not a strict bound).
        ReferenceMSE = []
    end % of properties (SetAccess = private)

    properties (Access = private, Hidden)
        %Slot-independent simulation objects and quantities.
        Setup = []
        %Estimators under test (names, function handles, support flags).
        EstimatorList = []
    end % of properties (Access = private, Hidden)

    methods
        function obj = ChannelEstimatorPerf(varargin)
        %Constructor: sets the properties from NAME-VALUE pairs.
            setProperties(obj, nargin, varargin{:});
        end

        function tbl = summary(obj)
        %summary Table with the main metrics per estimator and SNR.
        %   Columns: NMSE (dB, averaged over the layers), CP-limited reference MSE (dB),
        %   post-equalization SINR loss with respect to the genie (true channel) receiver
        %   (dB, averaged over the layers), noise-variance bias (dB), RSRP bias (dB, mean
        %   over the trials of the estimated-to-true ratio in the same realization), TA bias
        %   and RMSE (ns), CFO bias and RMSE (Hz). TA and CFO are averaged over the UEs (the
        %   RMSE as the root of the averaged mean square error).
            obj.checkResults();

            names = {'Estimator', 'SNR', 'NMSE_dB', 'RefMSE_dB', 'SINRLoss_dB', 'NoiseBias_dB', ...
                'RSRPBias_dB', 'TABias_ns', 'TARMSE_ns', 'CFOBias_Hz', 'CFORMSE_Hz'};
            rows = cell(0, numel(names));

            if ~any([obj.Results.Supported])
                warning('ChannelEstimatorPerf:noEstimator', 'None of the estimators supports this configuration.');
            end

            for iEst = 1:numel(obj.Results)
                res = obj.Results(iEst);
                if (~res.Supported)
                    continue;
                end
                nmse = 10 * log10(mean(statMean(res.NMSE), 2));
                sinrLoss = mean(statMean(res.SINRLoss), 2);
                noiseBias = 10 * log10(statMean(res.NoiseVar) ./ obj.Truth.NoiseVar);
                rsrpBias = statMean(res.RSRPError);
                taBias = mean(statMean(res.TimeAlignmentError), 2) * 1e9;
                taRMSE = sqrt(mean(statMeanSquare(res.TimeAlignmentError), 2)) * 1e9;
                cfoBias = mean(statMean(res.CFOError), 2);
                cfoRMSE = sqrt(mean(statMeanSquare(res.CFOError), 2));
                estRows = [repmat({res.Name}, numel(obj.SNRs), 1), num2cell([obj.SNRs, nmse, ...
                    10 * log10(obj.ReferenceMSE), sinrLoss, noiseBias, rsrpBias, taBias, taRMSE, ...
                    cfoBias, cfoRMSE])];
                rows = [rows; estRows]; %#ok<AGROW>
            end

            tbl = cell2table(rows, 'VariableNames', names);
        end % of function summary(obj)

        function plot(obj, snrIndex)
        %plot Plots the main metrics.
        %   plot(OBJ, SNRINDEX) uses the SNR point OBJ.SNRs(SNRINDEX) for the profiles
        %   versus subcarrier and OFDM symbol (default: last SNR point).
            obj.checkResults();

            if (nargin < 2)
                snrIndex = numel(obj.SNRs);
            end

            res = obj.Results([obj.Results.Supported]);
            names = {res.Name};
            snrs = obj.SNRs;

            fig = figure();
            tiledlayout(fig, 3, 2);

            nexttile;
            hold on;
            for iEst = 1:numel(res)
                plot(snrs, 10 * log10(mean(statMean(res(iEst).NMSE), 2)), '-o');
            end
            plot(snrs, 10 * log10(obj.ReferenceMSE), 'k--');
            hold off; grid on;
            xlabel('SNR (dB)'); ylabel('NMSE (dB)');
            legend([names, {'CP-limited ref.'}], 'Location', 'best');

            nexttile;
            hold on;
            for iEst = 1:numel(res)
                plot(snrs, mean(statMean(res(iEst).SINRLoss), 2), '-o');
            end
            hold off; grid on;
            xlabel('SNR (dB)'); ylabel('SINR loss vs genie (dB)');

            nexttile;
            hold on;
            for iEst = 1:numel(res)
                profile = statMean(res(iEst).NMSEvsSubcarrier);
                plot(10 * log10(profile(snrIndex, :)));
            end
            hold off; grid on;
            xlabel('subcarrier within allocation'); ylabel('NMSE (dB)');
            title(sprintf('SNR = %g dB', snrs(snrIndex)));

            nexttile;
            hold on;
            for iEst = 1:numel(res)
                profile = statMean(res(iEst).NMSEvsSymbol);
                plot(0:obj.NSymb - 1, 10 * log10(profile(snrIndex, :)), '-o');
            end
            hold off; grid on;
            xlabel('OFDM symbol'); ylabel('NMSE (dB)');
            title(sprintf('SNR = %g dB', snrs(snrIndex)));

            nexttile;
            hold on;
            for iEst = 1:numel(res)
                plot(snrs, 10 * log10(statMean(res(iEst).NoiseVar) ./ obj.Truth.NoiseVar), '-o');
            end
            hold off; grid on;
            xlabel('SNR (dB)'); ylabel('noise variance bias (dB)');

            nexttile;
            hold on;
            for iEst = 1:numel(res)
                plot(snrs, sqrt(mean(statMeanSquare(res(iEst).TimeAlignmentError), 2)) * 1e9, '-o');
            end
            hold off; grid on;
            xlabel('SNR (dB)'); ylabel('TA RMSE (ns)');
        end % of function plot(obj, snrIndex)
    end % of methods

    methods (Access = protected)
        function validatePropertiesImpl(obj)
        %Checks the consistency of the configuration.
            ports = obj.DMRSPorts;
            nUEs = numel(ports);
            allPorts = [ports{:}];
            maxPort = 4 * obj.DMRSLength - 1;

            if (isempty(allPorts) || any(cellfun(@isempty, ports)))
                error('ChannelEstimatorPerf:config', 'Each UE needs at least one DM-RS port.');
            end

            if (numel(unique(allPorts)) ~= numel(allPorts))
                error('ChannelEstimatorPerf:config', 'DM-RS ports cannot be shared among layers or UEs.');
            end

            if (any(allPorts < 0) || any(allPorts > maxPort) || any(allPorts ~= round(allPorts)))
                error('ChannelEstimatorPerf:config', 'DM-RS ports must be in 0...%d with DMRSLength = %d.', ...
                    maxPort, obj.DMRSLength);
            end

            if ((nUEs > 1) && ((nUEs > 4) || any(cellfun(@numel, ports) > 2)))
                error('ChannelEstimatorPerf:config', 'MU-MIMO supports at most 4 UEs with at most 2 layers each.');
            end

            if (any(mod(allPorts, 4) >= 2) && (obj.NumCDMGroupsWithoutData < 2))
                error('ChannelEstimatorPerf:config', 'Ports in CDM group 1 require NumCDMGroupsWithoutData = 2.');
            end

            if (obj.TransformPrecoding)
                if ((nUEs > 1) || (numel(allPorts) > 1))
                    error('ChannelEstimatorPerf:config', 'Transform precoding requires a single UE with a single layer.');
                end
                if any(diff(obj.PRBSet) ~= 1)
                    error('ChannelEstimatorPerf:config', 'Transform precoding requires contiguous PRBs.');
                end
                if (obj.NumCDMGroupsWithoutData ~= 2)
                    % DFT-s-OFDM DM-RS symbols never carry data: the TS 38.212 antenna-port
                    % tables for transform precoding only have 2 CDM groups without data.
                    error('ChannelEstimatorPerf:config', 'Transform precoding requires NumCDMGroupsWithoutData = 2.');
                end
            end

            if (any(obj.PRBSet >= obj.NSizeGrid) || (numel(unique(obj.PRBSet)) ~= numel(obj.PRBSet)))
                error('ChannelEstimatorPerf:config', 'Invalid PRBSet for a %d-PRB grid.', obj.NSizeGrid);
            end

            if (sum(obj.SymbolAllocation) > obj.NSymb)
                error('ChannelEstimatorPerf:config', 'The symbol allocation exceeds the slot.');
            end

            perUE = {'UEDelay', 'UECFO', 'UEPowerOffset', 'MaximumDopplerShift'};
            for iProp = 1:numel(perUE)
                nValues = numel(obj.(perUE{iProp}));
                if ((nValues ~= 1) && (nValues ~= nUEs))
                    error('ChannelEstimatorPerf:config', '%s must be a scalar or have one value per UE.', perUE{iProp});
                end
            end

            if (~isempty(obj.ToolboxAveragingWindow) && ((numel(obj.ToolboxAveragingWindow) ~= 2) ...
                    || any(obj.ToolboxAveragingWindow < 1) || any(mod(obj.ToolboxAveragingWindow, 2) ~= 1)))
                error('ChannelEstimatorPerf:config', 'ToolboxAveragingWindow must be empty or two positive odd integers.');
            end
        end % of function validatePropertiesImpl(obj)

        function setupImpl(obj)
        %Builds the simulation objects and the estimators.
            obj.Setup = obj.buildSetup();
            obj.EstimatorList = obj.buildEstimators(obj.Setup);
        end

        function stepImpl(obj, snrs, nTrials)
            arguments
                obj     (1, 1) ChannelEstimatorPerf
                %SNR values in dB.
                snrs           double {mustBeReal, mustBeFinite, mustBeVector}
                %Number of simulated slots.
                nTrials (1, 1) double {mustBeInteger, mustBePositive} = 10
            end

            if isempty(obj.Setup)
                % After loading a locked object, the simulation objects are rebuilt.
                obj.setupImpl();
            end

            % Reset the random generator: the results of an SNR point do not depend on
            % how the SNR values are split among calls.
            rngState = rng(obj.Seed);
            restoreRNG = onCleanup(@() rng(rngState));

            snrs = unique(snrs(:));
            [newResults, newTruth] = obj.simulate(snrs, nTrials);

            [obj.SNRs, obj.NumTrials, obj.Results, obj.Truth] = mergeResults( ...
                obj.SNRs, obj.NumTrials, obj.Results, obj.Truth, snrs, nTrials, newResults, newTruth);
            obj.ReferenceMSE = obj.computeReferenceMSE(obj.Setup, obj.Truth.NoiseVar);
            delete(restoreRNG);
        end % of function stepImpl(obj, snrs, nTrials)

        function resetImpl(obj)
        %Clears the results.
            obj.SNRs = [];
            obj.NumTrials = [];
            obj.Results = [];
            obj.Truth = [];
            obj.ReferenceMSE = [];
        end

        function releaseImpl(obj)
        %Clears the results and releases the simulation objects.
            obj.resetImpl();

            for iEst = 1:numel(obj.EstimatorList)
                if ~isempty(obj.EstimatorList(iEst).Object)
                    release(obj.EstimatorList(iEst).Object);
                end
            end
            obj.EstimatorList = [];
            obj.Setup = [];
        end

        function flag = isInactivePropertyImpl(obj, property)
            switch property
                case 'DelaySpread'
                    flag = ~ismember(obj.DelayProfile, {'TDL-A', 'TDL-B', 'TDL-C', 'TDL-D', 'TDL-E'});
                case 'SecondHopStartPRB'
                    flag = ~strcmp(obj.FrequencyHopping, 'intraSlot');
                case {'PTRSTimeDensity', 'PTRSFrequencyDensity'}
                    flag = (~obj.EnablePTRS || obj.TransformPrecoding);
                case 'ToolboxAveragingWindow'
                    flag = ~any(cellfun(@(e) (ischar(e) && strcmp(e, 'nrChannelEstimate')), obj.Estimators));
                otherwise
                    flag = false;
            end
        end

        function groups = getPropertyGroups(obj)
            confProps = {...
                ... Resource grid and allocation.
                'SubcarrierSpacing', 'NSizeGrid', 'PRBSet', 'SymbolAllocation', 'Modulation', ...
                'TransformPrecoding', 'FrequencyHopping', 'SecondHopStartPRB', ...
                ... DM-RS and PT-RS.
                'DMRSTypeAPosition', 'DMRSAdditionalPosition', 'DMRSLength', 'NumCDMGroupsWithoutData', ...
                'EnablePTRS', 'PTRSTimeDensity', 'PTRSFrequencyDensity', ...
                ... UEs.
                'DMRSPorts', 'UEDelay', 'UECFO', 'UEPowerOffset', 'MaximumDopplerShift', ...
                ... Channel and receiver.
                'NRxAnts', 'DelayProfile', 'DelaySpread', 'SNRDefinition', ...
                ... Estimators and simulation.
                'Estimators', 'ToolboxAveragingWindow', 'Seed', 'Verbose'};
            groups = matlab.mixin.util.PropertyGroup(confProps, 'Configuration');

            if ~isempty(obj.Results)
                groups = [groups, matlab.mixin.util.PropertyGroup( ...
                    {'SNRs', 'NumTrials', 'Results', 'Truth', 'ReferenceMSE'}, 'Simulation Results')];
            end
        end

        function s = saveObjectImpl(obj)
            s = saveObjectImpl@matlab.System(obj);
            if isLocked(obj)
                % Only the results are saved: the simulation objects are rebuilt at the
                % next call of the step method.
                s.SNRs = obj.SNRs;
                s.NumTrials = obj.NumTrials;
                s.Results = obj.Results;
                s.Truth = obj.Truth;
                s.ReferenceMSE = obj.ReferenceMSE;
            end
        end

        function loadObjectImpl(obj, s, wasInUse)
            if wasInUse
                obj.SNRs = s.SNRs;
                obj.NumTrials = s.NumTrials;
                obj.Results = s.Results;
                obj.Truth = s.Truth;
                obj.ReferenceMSE = s.ReferenceMSE;
            end
            loadObjectImpl@matlab.System(obj, s, wasInUse);
        end
    end % of methods (Access = protected)

    methods (Access = private)
        function checkResults(obj)
            if isempty(obj.Results)
                error('ChannelEstimatorPerf:noResults', 'No results available, run a simulation first.');
            end
        end

        function [results, truth] = simulate(obj, snrs, nTrials)
        %Simulates nTrials slots at the given SNR values.
            setup = obj.Setup;
            estimators = obj.EstimatorList;
            nSNRs = numel(snrs);
            nEstimators = numel(estimators);
            nLayers = setup.NumLayers;
            nUEs = setup.NumUEs;

            % Allocate the statistics (sums over the trials).
            results = repmat(struct( ...
                'Name', '', ...
                'Supported', false, ...
                'NMSE', newStatistic(nSNRs, nLayers), ...
                'NMSEvsSubcarrier', newStatistic(nSNRs, setup.NumAllocatedSubcarriers), ...
                'NMSEvsSymbol', newStatistic(nSNRs, obj.NSymb), ...
                'SINRLoss', newStatistic(nSNRs, nLayers), ...
                'NoiseVar', newStatistic(nSNRs, 1), ...
                'RSRPError', newStatistic(nSNRs, 1), ...
                'EPREError', newStatistic(nSNRs, 1), ...
                'TimeAlignmentError', newStatistic(nSNRs, nUEs), ...
                'CFOError', newStatistic(nSNRs, nUEs)), 1, nEstimators);

            for iEst = 1:nEstimators
                results(iEst).Name = estimators(iEst).Name;
                results(iEst).Supported = estimators(iEst).Supported;
            end

            truth = struct( ...
                'NoiseVar', setup.SNRReferencePower * 10.^(-snrs / 10), ...
                'CFO', setup.CFO, ...
                'GeniePostEqSINR', newStatistic(nSNRs, nLayers), ...
                'RSRP', newStatistic(nSNRs, 1));

            carrier = setup.Carrier;
            gridSize = [carrier.NSizeGrid * obj.NRE, obj.NSymb, obj.NRxAnts];
            progressStep = max(1, round(nTrials / 10));

            for iTrial = 1:nTrials
                % Change slot to change the DM-RS sequences.
                carrier.NSlot = mod(iTrial - 1, carrier.SlotsPerFrame);

                [rxGridClean, hTrue, txLayers, taTrue] = obj.generateSlot(setup, carrier);
                ctx = struct('Carrier', carrier, 'PUSCH', setup.PUSCH, 'UEs', setup.UEs, 'BetaDMRS', setup.BetaDMRS);
                % True values of this realization (EPRE and genie SINR depend on the SNR).
                trial = struct('TimeAlignment', taTrue, 'CFO', setup.CFO, ...
                    'RSRP', computeTrueRSRP(hTrue, setup), 'EPRE', [], 'GenieSINR', []);

                noiseUnit = complex(randn(gridSize), randn(gridSize)) / sqrt(2);

                for iSNR = 1:nSNRs
                    noiseVar = truth.NoiseVar(iSNR);
                    rxGrid = rxGridClean + sqrt(noiseVar) * noiseUnit;

                    rxGridFlat = reshape(rxGrid, [], obj.NRxAnts);
                    trial.EPRE = mean(abs(rxGridFlat(setup.DMRSREs, :)).^2, 'all');
                    trial.GenieSINR = 10 * log10(postEqualizationSINR(rxGrid, hTrue, txLayers, noiseVar, setup));
                    truth.GeniePostEqSINR = accumulate(truth.GeniePostEqSINR, iSNR, trial.GenieSINR);
                    truth.RSRP = accumulate(truth.RSRP, iSNR, trial.RSRP);

                    for iEst = 1:nEstimators
                        if (~estimators(iEst).Supported)
                            continue;
                        end
                        out = estimators(iEst).Function(rxGrid, ctx);
                        results(iEst) = storeMetrics(results(iEst), out, hTrue, rxGrid, txLayers, ...
                            noiseVar, setup, iSNR, trial);
                    end
                end

                if (obj.Verbose && ((mod(iTrial, progressStep) == 0) || (iTrial == nTrials)))
                    fprintf('ChannelEstimatorPerf: %d/%d trials done.\n', iTrial, nTrials);
                end
            end
        end % of function simulate(obj, snrs, nTrials)

        function setup = buildSetup(obj)
        %Creates all the slot-independent objects and quantities.
            carrier = nrCarrierConfig(SubcarrierSpacing=obj.SubcarrierSpacing, NSizeGrid=obj.NSizeGrid, ...
                NStartGrid=0, CyclicPrefix='normal');
            ofdmInfo = nrOFDMInfo(carrier);

            ports = obj.DMRSPorts;
            nUEs = numel(ports);
            layerPorts = sort([ports{:}]);
            nLayers = numel(layerPorts);
            nGridRE = carrier.NSizeGrid * obj.NRE * obj.NSymb;
            ptrsActive = (obj.EnablePTRS && ~obj.TransformPrecoding);

            perUE = @(value) value(:)' .* ones(1, nUEs);

            setup = struct();
            setup.Carrier = carrier;
            setup.OFDMInfo = ofdmInfo;
            setup.NumUEs = nUEs;
            setup.NumLayers = nLayers;
            setup.LayerUE = zeros(1, nLayers);
            setup.UELayers = cell(1, nUEs);
            setup.Delay = perUE(obj.UEDelay);
            setup.CFO = perUE(obj.UECFO);
            setup.Doppler = perUE(obj.MaximumDopplerShift);
            setup.BetaDMRS = sqrt(obj.NumCDMGroupsWithoutData);
            setup.NRxAnts = obj.NRxAnts;

            % Received amplitude of each UE and of each of its layers (precoding eye(L)/sqrt(L)).
            ueAmplitude = 10.^(perUE(obj.UEPowerOffset) / 20);
            nUELayers = cellfun(@numel, ports);
            setup.UEGain = ueAmplitude ./ sqrt(nUELayers);

            % Reference power of the SNR definition.
            if strcmp(obj.SNRDefinition, 'total')
                setup.SNRReferencePower = sum(ueAmplitude.^2);
            else
                setup.SNRReferencePower = setup.UEGain(1)^2;
            end

            % Joint PUSCH configuration, with all the layers of all the UEs (layers sorted by
            % DM-RS port). The configurations of the UEs are copies of it.
            pusch = nrPUSCHConfig( ...
                NSizeBWP=obj.NSizeGrid, ...
                NStartBWP=0, ...
                PRBSet=obj.PRBSet, ...
                SymbolAllocation=obj.SymbolAllocation, ...
                MappingType='A', ...
                Modulation=obj.Modulation, ...
                NumLayers=nLayers, ...
                NumAntennaPorts=nLayers, ...
                TransmissionScheme='nonCodebook', ...
                TransformPrecoding=obj.TransformPrecoding, ...
                FrequencyHopping=obj.FrequencyHopping, ...
                SecondHopStartPRB=obj.SecondHopStartPRB, ...
                EnablePTRS=obj.EnablePTRS);
            pusch.DMRS.DMRSConfigurationType = 1;
            pusch.DMRS.DMRSTypeAPosition = obj.DMRSTypeAPosition;
            pusch.DMRS.DMRSAdditionalPosition = obj.DMRSAdditionalPosition;
            pusch.DMRS.DMRSLength = obj.DMRSLength;
            pusch.DMRS.DMRSPortSet = layerPorts;
            pusch.DMRS.NumCDMGroupsWithoutData = obj.NumCDMGroupsWithoutData;
            if ptrsActive
                pusch.PTRS.TimeDensity = obj.PTRSTimeDensity;
                pusch.PTRS.FrequencyDensity = obj.PTRSFrequencyDensity;
            end
            setup.PUSCH = pusch;
            setup.HoppingIndex = hoppingIndex(pusch);
            setup.DMRSIndices = double(nrPUSCHDMRSIndices(carrier, pusch));
            setup.DMRSREs = unique(mod(setup.DMRSIndices(:) - 1, nGridRE) + 1);

            ueTemplate = struct('DMRSPorts', [], 'RNTI', [], 'PTRSPort', [], 'BetaPTRS', []);
            setup.UEs = repmat(ueTemplate, 1, nUEs);
            setup.UEPUSCH = cell(1, nUEs);
            setup.Channel = cell(1, nUEs);
            setup.PUSCHIndices = cell(1, nUEs);
            setup.PUSCHBitCapacity = cell(1, nUEs);
            setup.DMRSIndicesUE = cell(1, nUEs);
            setup.PTRSIndicesUE = cell(1, nUEs);
            occupied = false(carrier.NSizeGrid * obj.NRE, obj.NSymb);
            occupied(setup.DMRSREs) = true;

            dataREs = [];
            for iUE = 1:nUEs
                % Layers of the UE, in the joint (port-sorted) order.
                layers = arrayfun(@(p) find(layerPorts == p), ports{iUE});
                setup.UELayers{iUE} = layers;
                setup.LayerUE(layers) = iUE;

                ue = ueTemplate;
                ue.DMRSPorts = ports{iUE};
                ue.RNTI = iUE;
                if ptrsActive
                    ue.PTRSPort = ports{iUE}(1);
                    % Assumption: PT-RS amplitude gain sqrt(L), i.e., the power of all the
                    % layers of the UE (TS 38.214 Section 6.2.3.1, to be checked).
                    ue.BetaPTRS = sqrt(nUELayers(iUE));
                end
                setup.UEs(iUE) = ue;
                uePUSCH = uePUSCHConfig(pusch, ue);
                setup.UEPUSCH{iUE} = uePUSCH;

                [puschIndices, puschInfo] = nrPUSCHIndices(carrier, uePUSCH);
                setup.PUSCHIndices{iUE} = double(puschIndices);
                % One entry per codeword (two codewords with more than four layers).
                setup.PUSCHBitCapacity{iUE} = puschInfo.G;
                setup.DMRSIndicesUE{iUE} = double(nrPUSCHDMRSIndices(carrier, uePUSCH));
                if ptrsActive
                    setup.PTRSIndicesUE{iUE} = double(nrPUSCHPTRSIndices(carrier, uePUSCH));
                    occupied(mod(setup.PTRSIndicesUE{iUE} - 1, nGridRE) + 1) = true;
                end

                % Data REs (first layer plane), common to all UEs.
                ueDataREs = mod(setup.PUSCHIndices{iUE}(:, 1) - 1, nGridRE) + 1;
                if (iUE == 1)
                    dataREs = ueDataREs;
                else
                    dataREs = intersect(dataREs, ueDataREs);
                end
                occupied(ueDataREs) = true;

                setup.Channel{iUE} = obj.createChannel(ofdmInfo.SampleRate, nUELayers(iUE), setup.Doppler(iUE));
            end
            setup.DataREs = dataREs;

            % Allocation mask: all REs of the allocated PRBs in the allocated symbols.
            occupiedPRBs = reshape(any(reshape(occupied, obj.NRE, [], obj.NSymb), 1), [], obj.NSymb);
            setup.AllocationMask = logical(kron(occupiedPRBs, ones(obj.NRE, 1)));
            setup.AllocatedSymbols = any(setup.AllocationMask, 1);
            nSubcarriers = sum(setup.AllocationMask(:, setup.AllocatedSymbols), 1);
            assert(all(nSubcarriers == nSubcarriers(1)), 'ChannelEstimatorPerf:internal', ...
                'All allocated symbols should have the same number of subcarriers.');
            setup.NumAllocatedSubcarriers = nSubcarriers(1);

            % CFO phase reference: center of the FFT window of each symbol, relative to the
            % beginning of the slot (in samples). Depends on the slot within the subframe.
            setup.CFORefTime = @(nslot) cfoReferenceTime(ofdmInfo, carrier, nslot, obj.CyclicPrefixFraction);
        end % of function setup = buildSetup(obj)

        function channel = createChannel(obj, sampleRate, nTxAnts, doppler)
        %Creates the fading channel of a single UE.
            channel = nrTDLChannel;
            channel.NumTransmitAntennas = nTxAnts;
            channel.NumReceiveAntennas = obj.NRxAnts;
            channel.SampleRate = sampleRate;
            channel.NormalizeChannelOutputs = false;
            channel.RandomStream = 'Global stream';
            channel.MaximumDopplerShift = doppler;

            switch obj.DelayProfile
                case 'Flat'
                    channel.DelayProfile = 'Custom';
                    channel.PathDelays = 0;
                    channel.AveragePathGains = 0;
                    channel.FadingDistribution = 'Rayleigh';
                case {'TDL-A', 'TDL-B', 'TDL-C', 'TDL-D', 'TDL-E'}
                    channel.DelayProfile = obj.DelayProfile;
                    channel.DelaySpread = obj.DelaySpread;
                otherwise
                    channel.DelayProfile = obj.DelayProfile;
            end
        end % of function channel = createChannel(...)

        function estimators = buildEstimators(obj, setup)
        %Resolves the estimator list into names, function handles and support flags.
            nEstimators = numel(obj.Estimators);
            estimators = repmat(struct('Name', '', 'Function', [], 'Object', [], 'Supported', true), 1, nEstimators);

            ocuduSupported = (setup.NumLayers <= 4) && isequal(setup.PUSCH.DMRS.DMRSPortSet, 0:setup.NumLayers - 1) ...
                && (obj.DMRSLength == 1) && all(diff(obj.PRBSet) == 1);

            for iEst = 1:nEstimators
                entry = obj.Estimators{iEst};
                if isstruct(entry)
                    estimators(iEst).Name = entry.Name;
                    estimators(iEst).Function = entry.Function;
                    continue;
                end

                estimators(iEst).Name = entry;
                switch entry
                    case 'v1-matlab'
                        estimators(iEst).Supported = ocuduSupported;
                        estimator = ocuduMEX.phy.ocuduMultiPortChannelEstimator(ImplementationType='noMEX', ...
                            Smoothing='filter', CompensateCFO=true);
                        estimators(iEst).Object = estimator;
                        estimators(iEst).Function = @(rxGrid, ctx) estimateOCUDU(estimator, rxGrid, ctx);
                    case {'ocudu-average', 'ocudu-interpolate'}
                        estimators(iEst).Supported = ocuduSupported;
                        estimator = ocuduMEX.phy.ocuduMultiPortChannelEstimator(ImplementationType='MEX', ...
                            Smoothing='filter', Interpolation=entry(7:end), CompensateCFO=true);
                        estimators(iEst).Object = estimator;
                        estimators(iEst).Function = @(rxGrid, ctx) estimateOCUDU(estimator, rxGrid, ctx);
                    case 'nrChannelEstimate'
                        window = obj.ToolboxAveragingWindow;
                        estimators(iEst).Function = @(rxGrid, ctx) estimateToolbox(rxGrid, ctx, window);
                    otherwise
                        error('ChannelEstimatorPerf:estimator', 'Unknown estimator ''%s''. Built-in ones are: %s.', ...
                            entry, strjoin(obj.BuiltInEstimators, ', '));
                end

                if (~estimators(iEst).Supported)
                    warning('ChannelEstimatorPerf:unsupported', ['Estimator ''%s'' does not support this ', ...
                        'configuration (needs <= 4 layers on ports 0...N-1, single-symbol DM-RS, ', ...
                        'contiguous PRBs): skipped.'], entry);
                end
            end
        end % of function estimators = buildEstimators(obj, setup)

        function [rxGrid, hTrue, txLayers, taTrue] = generateSlot(obj, setup, carrier)
        %Generates the noiseless received grid of one slot, the true (effective) channel
        %   of each layer and the transmitted layer grids (before precoding).
            nSC = carrier.NSizeGrid * obj.NRE;
            nRx = setup.NRxAnts;
            rxGrid = complex(zeros(nSC, obj.NSymb, nRx));
            hTrue = complex(zeros(nSC, obj.NSymb, nRx, setup.NumLayers));
            txLayers = complex(zeros(nSC, obj.NSymb, setup.NumLayers));
            taTrue = zeros(1, setup.NumUEs);

            ofdmInfo = setup.OFDMInfo;
            nfft = ofdmInfo.Nfft;

            % Subcarrier index relative to the center of the grid (DC).
            scIndex = (0:nSC - 1).' - nSC / 2;
            cfoRefTime = setup.CFORefTime(carrier.NSlot);

            for iUE = 1:setup.NumUEs
                pusch = setup.UEPUSCH{iUE};
                layers = setup.UELayers{iUE};
                nUELayers = numel(layers);

                % Transmitted message.
                bits = arrayfun(@(g) randi([0, 1], g, 1), setup.PUSCHBitCapacity{iUE}, UniformOutput=false);
                if isscalar(bits)
                    bits = bits{1};
                end

                % Transmitted grid (one plane per layer, before precoding).
                txGrid = nrResourceGrid(carrier, nUELayers);
                txGrid(setup.PUSCHIndices{iUE}) = nrPUSCH(carrier, pusch, bits);
                txGrid(setup.DMRSIndicesUE{iUE}) = setup.BetaDMRS * nrPUSCHDMRS(carrier, pusch);
                if ~isempty(setup.PTRSIndicesUE{iUE})
                    txGrid(setup.PTRSIndicesUE{iUE}) = setup.UEs(iUE).BetaPTRS * nrPUSCHPTRS(carrier, pusch);
                end
                txLayers(:, :, layers) = txGrid;

                % Fading channel. A new realization in each slot (global random stream).
                channel = setup.Channel{iUE};
                reset(channel);
                chInfo = info(channel);
                filterDelay = chInfo.ChannelFilterDelay;
                maxDelay = ceil(max(chInfo.PathDelays) * ofdmInfo.SampleRate) + filterDelay;
                txWaveform = nrOFDMModulate(carrier, txGrid);
                [rxWaveform, pathGains, sampleTimes] = channel([txWaveform; zeros(maxDelay, nUELayers)]);
                rxWaveform = rxWaveform((1 + filterDelay):end, :);

                % CFO, in the time domain (inter-carrier interference included).
                if (setup.CFO(iUE) ~= 0)
                    timeIndex = (0:size(rxWaveform, 1) - 1).';
                    rxWaveform = rxWaveform .* exp(2j * pi * setup.CFO(iUE) * timeIndex / ofdmInfo.SampleRate);
                end

                ueGrid = nrOFDMDemodulate(carrier, rxWaveform, CyclicPrefixFraction=obj.CyclicPrefixFraction);
                ueGrid = ueGrid(:, 1:obj.NSymb, :);

                ueChannel = nrPerfectChannelEstimate(carrier, pathGains, channel.getPathFilters(), ...
                    filterDelay, sampleTimes);

                % Residual delay, as an exact (cyclic) delay in the frequency domain, and
                % gain of the UE (power offset and precoding).
                delayRamp = setup.UEGain(iUE) * exp(-2j * pi * scIndex * setup.Delay(iUE) * ofdmInfo.SampleRate / nfft);
                ueGrid = ueGrid .* delayRamp;
                cfoPhase = exp(2j * pi * setup.CFO(iUE) * cfoRefTime / ofdmInfo.SampleRate);
                ueChannel = ueChannel .* delayRamp .* cfoPhase;

                rxGrid = rxGrid + ueGrid;
                hTrue(:, :, :, layers) = ueChannel;

                % True TA: residual delay plus delay of the strongest path in this realization
                % (path power summed over time, Tx and Rx antennas).
                pathPower = reshape(sum(abs(pathGains).^2, [1, 3, 4]), 1, []);
                [~, iStrongest] = max(pathPower);
                taTrue(iUE) = setup.Delay(iUE) + chInfo.PathDelays(iStrongest);
            end
        end % of function generateSlot(...)

        function refMSE = computeReferenceMSE(obj, setup, noiseVar)
        %CP-limited reference per-RE MSE for the layers of the first UE, normalized by
        %   their nominal channel power (as NMSE).
        %   CRLB for the unbiased estimation of a static channel whose impulse response spans
        %   the whole cyclic prefix, from equispaced pilots over the allocation (edges ignored).
        %   With orthogonal cover codes, each layer sees all the pilot energy, hence
        %       NMSE = noiseVar * L / (gain^2 * beta^2 * P * S),
        %   with gain^2 the nominal channel power of the layer, L the CP length in units of the
        %   inverse allocated bandwidth, P the number of pilots per symbol and CDM group in one
        %   hop and S the number of DM-RS symbols in one hop.
        %   It is a reference, not a strict bound: an estimator assuming a shorter delay span
        %   (or time variations) can beat it when the channel allows it (e.g., flat channel),
        %   and it is optimistic for non-contiguous allocations.
            ofdmInfo = setup.OFDMInfo;
            cpLength = double(ofdmInfo.CyclicPrefixLengths(2));
            nSC = numel(obj.PRBSet) * obj.NRE;
            delaySpan = max(1, cpLength / ofdmInfo.Nfft * nSC);
            nPilotsPerSymbol = numel(obj.PRBSet) * obj.NRE / 2;
            nSCGrid = setup.Carrier.NSizeGrid * obj.NRE;
            dmrsSymbols = unique(floor(mod(setup.DMRSIndices(:, 1) - 1, nSCGrid * obj.NSymb) / nSCGrid));
            nDMRSSymbols = numel(dmrsSymbols);

            if ~isempty(setup.HoppingIndex)
                nDMRSSymbols = sum(dmrsSymbols < setup.HoppingIndex);
            end

            refMSE = noiseVar * delaySpan / (setup.UEGain(1)^2 * setup.BetaDMRS^2 * nPilotsPerSymbol * nDMRSSymbols);
        end % of function refMSE = computeReferenceMSE(...)
    end % of methods (Access = private)
end % of classdef ChannelEstimatorPerf

function uePUSCH = uePUSCHConfig(pusch, ue)
%PUSCH configuration of a single UE, from the joint configuration.
    uePUSCH = pusch;
    uePUSCH.NumLayers = numel(ue.DMRSPorts);
    uePUSCH.NumAntennaPorts = numel(ue.DMRSPorts);
    uePUSCH.DMRS.DMRSPortSet = ue.DMRSPorts;
    uePUSCH.RNTI = ue.RNTI;
    if ~isempty(ue.PTRSPort)
        uePUSCH.PTRS.PTRSPortSet = ue.PTRSPort;
    end
end

function index = hoppingIndex(pusch)
%First OFDM symbol of the second hop ([] if no intra-slot hopping).
    if strcmp(pusch.FrequencyHopping, 'intraSlot')
        index = pusch.SymbolAllocation(1) + floor(pusch.SymbolAllocation(2) / 2);
    else
        index = [];
    end
end

function refTime = cfoReferenceTime(ofdmInfo, carrier, nslot, cpFraction)
%Center of the FFT window of each OFDM symbol in the slot, in samples from the slot start.
    slotInSubframe = mod(nslot, carrier.SlotsPerSubframe);
    nSymb = carrier.SymbolsPerSlot;
    cpLengths = double(ofdmInfo.CyclicPrefixLengths(slotInSubframe * nSymb + (1:nSymb)));
    nfft = double(ofdmInfo.Nfft);
    symbolStart = cumsum([0, cpLengths(1:end-1) + nfft]);
    refTime = symbolStart + cpFraction * cpLengths + (nfft - 1) / 2;
end

function rsrp = computeTrueRSRP(hTrue, setup)
%True RSRP: average over DM-RS REs, layers and Rx antennas of beta^2 |H|^2.
    nGridRE = size(hTrue, 1) * size(hTrue, 2);
    rsrp = 0;
    for iLayer = 1:setup.NumLayers
        res = mod(setup.DMRSIndices(:, iLayer) - 1, nGridRE) + 1;
        hLayer = reshape(hTrue(:, :, :, iLayer), nGridRE, []);
        rsrp = rsrp + setup.BetaDMRS^2 * mean(abs(hLayer(res, :)).^2, 'all');
    end
    rsrp = rsrp / setup.NumLayers;
end

function sinr = postEqualizationSINR(rxGrid, hEst, txLayers, noiseVar, setup)
%Per-layer post-equalization SINR (MMSE equalizer, true noise variance) on the data
%   REs, after removing the scalar bias of the equalizer output.
    nGridRE = size(rxGrid, 1) * size(rxGrid, 2);
    nRx = size(rxGrid, 3);
    nLayers = setup.NumLayers;
    dataREs = setup.DataREs;
    rxData = reshape(rxGrid, nGridRE, nRx);
    rxData = rxData(dataREs, :);
    hData = reshape(hEst, nGridRE, nRx, nLayers);
    hData = hData(dataREs, :, :);
    txData = reshape(txLayers, nGridRE, nLayers);
    txData = txData(dataREs, :);
    eqData = nrEqualizeMMSE(rxData, hData, noiseVar);
    sinr = zeros(1, nLayers);
    for iLayer = 1:nLayers
        x = txData(:, iLayer);
        y = eqData(:, iLayer);
        gain = (x' * y) / (x' * x);
        sinr(iLayer) = abs(gain)^2 * mean(abs(x).^2) / mean(abs(y - gain * x).^2);
    end
end

function res = storeMetrics(res, out, hTrue, rxGrid, txLayers, noiseVar, setup, iSNR, trial)
%Computes the metrics of one estimator for one trial and one SNR value and adds them to
%   the statistics. TRIAL holds the true values of the realization.
    res = storeScalarMetrics(res, out, setup, iSNR, trial);

    if (~isfield(out, 'H') || isempty(out.H))
        % No channel estimate: the channel metrics are not accumulated.
        return;
    end

    [nSC, nSymb, nRx, nLayers] = size(hTrue);
    nGridRE = nSC * nSymb;
    hEst = reshape(out.H, nSC, nSymb, nRx, nLayers);

    % Squared errors over the allocation, per Rx antenna and layer, normalized by the
    % nominal (average) channel power of the layer. Normalizing by the power of each
    % realization would make the average dominated by deep fades.
    mask = setup.AllocationMask(:);
    hTrueAlloc = reshape(hTrue, nGridRE, []);
    hTrueAlloc = hTrueAlloc(mask, :);
    errors = reshape(hEst, nGridRE, []);
    errors = abs(errors(mask, :) - hTrueAlloc).^2;
    nominalPower = repelem(setup.UEGain(setup.LayerUE).^2, nRx);
    normErrors = errors ./ nominalPower;
    res.NMSE = accumulate(res.NMSE, iSNR, mean(reshape(mean(normErrors, 1), nRx, nLayers), 1));

    % Profiles versus position within the allocation and versus OFDM symbol (each column
    % of the allocation mask lists the allocated subcarriers in increasing order).
    normErrors = reshape(normErrors, setup.NumAllocatedSubcarriers, [], nRx * nLayers);
    res.NMSEvsSubcarrier = accumulate(res.NMSEvsSubcarrier, iSNR, mean(normErrors, [2, 3]));
    nmseVsSymbol = nan(1, size(res.NMSEvsSymbol.Sum, 2));
    nmseVsSymbol(setup.AllocatedSymbols) = mean(normErrors, [1, 3]);
    res.NMSEvsSymbol = accumulate(res.NMSEvsSymbol, iSNR, nmseVsSymbol);

    sinr = postEqualizationSINR(rxGrid, hEst, txLayers, noiseVar, setup);
    res.SINRLoss = accumulate(res.SINRLoss, iSNR, trial.GenieSINR - 10 * log10(sinr));
end

function res = storeScalarMetrics(res, out, setup, iSNR, trial)
%Adds the errors of the scalar estimates (optional outputs) of one estimator, for one
%   trial and one SNR value, to the statistics.
    perUE = @(x) x(:).' .* ones(1, setup.NumUEs);
    res.NoiseVar = accumulate(res.NoiseVar, iSNR, getField(out, 'NoiseVar', @mean));
    res.RSRPError = accumulate(res.RSRPError, iSNR, 10 * log10(getField(out, 'RSRP', @mean) / trial.RSRP));
    res.EPREError = accumulate(res.EPREError, iSNR, 10 * log10(getField(out, 'EPRE', @mean) / trial.EPRE));
    res.TimeAlignmentError = accumulate(res.TimeAlignmentError, iSNR, ...
        getField(out, 'TimeAlignment', perUE) - trial.TimeAlignment);
    res.CFOError = accumulate(res.CFOError, iSNR, getField(out, 'CFO', perUE) - trial.CFO);
end

function stat = newStatistic(nRows, nColumns)
%Empty statistic: sums, sums of squares and counts, one row per SNR value.
    stat = struct('Sum', zeros(nRows, nColumns), 'SumSq', zeros(nRows, nColumns), ...
        'Count', zeros(nRows, nColumns));
end

function stat = accumulate(stat, iRow, value)
%Adds one realization of the quantity (a row, NaN where not available) to row iRow of
%   the statistic.
    value = reshape(value, 1, []);
    valid = ~isnan(value);
    value(~valid) = 0;
    stat.Sum(iRow, :) = stat.Sum(iRow, :) + value;
    stat.SumSq(iRow, :) = stat.SumSq(iRow, :) + value.^2;
    stat.Count(iRow, :) = stat.Count(iRow, :) + valid;
end

function m = statMean(stat)
%Mean of a statistic (NaN where there are no samples).
    m = stat.Sum ./ stat.Count;
end

function m = statMeanSquare(stat)
%Mean square value of a statistic (NaN where there are no samples).
    m = stat.SumSq ./ stat.Count;
end

function value = getField(out, name, reduce)
%Returns reduce(out.(name)), or NaN if the field is missing or empty.
    if (isfield(out, name) && ~isempty(out.(name)))
        value = reduce(double(out.(name)));
    else
        value = nan;
    end
end

function [snrs, nTrials, results, truth] = mergeResults(oldSNRs, oldTrials, oldResults, oldTruth, ...
    newSNRs, newTrials, newResults, newTruth)
%Merges new results into the existing ones: new SNR values are added, SNR values that
%   were already simulated are overwritten. All statistics and per-SNR quantities have
%   one row per SNR value.
    if isempty(oldSNRs)
        snrs = newSNRs;
        nTrials = newTrials * ones(numel(newSNRs), 1);
        results = newResults;
        truth = newTruth;
        return;
    end

    keepOld = ~ismember(oldSNRs, newSNRs);
    [snrs, order] = sort([oldSNRs(keepOld); newSNRs]);
    nTrials = [oldTrials(keepOld); newTrials * ones(numel(newSNRs), 1)];
    nTrials = nTrials(order);

    results = newResults;
    for iEst = 1:numel(newResults)
        results(iEst) = mergeStatistics(oldResults(iEst), newResults(iEst), keepOld, order);
    end
    truth = mergeStatistics(oldTruth, newTruth, keepOld, order);
    truth.NoiseVar = mergeRows(oldTruth.NoiseVar, newTruth.NoiseVar, keepOld, order);
end

function merged = mergeStatistics(old, new, keepOld, order)
%Merges all the statistics (struct fields with a Sum field) of two structs. The other
%   fields are taken from NEW.
    merged = new;
    names = fieldnames(new);
    for iField = 1:numel(names)
        name = names{iField};
        if (isstruct(new.(name)) && isfield(new.(name), 'Sum'))
            for part = {'Sum', 'SumSq', 'Count'}
                merged.(name).(part{1}) = mergeRows(old.(name).(part{1}), new.(name).(part{1}), keepOld, order);
            end
        end
    end
end

function merged = mergeRows(oldRows, newRows, keepOld, order)
%Concatenates the kept rows of OLDROWS and the rows of NEWROWS, then reorders them.
    merged = [oldRows(keepOld, :); newRows];
    merged = merged(order, :);
end
