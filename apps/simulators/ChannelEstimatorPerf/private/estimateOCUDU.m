%estimateOCUDU Adapter for ocuduMEX.phy.ocuduMultiPortChannelEstimator.
%   OUT = estimateOCUDU(ESTIMATOR, RXGRID, CTX) runs the multiport channel estimator
%   ESTIMATOR (either the OCUDU C++ implementation via MEX or the MATLAB v1 reference,
%   depending on its ImplementationType) on the received grid RXGRID with the bench
%   context CTX and returns the results in the format of ChannelEstimatorPerf.
%
%   Note: the MEX holds a single C++ estimator, configured by the last estimator object
%   that was set up (in any bench object). Therefore, an ESTIMATOR of type 'MEX' is
%   released, and thus set up again with its own configuration, at every call (the cost
%   is small compared with the simulation of a slot).
%
%   Note: a single time alignment and a single CFO are estimated for all layers (and
%   UEs) and averaged over the Rx ports.

% SPDX-FileCopyrightText: Copyright (C) 2021-2026 Software Radio Systems Limited
% SPDX-License-Identifier: BSD-3-Clause-Open-MPI

function out = estimateOCUDU(estimator, rxGrid, ctx)
    if strcmp(estimator.ImplementationType, 'MEX')
        % The next call sets the C++ estimator up again, with the configuration of ESTIMATOR.
        release(estimator);
    end

    [nSC, nSymb, nRx] = size(rxGrid);
    carrier = ctx.Carrier;
    pusch = ctx.PUSCH;

    if strcmp(pusch.FrequencyHopping, 'intraSlot')
        hoppingIndex = pusch.SymbolAllocation(1) + floor(pusch.SymbolAllocation(2) / 2);
    else
        hoppingIndex = [];
    end

    [channelEst, noiseVar, extra] = estimator(rxGrid, pusch.SymbolAllocation, ...
        double(nrPUSCHDMRSIndices(carrier, pusch)), nrPUSCHDMRS(carrier, pusch), ...
        CyclicPrefix='normal', ...
        SubcarrierSpacing=carrier.SubcarrierSpacing, ...
        PortIndices=(0:nRx-1).', ...
        HoppingIndex=hoppingIndex, ...
        BetaScaling=ctx.BetaDMRS);

    out.H = reshape(channelEst, nSC, nSymb, nRx, pusch.NumLayers);
    out.NoiseVar = noiseVar;

    % With multiple ports, the last entry of EXTRA holds the values combined over ports.
    out.RSRP = extra(end).RSRP;
    out.EPRE = extra(end).EPRE;
    out.TimeAlignment = extra(end).TimeAlignment;
    out.CFO = extra(end).CFO;
    if (isempty(out.CFO) && (numel(extra) > 1))
        % The MATLAB implementation does not combine the CFO over ports.
        cfoPorts = [extra(1:end-1).CFO];
        if ~isempty(cfoPorts)
            out.CFO = mean(cfoPorts);
        end
    end
end
