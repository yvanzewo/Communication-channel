clear; close all; clc;

%% ============================================================
%  CHANNEL IMPULSE RESPONSE FROM RAY-TRACING PATHS
%
%  h(tau) = sum_n a_n delta(tau - tau_n)
%
%  where:
%       tau_n = d_n / c
%       a_n   = h_e * E_n / sqrt(8*RaRX)
%
%  Therefore:
%       |a_n|^2 = P_RX,n
%  ============================================================

%% ============================================================
%  USER PARAMETERS
%  ============================================================

maxReflectionsGenerated = 3;    % generate paths up to 3 reflections
maxReflectionsToPlot    = 3;    % plot paths up to this number of reflections

plotMode = 'all';               % 'all' or 'selected'
selectedPathId = NaN;           % only used if plotMode = 'selected'

Fs = 1e9;                       % sampling frequency for impulse response display [Hz]
useRelativeDelays = true;       % true: first path delay is shifted to 0 ns

%% ============================================================
%  RF PARAMETERS
%  ============================================================

c = 3e8;                        % speed of light [m/s]
f = 26e9;                       % carrier frequency [Hz]
lambda = c/f;                   % wavelength [m]
beta = 2*pi/lambda;             % phase constant in air [rad/m]

PTX_dBm = 20;                   % transmit power [dBm]
PTX_W = dBm2W(PTX_dBm);         % transmit power [W]

% Vertical lossless half-wave dipoles in horizontal propagation plane
GTX = 16/(3*pi);                % TX gain, linear
GRX = 16/(3*pi);                % RX gain, linear

EIRP_W = PTX_W * GTX;           % equivalent isotropically radiated power [W]

% |E0| = sqrt(60*EIRP)
E0_abs = sqrt(60*EIRP_W);

% Transversal effective height of RX half-wave dipole
% h_e = lambda/pi
heRX = lambda/pi;

% RX antenna resistance
RaRX = 73;                      % [ohm]

%% Store RF parameters
params.c = c;
params.f = f;
params.lambda = lambda;
params.beta = beta;
params.PTX_dBm = PTX_dBm;
params.PTX_W = PTX_W;
params.GTX = GTX;
params.GRX = GRX;
params.EIRP_W = EIRP_W;
params.E0_abs = E0_abs;
params.heRX = heRX;
params.RaRX = RaRX;

%% ============================================================
%  BUILD ENVIRONMENT AND SCENARIO
%  ============================================================

env = buildApartmentModel();
scenario = buildScenario();

%% ============================================================
%  ENUMERATE RAY PATHS
%  ============================================================

paths = enumeratePaths(env, scenario, maxReflectionsGenerated);
paths = sortPaths(paths);

fprintf('============================================================\n');
fprintf('CHANNEL IMPULSE RESPONSE: RAY-TRACING INPUT\n');
fprintf('============================================================\n');
fprintf('Number of walls               : %d\n', numel(env.walls));
fprintf('Maximum generated reflections : %d\n', maxReflectionsGenerated);
fprintf('Number of valid paths         : %d\n', numel(paths));
fprintf('BS position                   : [%.2f, %.2f] m\n', scenario.BS(1), scenario.BS(2));
fprintf('UE position                   : [%.2f, %.2f] m\n', scenario.UE(1), scenario.UE(2));
fprintf('============================================================\n\n');

%% Optional: draw ray paths
drawApartmentAndPaths(env, scenario, paths, maxReflectionsToPlot, plotMode, selectedPathId);

%% ============================================================
%  COMPUTE CHANNEL IMPULSE RESPONSE
%  ============================================================

cir = computeImpulseResponseFromPaths(paths, env, params, Fs, useRelativeDelays);

%% Print numerical summary
printImpulseResponseSummary(cir);

%% Plot impulse response and power delay profile
plotChannelImpulseResponse(cir);
plotPowerDelayProfile(cir);
plotPowerDelayProfileLinear(cir);

%% ============================================================
%  LOCAL FUNCTIONS
%  ============================================================

function cir = computeImpulseResponseFromPaths(paths, env, params, Fs, useRelativeDelays)
    % Compute the multipath channel impulse response:
    %
    % h(tau) = sum_n a_n delta(tau - tau_n)
    %
    % with:
    % tau_n = d_n / c
    %
    % and:
    % a_n = h_e * E_n / sqrt(8*RaRX)
    %
    % Therefore:
    % |a_n|^2 = received power contribution of path n.

    if nargin < 5
        useRelativeDelays = true;
    end

    N = numel(paths);

    tau_abs = zeros(N, 1);
    d_eff = zeros(N, 1);

    E_path = complex(zeros(N, 1));
    a_path = complex(zeros(N, 1));

    P_path_W = zeros(N, 1);

    nRef = zeros(N, 1);
    nTrans = zeros(N, 1);

    coeff_total = complex(zeros(N, 1));

    for n = 1:N
        path = paths(n);

        nRef(n) = path.nReflections;
        nTrans(n) = path.nTransmissions;

        %% Effective distance of path n
        d_eff(n) = computeEffectiveDistance(path);

        %% Product of reflection and transmission coefficients
        coeff_total(n) = computeTotalInteractionCoefficient(path, env, params);

        %% Electric-field phasor of path n
        E_path(n) = coeff_total(n) * params.E0_abs * ...
            exp(-1j * params.beta * d_eff(n)) / d_eff(n);

        %% Impulse-response coefficient
        % a_n is defined such that |a_n|^2 = P_RX,n
        a_path(n) = params.heRX * E_path(n) / sqrt(8 * params.RaRX);

        %% Path power contribution
        P_path_W(n) = abs(a_path(n))^2;

        %% Absolute delay
        tau_abs(n) = d_eff(n) / params.c;
    end

    %% Use absolute or relative delays
    if useRelativeDelays
        tau = tau_abs - min(tau_abs);
    else
        tau = tau_abs;
    end

    %% Discretize h(tau) on a time grid
    Ts = 1/Fs;

    sampleIndex = round(tau / Ts) + 1;
    nSamples = max(sampleIndex);

    h_discrete = complex(zeros(nSamples, 1));
    pdp_discrete_W = zeros(nSamples, 1);

    for n = 1:N
        k = sampleIndex(n);

        % Coherent sum of complex amplitudes in the same delay bin
        h_discrete(k) = h_discrete(k) + a_path(n);

        % Non-coherent PDP: powers add
        pdp_discrete_W(k) = pdp_discrete_W(k) + P_path_W(n);
    end

    t_axis = (0:nSamples-1).' * Ts;

    %% Average and coherent received powers
    PRX_avg_W = sum(P_path_W);
    PRX_avg_dBm = W2dBm_local(PRX_avg_W);

    PRX_coherent_W = abs(sum(a_path))^2;
    PRX_coherent_dBm = W2dBm_local(PRX_coherent_W);

    %% Delay-spread quantities
    if PRX_avg_W > 0
        tau_mean = sum(P_path_W .* tau) / sum(P_path_W);
        tau_rms = sqrt(sum(P_path_W .* (tau - tau_mean).^2) / sum(P_path_W));
    else
        tau_mean = NaN;
        tau_rms = NaN;
    end

    %% Store all results
    cir.Fs = Fs;
    cir.Ts = Ts;

    cir.tau_abs = tau_abs;
    cir.tau_abs_ns = tau_abs * 1e9;

    cir.tau = tau;
    cir.tau_ns = tau * 1e9;

    cir.d_eff = d_eff;

    cir.E_path = E_path;
    cir.a_path = a_path;

    cir.P_path_W = P_path_W;
    cir.P_path_dBm = W2dBm_local(P_path_W);

    cir.coeff_total = coeff_total;
    cir.coeff_abs = abs(coeff_total);
    cir.coeff_phase_deg = rad2deg(angle(coeff_total));

    cir.nRef = nRef;
    cir.nTrans = nTrans;

    cir.sampleIndex = sampleIndex;

    cir.t_axis = t_axis;
    cir.t_axis_ns = t_axis * 1e9;

    cir.h_discrete = h_discrete;
    cir.h_discrete_abs = abs(h_discrete);

    cir.pdp_discrete_W = pdp_discrete_W;
    cir.pdp_discrete_dBm = W2dBm_local(pdp_discrete_W);

    cir.PRX_avg_W = PRX_avg_W;
    cir.PRX_avg_dBm = PRX_avg_dBm;

    cir.PRX_coherent_W = PRX_coherent_W;
    cir.PRX_coherent_dBm = PRX_coherent_dBm;

    cir.tau_mean = tau_mean;
    cir.tau_rms = tau_rms;

    cir.tau_mean_ns = tau_mean * 1e9;
    cir.tau_rms_ns = tau_rms * 1e9;

    cir.nPaths = N;
end

function scenario = buildScenario()
    % BS at the center of the indoor environment
    % UE in another room

    %scenario.BS = [10.0, 12.5];
    scenario.BS = [2, 1.5];
    scenario.UE = [17.8, 22.5];
end

function d_eff = computeEffectiveDistance(path)
    % Effective path distance:
    %
    % d_eff = d_air + sum_t e_w / cos(theta_t)
    %
    % path.totalLength is the geometrical ray length drawn using wall
    % centre-lines. The additional term accounts for propagation inside
    % finite-thickness walls.

    d_eff = path.totalLength;

    for t = 1:numel(path.transmissions)
        theta_t = path.transmissions(t).theta_t;
        thickness = path.transmissions(t).thickness;

        d_eff = d_eff + thickness / cos(theta_t);
    end
end

function coeff_total = computeTotalInteractionCoefficient(path, env, params)
    % Compute:
    %
    % coeff_total = product(Gamma_m) * product(T_m)
    %
    % Gamma_m is used for reflections.
    % T_m is used for transmissions.

    coeff_total = 1;

    %% Reflection coefficients
    for r = 1:numel(path.reflections)
        wallId = path.reflections(r).wallId;
        wall = env.walls(wallId);

        theta_i = path.reflections(r).theta_i;

        [Gamma_m, ~, ~, ~] = slabReflectionTransmission(theta_i, wall, params);

        coeff_total = coeff_total * Gamma_m;
    end

    %% Transmission coefficients
    for t = 1:numel(path.transmissions)
        wallId = path.transmissions(t).wallId;
        wall = env.walls(wallId);

        theta_i = path.transmissions(t).theta_i;

        [~, T_m, ~, ~] = slabReflectionTransmission(theta_i, wall, params);

        coeff_total = coeff_total * T_m;
    end
end

function [Gamma_m, T_m, Gamma_perp, q] = slabReflectionTransmission(theta_i, wall, params)
    % Slab reflection and transmission coefficients.
    %
    % Perpendicular polarization:
    %
    % Gamma_perp(theta_i) =
    %   (cos(theta_i) - sqrt(er - sin(theta_i)^2)) /
    %   (cos(theta_i) + sqrt(er - sin(theta_i)^2))
    %
    % Slab coefficients:
    %
    % Gamma_m = Gamma_perp * (1 - exp(-2j*q)) /
    %           (1 - Gamma_perp^2 * exp(-2j*q))
    %
    % T_m = exp(-1j*q) * (1 - Gamma_perp^2) /
    %       (1 - Gamma_perp^2 * exp(-2j*q))

    er = wall.er;
    ew = wall.thickness;

    Gamma_perp = (cos(theta_i) - sqrt(er - sin(theta_i).^2)) ./ ...
                 (cos(theta_i) + sqrt(er - sin(theta_i).^2));

    q = params.beta * ew * sqrt(er - sin(theta_i).^2);

    Gamma_m = Gamma_perp .* (1 - exp(-2j*q)) ./ ...
              (1 - Gamma_perp.^2 .* exp(-2j*q));

    T_m = exp(-1j*q) .* (1 - Gamma_perp.^2) ./ ...
          (1 - Gamma_perp.^2 .* exp(-2j*q));
end

function printImpulseResponseSummary(cir)
    fprintf('============================================================\n');
    fprintf('CHANNEL IMPULSE RESPONSE SUMMARY\n');
    fprintf('============================================================\n');
    fprintf('Number of multipath components       : %d\n', cir.nPaths);
    fprintf('Sampling frequency for display       : %.2f GHz\n', cir.Fs/1e9);
    fprintf('Sampling period                      : %.3f ns\n', cir.Ts*1e9);
    fprintf('Average received power <PRX>         : %.3e W = %.2f dBm\n', ...
        cir.PRX_avg_W, cir.PRX_avg_dBm);
    fprintf('Coherent received power              : %.3e W = %.2f dBm\n', ...
        cir.PRX_coherent_W, cir.PRX_coherent_dBm);
    fprintf('Mean excess delay                    : %.3f ns\n', cir.tau_mean_ns);
    fprintf('RMS delay spread                     : %.3f ns\n', cir.tau_rms_ns);
    fprintf('============================================================\n\n');

    T = table( ...
        (1:cir.nPaths).', ...
        cir.nRef, ...
        cir.nTrans, ...
        cir.d_eff, ...
        cir.tau_ns, ...
        cir.coeff_abs, ...
        cir.coeff_phase_deg, ...
        cir.P_path_dBm, ...
        'VariableNames', { ...
        'PathIndex', ...
        'Nref', ...
        'Ntrans', ...
        'd_eff_m', ...
        'Delay_ns', ...
        'AbsCoeff', ...
        'CoeffPhase_deg', ...
        'Ppath_dBm'});

    disp(T);
end

function plotChannelImpulseResponse(cir)
    % Plot normalized magnitude of the complex impulse response.

    figure('Color','w');
    hold on; grid on;

    h_abs = abs(cir.a_path);

    h_norm_dB = 20*log10(h_abs / max(h_abs));

    stem(cir.tau_ns, h_norm_dB, 'filled', 'LineWidth', 1.5);

    xlabel('Delay \tau [ns]');
    ylabel('|h(\tau)| normalized [dB]');
    title('Channel impulse response magnitude');

    ylim([min(h_norm_dB)-5, 5]);
end

function plotPowerDelayProfile(cir)
    % Plot the power delay profile in dBm.

    figure('Color','w');
    hold on; grid on;

    stem(cir.tau_ns, cir.P_path_dBm, 'filled', 'LineWidth', 1.5);

    xlabel('Delay \tau [ns]');
    ylabel('Path power [dBm]');
    title('Power delay profile');

    txt = sprintf(['<P_{RX}> = %.2f dBm\n', ...
                   '\\tau_{mean} = %.2f ns\n', ...
                   '\\tau_{rms} = %.2f ns'], ...
                   cir.PRX_avg_dBm, ...
                   cir.tau_mean_ns, ...
                   cir.tau_rms_ns);

    xText = min(cir.tau_ns) + 0.05*(max(cir.tau_ns)-min(cir.tau_ns)+eps);
    yText = max(cir.P_path_dBm) - 3;

    text(xText, yText, txt, ...
         'BackgroundColor', 'w', ...
         'EdgeColor', 'k', ...
         'FontSize', 10);
end

function plotPowerDelayProfileLinear(cir)
    % Plot the power delay profile in linear scale.

    figure('Color','w');
    hold on; grid on;

    stem(cir.tau_ns, cir.P_path_W, 'filled', 'LineWidth', 1.5);

    xlabel('Delay \tau [ns]');
    ylabel('Path power [W]');
    title('Power delay profile in linear scale');

    txt = sprintf(['Total <P_{RX}> = %.3e W\n', ...
                   '\\tau_{mean} = %.2f ns\n', ...
                   '\\tau_{rms} = %.2f ns'], ...
                   cir.PRX_avg_W, ...
                   cir.tau_mean_ns, ...
                   cir.tau_rms_ns);

    xText = min(cir.tau_ns) + 0.05*(max(cir.tau_ns)-min(cir.tau_ns)+eps);
    yText = max(cir.P_path_W) * 0.85;

    text(xText, yText, txt, ...
         'BackgroundColor', 'w', ...
         'EdgeColor', 'k', ...
         'FontSize', 10);
end

function P_W = dBm2W(P_dBm)
    P_W = 1e-3 .* 10.^(P_dBm/10);
end

function P_dBm = W2dBm_local(P_W)
    P_dBm = -Inf(size(P_W));

    valid = P_W > 0 & isfinite(P_W);
    P_dBm(valid) = 10*log10(P_W(valid)/1e-3);
end