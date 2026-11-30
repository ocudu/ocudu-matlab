%% Multi-user MIMO for PUSCH
% This script shows how uplink Multi-User MIMO (MU-MIMO) works for the PUSCH:
% four UEs, with two layers each, transmit on the same time and frequency
% resources, and the gNB separates them spatially with its antennas. It
% demonstrates that:
%
% * the gNB must equalize the layers of all the UEs jointly: processing each UE
%   on its own, ignoring the others, leaves too much interference;
% * with orthogonal DM-RS and a standard channel estimator, joint MMSE
%   equalization comes close to the ideal one, even with 256-QAM at the highest
%   code rate;
% * the equalizer can be computed once per bundle of PRBs instead of once per
%   resource element, which reduces its complexity considerably, as long as the
%   bundle is small.
%
% With DM-RS Configuration Type 1, single-symbol DM-RS provides only four
% orthogonal DM-RS ports, not enough for eight layers. The UEs use
% double-symbol DM-RS instead, which provides eight orthogonal DM-RS ports:
% enough for all the eight layers.
%
% The scenario is the following:
%
% * the gNB is equipped with sixteen receive antennas;
% * four UEs transmit on the same time and frequency resources;
% * each UE is equipped with two antennas (two antenna ports) and transmits two
%   layers, one per antenna;
% * the channel between each UE antenna and each gNB antenna is an independent
%   TDL-A fading channel: altogether, the eight layers go through a
%   $16 \times 8$ uncorrelated, frequency-selective fading channel;
% * UE1 to UE4 use DM-RS ports {0, 1}, {2, 3}, {4, 5} and {6, 7};
% * the gNB estimates the channels of all DM-RS ports and equalizes the eight
%   layers.
%
% Unlike in the downlink, the receiver has at least as many antennas as there
% are layers in total, and it can separate the UEs spatially. This requires
% accurate estimates of the channels of all layers. With
% double-symbol DM-RS, the DM-RS of all layers are orthogonal: a standard
% per-port channel estimator can separate them. The price is a second DM-RS
% symbol, which takes the place of one data symbol.
%
% *Warning:* As in the other MU-MIMO tutorials, the procedure that allows
% grouping together UEs to be allocated on the same resources is not included
% in this analysis.

% SPDX-FileCopyrightText: Copyright (C) 2021-2026 Software Radio Systems Limited
% SPDX-License-Identifier: BSD-3-Clause-Open-MPI

% Fix the random generator seed for reproducibility.
rng("default");

%% Carrier and antennas
% We pick a 10-MHz carrier with 30-kHz subcarrier spacing in band n78.
carrier = nrCarrierConfig;
carrier.SubcarrierSpacing = 30;
carrier.NSizeGrid = 25;

% Four UEs with two antennas each and a gNB with sixteen antennas.
numUEs = 4;
numTxAntennasPerUE = 2;
numRxAntennas = 16;

%% PUSCH configuration
% All UEs are allocated on the same PRBs and OFDM symbols, with the same
% modulation and code rate (for simplicity). The transmissions differ in the
% DM-RS ports and in the RNTI (which determines the data scrambling).
puschBase = nrPUSCHConfig;
puschBase.PRBSet = 0:(carrier.NSizeGrid - 1);
puschBase.NumLayers = 2;
puschBase.Modulation = '256QAM';
% DM-RS Configuration Type 1, double symbol, one additional position.
puschBase.DMRS.DMRSConfigurationType = 1;
puschBase.DMRS.DMRSLength = 2;
puschBase.DMRS.DMRSAdditionalPosition = 1;

%%
% Each UE transmits its two layers directly on its two antenna ports, one per
% antenna. With codebook-based transmission, this corresponds to two antenna
% ports, rank two and TPMI 0 (see TS38.211 Table 6.3.1.5-4), whose precoding
% matrix is
%
% $$\mathbf{W}_k = \frac{1}{\sqrt{2}} \left[\begin{array}{cc} 1 & 0 \\ 0 & 1
%   \end{array}\right],$$
%
% where the normalization ensures that the total transmit power for each UE is
% one. Here, we configure a non-codebook-based transmission (for which MATLAB
% does not apply any precoding) and apply $\mathbf{W}_k$ explicitly.
puschBase.TransmissionScheme = 'nonCodebook';
precoders = cell(numUEs, 1);
for iUE = 1:numUEs
    precoders{iUE} = eye(numTxAntennasPerUE) / sqrt(numTxAntennasPerUE);
end

%%
% With DM-RS Configuration Type 1 and double-symbol DM-RS, there are eight DM-RS
% ports divided into two Code Division Multiplexing (CDM) groups (see TS38.211
% Table 6.4.1.1.3-1):
%
% * ports 0, 1, 4 and 5 belong to CDM group 0;
% * ports 2, 3, 6 and 7 belong to CDM group 1.
%
% Within a CDM group, the ports are separated by an orthogonal cover code in
% frequency (ports 0 and 1) and in time, across the two DM-RS symbols (ports 0
% and 4). We assign ports {0, 1} to UE1, {2, 3} to UE2, {4, 5} to UE3 and
% {6, 7} to UE4. All UEs use the same DM-RS sequence: the ports are separated
% only by the cover codes, and they are exactly orthogonal as long as the
% channel does not change over two adjacent subcarriers and the two DM-RS
% symbols.
%
% It is fundamental that no UE transmits data on the resource elements used by
% the DM-RS of the other UEs. This is achieved by signaling that two CDM groups
% are without data. With double-symbol DM-RS and one additional position, as in
% the PUSCH conformance tests of TS38.104, there are two pairs of DM-RS symbols
% (OFDM symbols 2 and 3, and 10 and 11) that carry no data: the slot has ten
% data symbols.
puschBase.DMRS.NumCDMGroupsWithoutData = 2;

numDMRSPorts = 8;
puschConfigs = cell(numUEs, 1);
for iUE = 1:numUEs
    puschConfigs{iUE} = puschBase;
    puschConfigs{iUE}.RNTI = iUE;
    puschConfigs{iUE}.DMRS.DMRSPortSet = (iUE - 1) * puschBase.NumLayers + (0:puschBase.NumLayers-1);
    fprintf('UE%d: DM-RS ports %s.\n', iUE, mat2str(puschConfigs{iUE}.DMRS.DMRSPortSet));
end

%%
% The figure shows the resulting resource grid over one PRB (all PRBs look the
% same). The two CDM groups occupy alternate subcarriers of the DM-RS symbols:
% CDM group 0 carries the DM-RS of UE1 and UE3, and CDM group 1 the DM-RS of
% UE2 and UE4. The data of all UEs occupy the same resource elements.
plotResourceGrid(carrier, puschConfigs);

%% UE transmissions
% Now generate the PUSCH transmissions for all UEs. Each UE transmission (data
% and DM-RS) is precoded with the corresponding precoding matrix onto the two UE
% antenna ports.

% Fix the target code rate.
targetCodeRate = 948 / 1024; % With 256QAM, corresponds to MCS 27 in table qam256 (the highest).

% Generate the transmitted grids.
%
%   txGrids             - the transmitted resource grids (two antenna ports),
%                         one cell per UE;
%   txInfo.Indices      - indices of REs carrying data (common to all UEs);
%   txInfo.TBS          - transport block size (common to all UEs);
%   txInfo.Bits         - transmitted bits, one cell per UE;
%   txInfo.Symbols      - transmitted data symbols (before precoding), one cell
%                         per UE.
[txGrids, txInfo] = transmitPUSCH(carrier, puschConfigs, precoders, targetCodeRate);

%% Channel
% Each UE reaches the gNB through a Tapped Delay Line (TDL) channel (see
% TR38.901 Section 7.7.2). All the channel parameters are set at the end of this
% section:
%
% * the TDL-A power delay profile with a delay spread of 30 ns, as in the TDLA30
%   channels used in the conformance tests of TS38.104;
% * a maximum Doppler shift of 10 Hz, as in the TDLA30-10 conformance channel;
% * low MIMO correlation, that is, independent fading for each pair of transmit
%   and receive antennas.
%
% From the delay spread $\sigma_\tau = 30$ ns and the maximum Doppler shift
% $f_D = 10$ Hz, the usual rules of thumb for a correlation of 50% give a
% coherence bandwidth $\mathrm{BW}_c \approx 1/(5\sigma_\tau) \approx 6.67$ MHz
% and a coherence time $T_c \approx 9/(16 \pi f_D) \approx 17.9$ ms. 256-QAM
% with the highest code rate requires a correlation much closer to one than
% 50%, for which both values are considerably smaller. In time, we assume that
% $T_c$ remains larger than the slot (0.5 ms): the channel changes only
% slightly within the slot, the time cover code of each pair of DM-RS symbols
% is practically orthogonal, and the receiver can average the estimates of the
% two pairs of DM-RS symbols to reduce the noise (see the Channel estimation
% section). In frequency, the carrier (9 MHz) is already wider than
% $\mathrm{BW}_c$ at 50% correlation, and so, at the correlation required by
% 256-QAM: the channel is frequency selective over the carrier and can be
% considered constant only over a few adjacent subcarriers.
%
% On subcarrier $n$ and OFDM symbol $l$, the channel between the two antennas
% of UE $k$ and the sixteen gNB antennas is the $16 \times 2$ matrix
% $\mathbf{F}_k[n, l]$ whose entry in row $r$ and column $t$ is the channel
% between transmit antenna $t \in \{1, 2\}$ of the UE and receive antenna
% $r \in \{1, \dots, 16\}$ of the gNB:
%
% $$\left[\mathbf{F}_k[n, l]\right]_{r,t} = \sum_{p=1}^{P} g_{k,r,t,p}(l)\,
%   e^{-j 2 \pi n \Delta f \tau_p},$$
%
% where $\tau_p$ and $E\left[|g_{k,r,t,p}|^2\right]$ are the delay and the
% average power of the $p$-th tap of the TDL-A profile, $\Delta f$ is the
% subcarrier spacing and the tap gains $g_{k,r,t,p}(l)$ are complex Gaussian
% random processes, very slowly varying with time. The MIMO correlation is low,
% that is, the tap gains are independent for each pair of transmit and receive
% antennas, and the channels of different UEs are independent too. Including
% the precoding, the effective channel of UE $k$ is
% $\mathbf{H}_k[n, l] = \mathbf{F}_k[n, l] \mathbf{W}_k$.
%
% *Remark:* The overall channel $\mathbf{H} = [\mathbf{H}_1, \dots,
% \mathbf{H}_4]$ is a $16 \times 8$ matrix with independent entries: it has
% full column rank (with probability one) and the gNB can separate all eight
% layers, unlike the UEs in the downlink. Moreover, with twice as many antennas
% as layers, the gNB has spare degrees of freedom, which give the equalizer
% diversity against fading. With as many antennas as layers, instead, the
% equalizer would suffer whenever $\mathbf{H}$ is close to singular, which
% happens on some subcarriers because of fading.
channelParams.DelayProfile = 'TDL-A';
channelParams.DelaySpread = 30e-9;
channelParams.MaximumDopplerShift = 10;
channelParams.MIMOCorrelation = 'Low';
channels = cell(numUEs, 1);
for iUE = 1:numUEs
    % A different seed for each UE makes the channels of the UEs independent.
    channels{iUE} = tdlChannel(carrier, numTxAntennasPerUE, numRxAntennas, channelParams, iUE);
end

%%
% The noise variance is set so that the Signal-to-Noise Ratio (SNR) per gNB
% antenna, with respect to the total received power (that is, across all UEs), is
% 30 dB.
snrdB = 30;
allTrueChannels = cell(numUEs, 1);
for iUE = 1:numUEs
    allTrueChannels{iUE} = effectiveChannel(channels{iUE}, precoders{iUE});
end
allTrueChannels = cat(4, allTrueChannels{:});
rxPower = mean(abs(allTrueChannels).^2, 'all') * size(allTrueChannels, 4);
noiseVar = rxPower * 10^(-snrdB / 10);

%%
% Before going on, let us quantify how well the gNB can separate the layers. With
% perfect channel knowledge, the MMSE equalizer achieves, on layer $l$ of
% subcarrier $n$, the mean squared error (MSE)
%
% $$\mathrm{MSE}_l[n] = \left[\left(\mathbf{I} + \mathbf{H}[n]^H \mathbf{H}[n] /
%   \sigma^2\right)^{-1}\right]_{l,l},$$
%
% where $\sigma^2$ is the noise variance, which corresponds to the
% Signal-to-Interference-plus-Noise Ratio (SINR)
% $\mathrm{SINR}_l[n] = 1 / \mathrm{MSE}_l[n] - 1$. Because of fading, both vary
% from subcarrier to subcarrier. The following line shows, for each UE, the
% Error Vector Magnitude (EVM) of the ideal MMSE equalizer, that is, the square
% root of the MSE averaged over the subcarriers of the first OFDM symbol and over
% the two layers of the UE. It is the reference for the EVM of the receivers
% below.
numSubcarriers = size(allTrueChannels, 1);
numLayersTotal = size(allTrueChannels, 4);
subcarrierMSE = zeros(numLayersTotal, numSubcarriers);
for iSubcarrier = 1:numSubcarriers
    Hn = reshape(allTrueChannels(iSubcarrier, 1, :, :), numRxAntennas, []);
    subcarrierMSE(:, iSubcarrier) = real(diag(inv(eye(numLayersTotal) + Hn' * Hn / noiseVar)));
end
idealEVM = sqrt(mean(reshape(subcarrierMSE, puschBase.NumLayers, numUEs, []), [1, 3]));
fprintf('Ideal MMSE EVM [%%]:%s\n', sprintf(' UE%d %.1f;', [1:numUEs; 100 * idealEVM]));

%%
% Why must the equalization be joint? Even with sixteen antennas and independent
% fading, the channels of the layers of different UEs are not orthogonal.
% Suppose the gNB processed each UE on its own and combined the antennas to
% maximize the power of each of its layers (matched filter), without nulling the
% other UEs. On layer $i$, with channel $\mathbf{h}_i$ (a column of
% $\mathbf{H}$), the six layers $j$ of the other UEs would leak into the output
% with a Signal-to-Interference Ratio (SIR)
%
% $$\mathrm{SIR}_i = \frac{\|\mathbf{h}_i\|^4}{\sum_{j \notin \mathcal{L}_k}
%   \left|\mathbf{h}_i^H \mathbf{h}_j\right|^2},$$
%
% where $\mathcal{L}_k$ is the set of layers of UE $k$, the UE of layer $i$.
% The following line shows, for each UE, this SIR averaged over the subcarriers
% of the first OFDM symbol and over the two layers of the UE.
layerUE = repelem(1:numUEs, puschBase.NumLayers);
otherUELayers = layerUE' ~= layerUE;
interferenceToSignal = zeros(numLayersTotal, numSubcarriers);
for iSubcarrier = 1:numSubcarriers
    Hn = reshape(allTrueChannels(iSubcarrier, 1, :, :), numRxAntennas, []);
    crossPower = abs(Hn' * Hn).^2;
    interferenceToSignal(:, iSubcarrier) = sum(crossPower .* otherUELayers, 2) ./ diag(crossPower);
end
matchedFilterSIR = 1 ./ mean(reshape(interferenceToSignal, puschBase.NumLayers, numUEs, []), [1, 3]);
fprintf('Matched-filter SIR [dB]:%s\n', sprintf(' UE%d %.1f;', [1:numUEs; 10 * log10(matchedFilterSIR)]));

%%
% The SIR of the matched filter is only a few dB, far below the SINR of about
% 30 dB of the ideal MMSE equalizer (an EVM of about 3%) and far below what
% 256-QAM needs: ignoring the other UEs is not an option. The MMSE equalizer,
% instead, uses the channels of the layers of all the UEs to null the
% interference of the other UEs on each layer: the equalization must be joint.

%%
% Finally, apply the channels and add noise to obtain the resource grid received
% by the gNB.
rxGrid = receiveGrid(txGrids, channels, noiseVar);

%% Channel estimation
% The gNB needs the channel estimates of all eight layers, that is, of the
% eight DM-RS ports. Since the DM-RS are precoded, each estimate is the
% effective channel of a layer, that is, the propagation channel times the
% corresponding column of the precoding matrix.
%
% We create a joint PUSCH configuration with eight layers spanning all DM-RS
% ports: its layers correspond to the layers of UE1 to UE4, in this order.
puschJoint = puschBase;
puschJoint.NumLayers = numDMRSPorts;
puschJoint.DMRS.DMRSPortSet = 0:(numDMRSPorts - 1);

%%
% All receivers use MATLAB's channel estimator. It despreads the orthogonal
% cover codes in frequency and in time of each CDM group, which separates all
% the ports, and interpolates the estimates on all the resource elements of the
% allocation. The cover codes
% have length two in frequency and in time: the CDM lengths are [2, 2], as given
% by the DM-RS configuration of the eight ports. (The DM-RS configuration of a
% single UE, with ports 0 and 1 only, reports [2, 1], since those ports do not
% need the time cover code.)
%
% After despreading, the estimator averages the despread estimates over a
% window of size `AveragingWindow = [5, 3]`: five DM-RS subcarriers in
% frequency and three despread estimates in time. Between and beyond the DM-RS
% symbols, it interpolates the estimates in time. It also provides the noise
% variance $\hat{\sigma}^2$.
%
% The window is centered on each despread estimate, with the same number of
% neighbors on each side: for this reason, |nrChannelEstimate| requires odd
% window sizes.
%
% In frequency, a wider window averages more noise but follows the frequency
% selectivity of the channel less closely. In this example, five subcarriers
% are about 2 dB better than seven, while nine or more subcarriers are worse.
%
% In time, the despreading of the time cover code turns each pair of DM-RS
% symbols into a single estimate, placed between the two symbols of the pair.
% The four DM-RS symbols thus give only two estimates, one per pair. The window
% of three is truncated at the edges, so it covers only these two estimates:
% both are replaced by their average. Interpolating between two equal values
% gives the same estimate on all OFDM symbols, that is, the channel estimate is
% constant over the slot. Since the channel changes only slightly within the
% slot, this is about 1 dB better than a window of one, which keeps the two
% estimates apart and interpolates linearly between them.
%
% Without the |AveragingWindow| option, |nrChannelEstimate| chooses the window
% from the SNR it estimates. In this example, the estimated SNR is about 35 dB
% and the default window is $[1, 1]$, that is, no averaging at all. In
% frequency, five subcarriers are about 5 dB better than this default.
averagingWindow = [5, 3];

cdmLengths = puschJoint.DMRS.CDMLengths;
[estChannel, estNoise] = nrChannelEstimate(carrier, rxGrid, nrPUSCHDMRSIndices(carrier, puschJoint), ...
    nrPUSCHDMRS(carrier, puschJoint), CDMLengths=cdmLengths, AveragingWindow=averagingWindow);

%%
% The channel is thus estimated on each resource element, that is, on each
% subcarrier $n$ and OFDM symbol $l$. A receiver that computes its equalizer
% once per bundle of PRBs, instead, needs one channel estimate per bundle and
% OFDM symbol: the average of the estimates of the subcarriers $n$ in the set
% $\mathcal{N}_b$ of subcarriers of bundle $b$,
%
% $$\hat{\mathbf{H}}_b[l] = \frac{1}{|\mathcal{N}_b|} \sum_{n \in \mathcal{N}_b}
%   \hat{\mathbf{H}}[n, l].$$
%
% To see how the bundle size affects the performance, we consider bundles of one
% and two PRBs (if the number of PRBs is not a multiple of the bundle size, the
% last bundle includes the remaining PRBs).
equalizerBundleSizes = [1, 2];
numBundleSizes = numel(equalizerBundleSizes);
bundleChannels = cell(numBundleSizes, 1);
for iSize = 1:numBundleSizes
    bundleChannels{iSize} = averageOverBundles(estChannel, equalizerBundleSizes(iSize));
end

%%
% Let us check the accuracy of the channel estimates, on each resource element
% and averaged over bundles of one and two PRBs. For each layer, we compute the
% estimation error relative to the power of the layer channel. The following
% table shows, for each UE, the worst case across its two layers.
estimatorNames = [{'per RE'}, compose('per %d PRB', equalizerBundleSizes)];
layerErrors = layerError(estChannel, allTrueChannels);
for iSize = 1:numBundleSizes
    layerErrors = [layerErrors, layerError(bundleChannels{iSize}, allTrueChannels)]; %#ok<AGROW>
end
estimationError = squeeze(max(reshape(layerErrors, puschBase.NumLayers, numUEs, []), [], 1));
fprintf('\nWorst-case estimation error relative to the layer channel power [dB]:\n');
fprintf('%-6s%s\n', 'UE', sprintf(' %12s', estimatorNames{:}));
for iUE = 1:numUEs
    fprintf('UE%-4d%s\n', iUE, sprintf(' %12.1f', 10 * log10(estimationError(iUE, :))));
end

%%
% With orthogonal DM-RS, the estimates on each resource element have an error of
% about -34 dB. Averaging the estimates over bundles brings back the error caused
% by the variation of the channel within the bundle: about -30 dB with one PRB
% and about -25 dB with two.

%% PUSCH reception
% The gNB decodes the PUSCH of each UE from the corresponding layers. On each
% data resource element, the signal received by the $N_{\mathrm{rx}} = 16$ gNB
% antennas is
%
% $$\mathbf{y} = \sum_{k=1}^{K} \mathbf{H}_k \mathbf{x}_k + \mathbf{n}
%   = \mathbf{H} \mathbf{x} + \mathbf{n},$$
%
% where $K = 4$ is the number of UEs, $\mathbf{x}_k$ contains the two layers of
% UE $k$, $\mathbf{H}_k$ is its $16 \times 2$ effective channel (propagation
% channel times precoding matrix, that is, what the DM-RS-based estimator
% returns), $\mathbf{H} = [\mathbf{H}_1, \dots, \mathbf{H}_K]$ is the
% $16 \times 8$ channel of all layers, $\mathbf{x} = [\mathbf{x}_1^T, \dots,
% \mathbf{x}_K^T]^T$ and $\mathbf{n}$ is white noise with variance $\sigma^2$.
%
% We compare four receivers, presented in the next sections. All of them
% equalize all eight layers jointly with an MMSE equalizer; they differ in the
% channel estimates they use and in the frequency granularity of the equalizer:
%
% * three receivers use the estimated channels: the *per RE* receiver uses one
%   channel estimate per subcarrier and one equalizer per resource element, the
%   *per 1 PRB* and *per 2 PRB* receivers one channel estimate (thus one
%   equalizer) per bundle of one and two PRBs;
% * a *perfect* receiver knows the true channels and noise variance (an
%   oracle), as a reference for the others.
ownLayers = cell(numUEs, 1);
for iUE = 1:numUEs
    ownLayers{iUE} = (iUE - 1) * puschBase.NumLayers + (1:puschBase.NumLayers);
end
bundleNames = compose('per %d PRB', equalizerBundleSizes);
receiverNames = [{'per RE'}, bundleNames, {'perfect'}];
iPerRE = 1;
iPerfect = numBundleSizes + 2;
numReceivers = numel(receiverNames);
eqSymbols = cell(numUEs, numReceivers);
evm = zeros(numUEs, numReceivers);
crcOK = false(numUEs, numReceivers);

%% Receivers with estimated channels
% These receivers apply the MMSE equalizer to all the layers at once:
%
% $$\hat{\mathbf{x}} = \left(\hat{\mathbf{H}}^H \hat{\mathbf{H}}
%   + \hat{\sigma}^2 \mathbf{I}\right)^{-1} \hat{\mathbf{H}}^H \mathbf{y},$$
%
% and take the entries of $\hat{\mathbf{x}}$ that correspond to the layers of
% each UE. Equalizing all layers jointly, the equalizer of each UE nulls the
% layers of the other UEs. The receivers differ in the granularity of the
% channel estimates, and thus of the equalizer:
%
% * the *per RE* receiver uses the estimates $\hat{\mathbf{H}}[n, l]$ of each
%   resource element. The equalizer changes from resource element to resource
%   element:
%
% $$\mathbf{G}[n, l] = \left(\hat{\mathbf{H}}[n, l]^H \hat{\mathbf{H}}[n, l]
%   + \hat{\sigma}^2 \mathbf{I}\right)^{-1} \hat{\mathbf{H}}[n, l]^H, \qquad
%   \hat{\mathbf{x}}[n, l] = \mathbf{G}[n, l] \mathbf{y}[n, l];$$
%
% * the *per 1 PRB* and *per 2 PRB* receivers use the estimates
%   $\hat{\mathbf{H}}_b[l]$ averaged over each bundle $b$ of one or two PRBs.
%   In each OFDM symbol, the equalizer is the same for all the subcarriers of
%   the bundle, and it is computed only once per bundle:
%
% $$\mathbf{G}_b[l] = \left(\hat{\mathbf{H}}_b[l]^H \hat{\mathbf{H}}_b[l]
%   + \hat{\sigma}^2 \mathbf{I}\right)^{-1} \hat{\mathbf{H}}_b[l]^H, \qquad
%   \hat{\mathbf{x}}[n, l] = \mathbf{G}_b[l] \mathbf{y}[n, l]
%   \quad \textrm{for all } n \textrm{ in bundle } b.$$
%
% In terms of complexity, with 25 PRBs and ten data symbols, the per RE receiver
% computes 3000 equalizers per slot, one per data resource element, while the
% bundle receivers compute 250 (bundles of one PRB) and 120 (bundles of two
% PRBs). An implementation that computes the equalizer for every resource
% element, as the OCUDU channel equalizer does, computes one per data resource
% element in all cases.
[rxSym, estCh] = nrExtractResources(txInfo.Indices, rxGrid, estChannel);
[eqSymbols(:, iPerRE), csi] = equalizeJointMMSE(rxSym, estCh, estNoise, ownLayers);
[evm(:, iPerRE), crcOK(:, iPerRE)] = evaluateReception(carrier, puschConfigs, eqSymbols(:, iPerRE), csi, ...
    estNoise, targetCodeRate, txInfo);

for iSize = 1:numBundleSizes
    iReceiver = iPerRE + iSize;
    [rxSym, estCh] = nrExtractResources(txInfo.Indices, rxGrid, bundleChannels{iSize});
    [eqSymbols(:, iReceiver), csi] = equalizeJointMMSE(rxSym, estCh, estNoise, ownLayers);
    [evm(:, iReceiver), crcOK(:, iReceiver)] = evaluateReception(carrier, puschConfigs, eqSymbols(:, iReceiver), ...
        csi, estNoise, targetCodeRate, txInfo);
end

%% Perfect receiver
% The perfect receiver applies the MMSE equalizer to all the layers at once,
% with the true channel and the true noise variance $\sigma^2$ instead of their
% estimates. The equalizer is computed for each resource element, that is, for
% each subcarrier $n$ and OFDM symbol $l$, with the true channel
% $\mathbf{H}[n, l]$ of that resource element:
%
% $$\hat{\mathbf{x}}[n, l] = \left(\mathbf{H}[n, l]^H \mathbf{H}[n, l]
%   + \sigma^2 \mathbf{I}\right)^{-1} \mathbf{H}[n, l]^H \mathbf{y}[n, l].$$
%
% It thus follows the frequency selectivity of the channel exactly, without any
% of the bundling assumed by the estimators.
%
% It is not a realizable receiver, but it shows the best that an MMSE equalizer
% can do in this scenario: its EVM corresponds to the ideal MMSE EVM computed
% above, and any gap between the other receivers and this one is due to
% estimation errors.

% True channel of each data resource element: nrEqualizeMMSE then computes one
% MMSE equalizer per resource element.
[rxSym, trueCh] = nrExtractResources(txInfo.Indices, rxGrid, allTrueChannels);
[eqSymbols(:, iPerfect), csi] = equalizeJointMMSE(rxSym, trueCh, noiseVar, ownLayers);
[evm(:, iPerfect), crcOK(:, iPerfect)] = evaluateReception(carrier, puschConfigs, eqSymbols(:, iPerfect), csi, ...
    noiseVar, targetCodeRate, txInfo);

%% Comparison of the receivers
% The equalized constellations and the EVM show how well each receiver
% separates the layers. The bar plot summarizes, for each receiver, the EVM
% averaged over all UEs, that is, the square root of the mean of the squared
% EVM of the UEs:
%
% $$\overline{\mathrm{EVM}} = \sqrt{\frac{1}{K} \sum_{k=1}^{K}
%   \mathrm{EVM}_k^2}.$$
plotConstellations(eqSymbols, receiverNames, crcOK, evm);

averageEVM = sqrt(mean(evm.^2, 1));
plotAverageEVM(averageEVM, receiverNames);

% Print a summary.
crcStrings = {'KO', 'OK'};
fprintf('\n%-6s %-14s %8s %6s\n', 'UE', 'Receiver', 'EVM [%]', 'CRC');
for iUE = 1:numUEs
    for iReceiver = 1:numReceivers
        fprintf('UE%-4d %-14s %8.1f %6s\n', iUE, receiverNames{iReceiver}, 100 * evm(iUE, iReceiver), ...
            crcStrings{crcOK(iUE, iReceiver) + 1});
    end
end

%%
% The highest MCS used here (256-QAM with code rate 948/1024) leaves no margin
% for estimation errors. The perfect receiver decodes the PUSCH of all UEs, with
% an EVM in line with the ideal MMSE EVM printed above. The per RE receiver
% has an EVM only about 1.15 times that of the perfect receiver (about 1.3 dB
% of SINR) and also decodes the PUSCH of all UEs.
%
% Computing the equalizer once per bundle of PRBs reduces its complexity
% considerably (250 and 120 equalizers per slot with bundles of one and two
% PRBs, instead of 3000), at the price of ignoring the variation of the channel
% within the bundle. With bundles of one PRB, the price is small: the EVM is
% about 1.2 times that of the per RE receiver (about 1.6 dB of SINR), and the
% receiver still decodes the PUSCH of all UEs, even with the highest MCS. With
% bundles of two PRBs, the EVM is about 1.75 times that of the per RE receiver
% (about 5 dB of SINR): the variation of the TDL-A channel within the bundle is
% too much for the highest MCS, and the receiver fails to decode the PUSCH of
% all UEs. Equalizing per PRB is thus a good trade-off between complexity and
% performance.

%% Final remarks
% This example shows that, in uplink MU-MIMO:
%
% * the gNB must equalize the layers of all the co-scheduled UEs jointly: a
%   receiver that processed each UE on its own, without nulling the other UEs,
%   would see an SIR of only a few dB, while the joint MMSE equalizer reaches
%   an SINR of about 30 dB with perfect channel knowledge;
% * with orthogonal DM-RS, a standard per-port channel estimator is accurate
%   enough: the per RE receiver is within about 1.3 dB of the perfect one and
%   decodes the PUSCH with 256-QAM and the highest code rate;
% * the equalizer can be computed once per PRB, with twelve times fewer
%   equalizer computations than once per resource element, for a loss of about
%   1.6 dB; larger bundles lose too much with a high MCS.
%
% Regarding the DM-RS, double-symbol DM-RS:
%
% * makes the DM-RS of all the eight layers orthogonal: a standard per-port
%   channel estimator is enough;
% * provides twelve DM-RS resource elements per PRB and CDM group, enough to
%   separate the four ports of the CDM group within a few subcarriers, which
%   follows the frequency selectivity of the channel well;
% * costs one OFDM symbol of data per DM-RS position: with the same MCS, the
%   transport block is smaller than with single-symbol DM-RS (here, ten data
%   symbols per slot instead of twelve);
% * provides at most eight orthogonal ports with DM-RS Configuration Type 1
%   (twelve with Type 2);
% * relies on the time cover code: the channel must not change between the two
%   DM-RS symbols of a pair, which holds here (maximum Doppler shift of 10 Hz)
%   but not at high speed.
%
% The TDLA30 channel used here has a short delay spread, which is favorable for
% channel estimation. With longer delay spreads, such as those of the TDLB100 and
% TDLC300 conformance channels, the channel varies faster in frequency: the
% estimators must average over fewer subcarriers, the estimation error grows,
% and the bundles of the equalizer must be smaller.
%
% Finally, the gNB can separate the UEs spatially only if it has at least as
% many antennas as the total number of layers and the channels of the UEs are
% not too correlated: the gNB must still choose the UEs to co-schedule
% carefully.



%% Helper functions

% Simulates the PUSCH transmissions of several UEs.
% Inputs:
%    carrier            - carrier configuration;
%    puschConfigs       - cell array of PUSCH configurations, one per UE;
%    precoders          - cell array of precoding matrices (antennas x layers),
%                         one per UE;
%    targetCodeRate     - target code rate, assumed common for all UEs.
%
% Outputs:
%   txGrids             - the transmitted resource grids, one cell per UE;
%   txInfo.Indices      - indices of REs carrying data (common to all UEs);
%   txInfo.TBS          - transport block size (common to all UEs);
%   txInfo.Bits         - transmitted bits, one cell per UE;
%   txInfo.Symbols      - transmitted data symbols (before precoding), one cell
%                         per UE.
function [txGrids, txInfo] = transmitPUSCH(carrier, puschConfigs, precoders, targetCodeRate)
    numUEs = numel(puschConfigs);
    txGrids = cell(numUEs, 1);
    txInfo.Bits = cell(numUEs, 1);
    txInfo.Symbols = cell(numUEs, 1);
    for iUE = 1:numUEs
        pusch = puschConfigs{iUE};

        % Data and DM-RS indices. Since all UEs consider two CDM groups without
        % data, the data indices are the same for all of them.
        [dataIndices, indicesInfo] = nrPUSCHIndices(carrier, pusch);
        dmrsIndices = nrPUSCHDMRSIndices(carrier, pusch);

        % Encode a random transport block.
        tbs = nrTBS(pusch.Modulation, pusch.NumLayers, numel(pusch.PRBSet), indicesInfo.NREPerPRB, targetCodeRate);
        bits = randi([0, 1], tbs, 1, 'int8');
        encUL = nrULSCH(TargetCodeRate=targetCodeRate);
        encUL.setTransportBlock(bits);
        rv = 0;
        cw = encUL(pusch.Modulation, pusch.NumLayers, indicesInfo.G, rv);

        % Modulate and map the data and the DM-RS onto the layers.
        dataSymbols = nrPUSCH(carrier, pusch, cw);
        layerGrid = nrResourceGrid(carrier, pusch.NumLayers);
        layerGrid(dataIndices) = dataSymbols;
        layerGrid(dmrsIndices) = nrPUSCHDMRS(carrier, pusch);

        % Precode: each antenna port is a linear combination of the layers.
        W = precoders{iUE};
        numAntennas = size(W, 1);
        gridSize = size(layerGrid);
        precoded = reshape(layerGrid, [], pusch.NumLayers) * W.';
        txGrids{iUE} = reshape(precoded, [gridSize(1:2), numAntennas]);

        txInfo.Bits{iUE} = bits;
        txInfo.Symbols{iUE} = dataSymbols;
    end
    txInfo.Indices = dataIndices;
    txInfo.TBS = tbs;
end % of function [txGrids, txInfo] = transmitPUSCH(carrier, puschConfigs, precoders, targetCodeRate)


% Generates the frequency response of a TDL channel between a UE and the gNB
% over one slot. The channel is generated with the path gains of nrTDLChannel
% and the frequency response is obtained with nrPerfectChannelEstimate, after
% compensating the delay of the channel filters (perfect timing).
% Inputs:
%    carrier            - carrier configuration;
%    numTxAntennas      - number of UE antennas;
%    numRxAntennas      - number of gNB antennas;
%    params             - structure with the TDL channel parameters:
%                         DelayProfile, DelaySpread (in seconds),
%                         MaximumDopplerShift (in hertz) and MIMOCorrelation;
%    seed               - seed of the random generator of the channel.
%
% Output:
%    H                  - channel frequency response, with dimensions number of
%                         subcarriers x number of OFDM symbols x number of
%                         receive antennas x number of transmit antennas.
function H = tdlChannel(carrier, numTxAntennas, numRxAntennas, params, seed)
    ofdmInfo = nrOFDMInfo(carrier);

    channel = nrTDLChannel;
    channel.DelayProfile = params.DelayProfile;
    channel.DelaySpread = params.DelaySpread;
    channel.MaximumDopplerShift = params.MaximumDopplerShift;
    channel.MIMOCorrelation = params.MIMOCorrelation;
    channel.NumTransmitAntennas = numTxAntennas;
    channel.NumReceiveAntennas = numRxAntennas;
    channel.SampleRate = ofdmInfo.SampleRate;
    channel.RandomStream = 'mt19937ar with seed';
    channel.Seed = seed;
    % Only the path gains are needed, not the filtered waveform.
    channel.ChannelFiltering = false;
    channel.NumTimeSamples = sum(ofdmInfo.SymbolLengths(1:carrier.SymbolsPerSlot));

    [pathGains, sampleTimes] = channel();
    pathFilters = getPathFilters(channel);
    offset = nrPerfectTimingEstimate(pathGains, pathFilters);
    H = nrPerfectChannelEstimate(carrier, pathGains, pathFilters, offset, sampleTimes);
end % of function H = tdlChannel(...)


% Applies the channels H (subcarriers x OFDM symbols x Rx antennas x Tx
% antennas, one cell per UE) to the transmitted resource grids of the UEs, adds
% the contributions together and adds noise with the given variance.
function rxGrid = receiveGrid(txGrids, channels, noiseVar)
    [numSubcarriers, numSymbols, numRxAntennas, ~] = size(channels{1});
    rxGrid = complex(zeros(numSubcarriers, numSymbols, numRxAntennas));
    for iUE = 1:numel(txGrids)
        numTxAntennas = size(channels{iUE}, 4);
        txGrid = reshape(txGrids{iUE}, numSubcarriers, numSymbols, 1, numTxAntennas);
        rxGrid = rxGrid + sum(channels{iUE} .* txGrid, 4);
    end

    rxGrid = rxGrid + (randn(size(rxGrid)) + 1j * randn(size(rxGrid))) * sqrt(noiseVar / 2);
end


% Averages the channel estimates H (subcarriers x OFDM symbols x receive
% antennas x layers) over the subcarriers of each bundle of PRBs and returns them
% with the same dimensions, constant within each bundle. If the number of PRBs is
% not a multiple of the bundle size, the last bundle includes the remaining PRBs.
function Hbundle = averageOverBundles(H, prbBundleSize)
    numSubcarriers = size(H, 1);
    numBundles = max(floor(numSubcarriers / 12 / prbBundleSize), 1);
    subcarrierBundle = min(floor((0:numSubcarriers - 1)' / 12 / prbBundleSize), numBundles - 1) + 1;
    Hbundle = H;
    for iBundle = 1:numBundles
        subcarriers = (subcarrierBundle == iBundle);
        Hbundle(subcarriers, :, :, :) = repmat(mean(H(subcarriers, :, :, :), 1), nnz(subcarriers), 1);
    end
end


% Equalizes all layers jointly with an MMSE equalizer and splits the result per
% UE.
% Inputs:
%    rxSym              - received data symbols, with dimensions number of
%                         resource elements x number of receive antennas;
%    estChannel         - estimated channels of all layers, with dimensions
%                         number of resource elements x number of receive
%                         antennas x number of layers;
%    noiseVar           - noise variance;
%    ownLayers          - cell array with the layer indices of each UE.
%
% Outputs:
%    eqSymbols          - equalized symbols, one cell per UE;
%    csi                - channel state information, one cell per UE.
function [eqSymbols, csi] = equalizeJointMMSE(rxSym, estChannel, noiseVar, ownLayers)
    numUEs = numel(ownLayers);
    [eqAll, csiAll] = nrEqualizeMMSE(rxSym, estChannel, noiseVar);

    eqSymbols = cell(numUEs, 1);
    csi = cell(numUEs, 1);
    for iUE = 1:numUEs
        eqSymbols{iUE} = eqAll(:, ownLayers{iUE});
        csi{iUE} = csiAll(:, ownLayers{iUE});
    end
end % of function [eqSymbols, csi] = equalizeJointMMSE(rxSym, estChannel, noiseVar, ownLayers)


% Decodes the PUSCH of all UEs from their equalized symbols and compares the
% result with the transmitted data.
% Inputs:
%    carrier            - carrier configuration;
%    puschConfigs       - cell array of PUSCH configurations, one per UE;
%    eqSymbols          - equalized symbols, one cell per UE;
%    csi                - channel state information, one cell per UE;
%    noiseVar           - noise variance after equalization;
%    targetCodeRate     - target code rate, common to all UEs;
%    txInfo             - transmission information, as returned by
%                         transmitPUSCH.
%
% Outputs:
%    evm                - error vector magnitude of each UE;
%    crcOK              - true for the UEs whose transport block is decoded
%                         correctly.
function [evm, crcOK] = evaluateReception(carrier, puschConfigs, eqSymbols, csi, noiseVar, targetCodeRate, txInfo)
    numUEs = numel(puschConfigs);
    evm = zeros(numUEs, 1);
    crcOK = false(numUEs, 1);
    for iUE = 1:numUEs
        eq = eqSymbols{iUE};
        txSym = txInfo.Symbols{iUE};
        evm(iUE) = sqrt(mean(abs(eq(:) - txSym(:)).^2) / mean(abs(txSym(:)).^2));

        bits = receivePUSCH(carrier, puschConfigs{iUE}, eq, csi{iUE}, noiseVar, targetCodeRate, txInfo.TBS);
        crcOK(iUE) = isequal(bits, txInfo.Bits{iUE});
    end
end % of function [evm, crcOK] = evaluateReception(...)


% Computes the effective channel H * W for each resource element. The channel H
% has dimensions number of subcarriers x number of OFDM symbols x number of
% receive antennas x number of transmit antennas, the effective channel number
% of subcarriers x number of OFDM symbols x number of receive antennas x number
% of layers.
function Heff = effectiveChannel(H, W)
    [numSubcarriers, numSymbols, numRxAntennas, numTxAntennas] = size(H);
    Heff = reshape(reshape(H, [], numTxAntennas) * W, numSubcarriers, numSymbols, numRxAntennas, size(W, 2));
end


% Computes the estimation error of each layer over the whole slot, relative to
% the power of the layer channel. Both the estimated and the true channels have
% dimensions number of subcarriers x number of OFDM symbols x number of receive
% antennas x number of layers.
function err = layerError(estChannel, trueChannel)
    err = squeeze(mean(abs(estChannel - trueChannel).^2, [1, 2, 3]) ./ mean(abs(trueChannel).^2, [1, 2, 3]));
end


% Equalized symbols to bits: demodulates, descrambles and decodes the PUSCH. The
% soft bits are weighted by the channel state information (CSI) provided by the
% equalizer, that is, by the post-equalization SINR of each resource element and
% layer.
function bits = receivePUSCH(carrier, pusch, eqSymbols, csi, noiseVar, targetCodeRate, tbs)
    [llrs, rxSymbols] = nrPUSCHDecode(carrier, pusch, eqSymbols, noiseVar);
    csi = nrLayerDemap(csi);
    bitsPerSymbol = length(llrs) / length(rxSymbols);
    llrs = llrs .* repelem(csi{1}, bitsPerSymbol);

    decUL = nrULSCHDecoder;
    decUL.TargetCodeRate = targetCodeRate;
    decUL.TransportBlockLength = tbs;
    rv = 0;
    bits = decUL(llrs, pusch.Modulation, pusch.NumLayers, rv);
end


% Plots the EVM averaged over all UEs for each receiver, with the value on top of
% each bar.
function plotAverageEVM(averageEVM, receiverNames)
    figure
    bars = bar(categorical(receiverNames, receiverNames), 100 * averageEVM, 0.6, ...
        FaceColor=double([0x2a, 0x78, 0xd6]) / 255, EdgeColor='none');
    text(bars.XEndPoints, bars.YEndPoints, compose('%.1f%%', 100 * averageEVM), ...
        HorizontalAlignment='center', VerticalAlignment='bottom', FontSize=10);
    ylim([0, 1.15 * max(100 * averageEVM)])
    ylabel('Average EVM [%]')
    title('EVM averaged over all UEs')
    set(gca, XGrid='off', YGrid='on', GridAlpha=0.15, Box='off')
end


% Plots the equalized constellations for all UEs (rows) and receivers (columns),
% reporting the CRC check result and the EVM in the title.
function plotConstellations(eqSymbols, receiverNames, crcOK, evm)
    [numUEs, numReceivers] = size(eqSymbols);
    crcStrings = {'CRC KO', 'CRC OK'};
    figure(Position=[100, 100, 1000, 1000])
    tiledlayout(numUEs, numReceivers);
    for iUE = 1:numUEs
        for iReceiver = 1:numReceivers
            nexttile
            sym = eqSymbols{iUE, iReceiver};
            plot(real(sym(:)), imag(sym(:)), '.', MarkerSize=2);
            axis equal
            axis([-1.5, 1.5, -1.5, 1.5])
            grid on
            title({sprintf('UE%d - %s', iUE, receiverNames{iReceiver}), sprintf('%s - EVM %.1f%%', ...
                crcStrings{crcOK(iUE, iReceiver) + 1}, 100 * evm(iUE, iReceiver))}, FontSize=9)
        end
    end
end

% Plots the resource grid of the PUSCH transmissions over the first PRB: data
% and DM-RS of each CDM group.
function plotResourceGrid(carrier, puschConfigs)
    numSubcarriers = carrier.NSizeGrid * 12;
    numSymbols = carrier.SymbolsPerSlot;
    grid = zeros(numSubcarriers, numSymbols);

    % Data resource elements, the same for all UEs.
    dataSub = nrPUSCHIndices(carrier, puschConfigs{1}, IndexStyle='subscript');
    grid(sub2ind(size(grid), double(dataSub(:, 1)), double(dataSub(:, 2)))) = 1;

    % DM-RS resource elements, labeled by CDM group.
    for iUE = 1:numel(puschConfigs)
        cdmGroups = puschConfigs{iUE}.DMRS.CDMGroups;
        dmrsSub = double(nrPUSCHDMRSIndices(carrier, puschConfigs{iUE}, IndexStyle='subscript'));
        grid(sub2ind(size(grid), dmrsSub(:, 1), dmrsSub(:, 2))) = 2 + cdmGroups(dmrsSub(:, 3));
    end

    figure(Position=[100, 100, 800, 450])
    imagesc(0:(numSymbols - 1), 0:11, grid(1:12, :));
    axis xy
    colors = [0.75 0.75 0.75; 0 0.45 0.74; 0.85 0.33 0.1];
    colormap(colors);
    clim([0.5, 3.5]);
    % Legend with one patch per color.
    hold on
    patches = gobjects(3, 1);
    for iColor = 1:3
        patches(iColor) = patch(NaN, NaN, colors(iColor, :));
    end
    hold off
    legend(patches, {'Data', 'DM-RS CDM group 0 (UE1, UE3)', 'DM-RS CDM group 1 (UE2, UE4)'}, ...
        Location='southoutside', Orientation='horizontal');
    set(gca, XTick=0:(numSymbols - 1), YTick=0:11);
    xlabel('OFDM symbol');
    ylabel('Subcarrier');
    title('PUSCH resource grid (first PRB)');
end
