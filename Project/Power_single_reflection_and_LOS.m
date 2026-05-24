clear; close all; clc;

%% ============================================================
%  RECEIVED POWER VALIDATION - SINGLE REFLECTION + LOS
%  Direct LOS path + one reflected path on one wall
%
%  Project averaged power:
%  <PRX> = P_LOS + P_reflected
%  ============================================================

%% RF parameters
c = 3e8;                  % speed of light [m/s]
f = 26e9;                 % carrier frequency [Hz]
lambda = c/f;             % wavelength [m]
beta = 2*pi/lambda;       % phase constant [rad/m]

PTX_dBm = 20;             % transmit power [dBm]
PTX_W = dBm2W(PTX_dBm);   % transmit power [W]

% Vertical lossless half-wave dipoles in horizontal propagation plane
GTX = 16/(3*pi);          % linear gain
GRX = 16/(3*pi);          % linear gain

EIRP_W = PTX_W * GTX;     % equivalent isotropically radiated power [W]
E0_abs = sqrt(60*EIRP_W); % |E0| = sqrt(60*EIRP)

% RX effective height
heRX = lambda/pi;

% Validation convention:
% This makes the effective-height expression exactly consistent with Friis.
% If you want to use the project value, replace this by RaRX = 73.
RaRX = 73;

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

%% Build validation environment
env = buildSingleReflectionPowerValidationEnv();

%% Scenario definition
scenario = buildSingleReflectionPowerValidationScenario();

%% Map parameters
cellSizeMap = 1;                  % 1 m x 1 m local areas
maxReflectionsForMap = 1;         % LOS + one reflected path

%% Compute power map with simulator
mapData = computeAveragePowerMap(env, scenario, params, cellSizeMap, maxReflectionsForMap);

%% Compute simulator value directly at exact UE position
pathsUE = enumeratePaths(env, scenario, maxReflectionsForMap);
pathsUE = sortPaths(pathsUE);

[pathFields, PRX_sim_exact_W, PRX_sim_exact_dBm] = ...
    computeReceivedPowerFromPaths(pathsUE, env, scenario, params);

%% Extract simulator value at selected UE map cell
[ixUE, iyUE] = findClosestMapCell(mapData, scenario.UE);

PRX_sim_map_W = mapData.PRX_avg_W(iyUE, ixUE);
PRX_sim_map_dBm = mapData.PRX_avg_dBm(iyUE, ixUE);

UE_cell_center = [mapData.xCenters(ixUE), mapData.yCenters(iyUE)];

%% Identify LOS and reflected paths
idxLOS = find([pathsUE.nReflections] == 0, 1);
idxREF = find([pathsUE.nReflections] == 1, 1);

if isempty(idxLOS) || isempty(idxREF)
    error('LOS or single-reflection path was not found.');
end

pathLOS = pathsUE(idxLOS);
pathREF = pathsUE(idxREF);

fieldLOS = pathFields(idxLOS);
fieldREF = pathFields(idxREF);

%% Geometry of the reflected path
R = pathREF.reflections(1).point;
wallId = pathREF.reflections(1).wallId;
wall = env.walls(wallId);

theta_i = pathREF.reflections(1).theta_i;

d_LOS = pathLOS.totalLength;
d_REF = pathREF.totalLength;

%% Reflection coefficient
[Gamma_m, ~, Gamma_perp, q] = slabReflectionTransmission(theta_i, wall, params);

%% Theoretical hand calculation

% Friis LOS contribution
PRX_LOS_expected_W = friisFreeSpacePower(params.PTX_W, params.GTX, params.GRX, params.lambda, d_LOS);
PRX_LOS_expected_dBm = W2dBm(PRX_LOS_expected_W);

% Reflected contribution:
% P_R = |Gamma_m|^2 * Friis(d_REF)
PRX_friis_ref_distance_W = friisFreeSpacePower(params.PTX_W, params.GTX, params.GRX, params.lambda, d_REF);
PRX_REF_expected_W = abs(Gamma_m)^2 * PRX_friis_ref_distance_W;
PRX_REF_expected_dBm = W2dBm(PRX_REF_expected_W);

% Expected project averaged power
PRX_expected_avg_W = PRX_LOS_expected_W + PRX_REF_expected_W;
PRX_expected_avg_dBm = W2dBm(PRX_expected_avg_W);

%% Optional coherent instantaneous power
% This is not the project averaged power, but it is useful to show the
% difference between coherent and averaged combination.
E_LOS = params.E0_abs * exp(-1j*params.beta*d_LOS) / d_LOS;
E_REF = Gamma_m * params.E0_abs * exp(-1j*params.beta*d_REF) / d_REF;

PRX_coherent_W = abs(params.heRX * (E_LOS + E_REF))^2 / (8*params.RaRX);
PRX_coherent_dBm = W2dBm(PRX_coherent_W);

%% Errors
error_exact_dB = PRX_sim_exact_dBm - PRX_expected_avg_dBm;
error_map_dB = PRX_sim_map_dBm - PRX_expected_avg_dBm;

relative_error_exact = 100 * (PRX_sim_exact_W - PRX_expected_avg_W) / PRX_expected_avg_W;

%% Print validation results
fprintf('============================================================\n');
fprintf('SINGLE-REFLECTION RECEIVED-POWER VALIDATION INCLUDING LOS\n');
fprintf('============================================================\n');

fprintf('Frequency                         = %.2f GHz\n', f/1e9);
fprintf('Wavelength                        = %.5f m\n', lambda);
fprintf('PTX                               = %.2f dBm\n', PTX_dBm);
fprintf('GTX                               = %.4f linear = %.2f dB\n', GTX, 10*log10(GTX));
fprintf('GRX                               = %.4f linear = %.2f dB\n', GRX, 10*log10(GRX));
fprintf('RaRX used for validation          = %.3f ohm\n', RaRX);

fprintf('\nGeometry:\n');
fprintf('BS position                       = [%.3f, %.3f] m\n', scenario.BS(1), scenario.BS(2));
fprintf('UE selected position              = [%.3f, %.3f] m\n', scenario.UE(1), scenario.UE(2));
fprintf('Closest map cell center           = [%.3f, %.3f] m\n', UE_cell_center(1), UE_cell_center(2));
fprintf('Reflection point R                = [%.3f, %.3f] m\n', R(1), R(2));
fprintf('d_LOS                             = %.3f m\n', d_LOS);
fprintf('d_REF                             = %.3f m\n', d_REF);

fprintf('\nAngles and coefficients:\n');
fprintf('theta_i                           = %.3f deg\n', rad2deg(theta_i));
fprintf('Gamma_perp                        = %.6f\n', Gamma_perp);
fprintf('q                                 = %.6f rad\n', q);
fprintf('|Gamma_m|                         = %.6f\n', abs(Gamma_m));
fprintf('angle(Gamma_m)                    = %.3f deg\n', rad2deg(angle(Gamma_m)));
fprintf('20log10(|Gamma_m|)                = %.3f dB\n', 20*log10(abs(Gamma_m)));

fprintf('\nExpected received powers:\n');
fprintf('LOS contribution expected          = %.6e W = %.3f dBm\n', ...
    PRX_LOS_expected_W, PRX_LOS_expected_dBm);
fprintf('Reflected contribution expected    = %.6e W = %.3f dBm\n', ...
    PRX_REF_expected_W, PRX_REF_expected_dBm);
fprintf('Expected averaged power            = %.6e W = %.3f dBm\n', ...
    PRX_expected_avg_W, PRX_expected_avg_dBm);

fprintf('\nSimulator received powers:\n');
fprintf('Simulator PRX at exact UE          = %.6e W = %.3f dBm\n', ...
    PRX_sim_exact_W, PRX_sim_exact_dBm);
fprintf('Simulator PRX from map cell        = %.6e W = %.3f dBm\n', ...
    PRX_sim_map_W, PRX_sim_map_dBm);

fprintf('\nOptional coherent instantaneous power:\n');
fprintf('Coherent LOS + reflected PRX        = %.6e W = %.3f dBm\n', ...
    PRX_coherent_W, PRX_coherent_dBm);

fprintf('\nValidation checks:\n');
fprintf('Exact simulator - expected average  = %.3e dB\n', error_exact_dB);
fprintf('Map cell - expected average         = %.3e dB\n', error_map_dB);
fprintf('Relative error vs expected          = %.3e %%\n', relative_error_exact);

fprintf('============================================================\n');

%% Plot validation power map
plotSingleReflectionPowerValidationMap(env, scenario, mapData, ...
    R, PRX_sim_exact_dBm, ...
    PRX_LOS_expected_dBm, PRX_REF_expected_dBm, ...
    PRX_expected_avg_dBm);
%% ============================================================
%  LOCAL VALIDATION FUNCTIONS
%  ============================================================

function env = buildSingleReflectionPowerValidationEnv()
    % Single horizontal reflecting wall.
    % BS and UE are above the wall, so LOS exists and one reflected path exists.

    env.name = 'Single-reflection power validation';
    env.size = [20, 10];     % [width, height] in meters
    env.walls = [];
    env.doors = [];

    wallThickness = 0.15;    % [m]
    er = 4;

    % Horizontal wall y = 0
    env.walls = addWall(env.walls, [0, 0], [20, 0], ...
        'Validation reflecting wall', wallThickness, er);
end

function scenario = buildSingleReflectionPowerValidationScenario()
    % Same geometry as the single-reflection geometry validation.
    % UE is placed at a cell center for direct comparison with the map.

    scenario.BS = [4, 6];
    scenario.UE = [16, 3];
end

function [ix, iy] = findClosestMapCell(mapData, UE)
    % Find closest power-map cell to the selected UE position.

    [~, ix] = min(abs(mapData.xCenters - UE(1)));
    [~, iy] = min(abs(mapData.yCenters - UE(2)));
end

function PRX_W = friisFreeSpacePower(PTX_W, GTX, GRX, lambda, d)
    % Friis free-space received power.

    PRX_W = PTX_W .* GTX .* GRX .* (lambda ./ (4*pi*d)).^2;
end

function plotSingleReflectionPowerValidationMap(env, scenario, mapData, ...
    R, PRX_sim_exact_dBm, ...
    PRX_LOS_expected_dBm, PRX_REF_expected_dBm, ...
    PRX_expected_avg_dBm)

    figure('Color','w');
    hold on;

    imagesc(mapData.xCenters, mapData.yCenters, mapData.PRX_avg_dBm);
    set(gca, 'YDir', 'normal');
    axis equal tight;
    colorbar;

    xlabel('x [m]');
    ylabel('y [m]');
    title('Single-reflection validation: <P_{RX}> map with LOS + reflected path');

    % Draw wall
    wall = env.walls(1);
    h_wall = plot([wall.p1(1), wall.p2(1)], ...
                  [wall.p1(2), wall.p2(2)], ...
                  'k-', 'LineWidth', 3);

    % Draw LOS ray
    h_los = plot([scenario.BS(1), scenario.UE(1)], ...
                 [scenario.BS(2), scenario.UE(2)], ...
                 'w--', 'LineWidth', 2);

    % Draw reflected ray
    h_ref1 = plot([scenario.BS(1), R(1)], ...
                  [scenario.BS(2), R(2)], ...
                  'r-', 'LineWidth', 2);

    plot([R(1), scenario.UE(1)], ...
         [R(2), scenario.UE(2)], ...
         'r-', 'LineWidth', 2);

    % Draw BS and UE
    h_BS = plot(scenario.BS(1), scenario.BS(2), 'bp', ...
        'MarkerFaceColor', 'b', 'MarkerSize', 14);

    h_UE = plot(scenario.UE(1), scenario.UE(2), 'md', ...
        'MarkerFaceColor', 'm', 'MarkerSize', 10, 'LineWidth', 1.5);

    % Draw reflection point
    h_R = plot(R(1), R(2), 'ko', ...
        'MarkerFaceColor', 'k', 'MarkerSize', 8);

    text(scenario.BS(1)+0.2, scenario.BS(2)+0.2, 'BS', ...
        'Color', 'b', 'FontWeight', 'bold');

    text(scenario.UE(1)+0.2, scenario.UE(2)+0.2, 'UE', ...
        'Color', 'm', 'FontWeight', 'bold');

    text(R(1)+0.2, R(2)+0.2, 'R', ...
        'Color', 'k', 'FontWeight', 'bold');

    dLOS = norm(scenario.UE - scenario.BS);

    txt = sprintf(['d_{LOS} = %.2f m\n', ...
                   'P_{LOS} = %.2f dBm\n', ...
                   'P_R = %.2f dBm\n', ...
                   '<P_{RX}>_{expected} = %.2f dBm\n', ...
                   '<P_{RX}>_{sim} = %.2f dBm'], ...
                   dLOS, ...
                   PRX_LOS_expected_dBm, ...
                   PRX_REF_expected_dBm, ...
                   PRX_expected_avg_dBm, ...
                   PRX_sim_exact_dBm);

    text(scenario.UE(1)+0.3, scenario.UE(2)-2.0, txt, ...
        'BackgroundColor', 'w', ...
        'EdgeColor', 'k', ...
        'FontSize', 10);

    legend([h_wall, h_los, h_ref1, h_BS, h_UE, h_R], ...
        {'Reflecting wall', 'LOS path', 'Reflected path', ...
         'BS', 'Selected UE', 'Reflection point'}, ...
        'Location', 'eastoutside');

    clim([-90 -40]);
end