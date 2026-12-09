%estimateToolbox Adapter for the 5G Toolbox practical channel estimator.
%   OUT = estimateToolbox(RXGRID, CTX, WINDOW) runs nrChannelEstimate on the received
%   grid RXGRID with the bench context CTX and returns the channel and noise variance
%   estimates in the format of ChannelEstimatorPerf. WINDOW is the AveragingWindow of
%   nrChannelEstimate ([] for its automatic choice).

% SPDX-FileCopyrightText: Copyright (C) 2021-2026 Software Radio Systems Limited
% SPDX-License-Identifier: BSD-3-Clause-Open-MPI

function out = estimateToolbox(rxGrid, ctx, window)
    carrier = ctx.Carrier;
    pusch = ctx.PUSCH;
    options = {'CDMLengths', pusch.DMRS.CDMLengths};
    if ~isempty(window)
        options = [options, {'AveragingWindow', window}];
    end
    [out.H, out.NoiseVar] = nrChannelEstimate(carrier, rxGrid, nrPUSCHDMRSIndices(carrier, pusch), ...
        ctx.BetaDMRS * nrPUSCHDMRS(carrier, pusch), options{:});
end
