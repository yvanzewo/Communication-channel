clear; close all; clc;

%% ============================================================
%  RECEIVED POWER VALIDATION - FREE SPACE
%  Empty rectangular environment, no internal obstacle
%  Only LOS path is considered: maxReflectionsForMap = 0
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

% For exact Friis validation with the selected GRX:
% GRX = 120/RaRX  =>  RaRX = 120/GRX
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

%% Build free-space validation environment
env = buildFreeSpaceValidationEnv();

%% Scenario definition
scenario = buildFreeSpaceValidationScenario();

%% Map parameters
cellSizeMap = 1;                  % 1 m x 1 m local areas
maxReflectionsForMap = 0;         % free-space validation: LOS only

%% Compute power map with simulator
mapData = computeAveragePowerMap(env, scenario, params, cellSizeMap, maxReflectionsForMap);

%% Extract simulator value at selected UE position
[ixUE, iyUE] = findClosestMapCell(mapData, scenario.UE);

PRX_sim_map_W = mapData.PRX_avg_W(iyUE, ixUE);
PRX_sim_map_dBm = mapData.PRX_avg_dBm(iyUE, ixUE);

UE_cell_center = [mapData.xCenters(ixUE), mapData.yCenters(iyUE)];

%% Compute simulator value directly at exact UE position
pathsUE = enumeratePaths(env, scenario, maxReflectionsForMap);
pathsUE = sortPaths(pathsUE);

[~, PRX_sim_exact_W, PRX_sim_exact_dBm] = ...
    computeReceivedPowerFromPaths(pathsUE, env, scenario, params);

%% Compute theoretical Friis power
d_BS_UE = norm(scenario.UE - scenario.BS);

PRX_friis_W = friisFreeSpacePower(params.PTX_W, params.GTX, params.GRX, params.lambda, d_BS_UE);
PRX_friis_dBm = W2dBm(PRX_friis_W);

%% Print validation results
fprintf('============================================================\n');
fprintf('FREE-SPACE RECEIVED-POWER VALIDATION\n');
fprintf('============================================================\n');

fprintf('Frequency                         = %.2f GHz\n', f/1e9);
fprintf('Wavelength                        = %.5f m\n', lambda);
fprintf('PTX                               = %.2f dBm\n', PTX_dBm);
fprintf('GTX                               = %.4f linear = %.2f dB\n', GTX, 10*log10(GTX));
fprintf('GRX                               = %.4f linear = %.2f dB\n', GRX, 10*log10(GRX));
fprintf('RaRX used for Friis consistency   = %.3f ohm\n', RaRX);

fprintf('\nGeometry:\n');
fprintf('BS position                       = [%.3f, %.3f] m\n', scenario.BS(1), scenario.BS(2));
fprintf('UE selected position              = [%.3f, %.3f] m\n', scenario.UE(1), scenario.UE(2));
fprintf('Closest map cell center           = [%.3f, %.3f] m\n', UE_cell_center(1), UE_cell_center(2));
fprintf('Distance BS-UE                    = %.3f m\n', d_BS_UE);

fprintf('\nReceived power:\n');
fprintf('Simulator PRX at exact UE          = %.6e W = %.3f dBm\n', ...
    PRX_sim_exact_W, PRX_sim_exact_dBm);
fprintf('Simulator PRX from map cell        = %.6e W = %.3f dBm\n', ...
    PRX_sim_map_W, PRX_sim_map_dBm);
fprintf('Friis theoretical PRX              = %.6e W = %.3f dBm\n', ...
    PRX_friis_W, PRX_friis_dBm);

fprintf('\nErrors:\n');
fprintf('Exact simulator - Friis            = %.3e dB\n', ...
    PRX_sim_exact_dBm - PRX_friis_dBm);
fprintf('Map cell - Friis                   = %.3e dB\n', ...
    PRX_sim_map_dBm - PRX_friis_dBm);

fprintf('============================================================\n');

%% Plot validation power map
plotFreeSpaceValidationPowerMap(env, scenario, mapData, ...
    PRX_sim_map_dBm, PRX_sim_exact_dBm, PRX_friis_dBm, UE_cell_center);

%% ============================================================
%  LOCAL VALIDATION FUNCTIONS
%  ============================================================

function env = buildFreeSpaceValidationEnv()
    % Empty rectangular environment:
    % - only outer boundary walls
    % - no internal obstacles between BS and UE
    % - maxReflectionsForMap = 0, so no reflected path is used

    env.name = 'Free-space validation rectangle';
    env.size = [30, 20];     % [width, height] in meters
    env.walls = [];
    env.doors = [];

    % Outer walls only
    env.walls = addWall(env.walls, [0, 0],   [30, 0],  'Outer bottom', 0.20, 4);
    env.walls = addWall(env.walls, [30, 0],  [30, 20], 'Outer right',  0.20, 4);
    env.walls = addWall(env.walls, [30, 20], [0, 20],  'Outer top',    0.20, 4);
    env.walls = addWall(env.walls, [0, 20],  [0, 0],   'Outer left',   0.20, 4);
end

function scenario = buildFreeSpaceValidationScenario()
    % Positions chosen at map-cell centers for clean comparison with the map

    scenario.BS = [6.5, 10.5];
    scenario.UE = [22.5, 10.5];
end

function [ix, iy] = findClosestMapCell(mapData, UE)
    % Find closest power-map cell to the selected UE position

    [~, ix] = min(abs(mapData.xCenters - UE(1)));
    [~, iy] = min(abs(mapData.yCenters - UE(2)));
end

function PRX_W = friisFreeSpacePower(PTX_W, GTX, GRX, lambda, d)
    % Friis free-space received power

    PRX_W = PTX_W .* GTX .* GRX .* (lambda ./ (4*pi*d)).^2;
end

function plotFreeSpaceValidationPowerMap(env, scenario, mapData, ...
    PRX_sim_map_dBm, PRX_sim_exact_dBm, PRX_friis_dBm, UE_cell_center)

    figure('Color','w');
    hold on;

    imagesc(mapData.xCenters, mapData.yCenters, mapData.PRX_avg_dBm);
    set(gca, 'YDir', 'normal');
    axis equal tight;
    colorbar;

    xlabel('x [m]');
    ylabel('y [m]');
    title('Free-space validation: <P_{RX}> map with LOS only');

    % Draw outer boundary walls
    for w = 1:numel(env.walls)
        wall = env.walls(w);
        plot([wall.p1(1), wall.p2(1)], [wall.p1(2), wall.p2(2)], ...
            'k-', 'LineWidth', 2);
    end

    % Draw LOS between BS and selected UE
    h_los = plot([scenario.BS(1), scenario.UE(1)], ...
                 [scenario.BS(2), scenario.UE(2)], ...
                 'w--', 'LineWidth', 2);

    % Draw BS
    h_BS = plot(scenario.BS(1), scenario.BS(2), 'bp', ...
        'MarkerFaceColor', 'b', 'MarkerSize', 14);

    % Draw selected UE
    h_UE = plot(scenario.UE(1), scenario.UE(2), 'md', ...
        'MarkerFaceColor', 'm', 'MarkerSize', 10, 'LineWidth', 1.5);

    % Draw closest map cell center
    h_cell = plot(UE_cell_center(1), UE_cell_center(2), 'ko', ...
        'MarkerFaceColor', 'k', 'MarkerSize', 6);

    text(scenario.BS(1)+0.3, scenario.BS(2)+0.3, 'BS', ...
        'Color', 'b', 'FontWeight', 'bold');

    text(scenario.UE(1)+0.3, scenario.UE(2)+0.3, 'UE', ...
        'Color', 'm', 'FontWeight', 'bold');

    d = norm(scenario.UE - scenario.BS);

    txt = sprintf(['d = %.2f m\n', ...
                   'P_{RX,map} = %.2f dBm\n', ...
                   'P_{RX,sim} = %.2f dBm\n', ...
                   'P_{RX,Friis} = %.2f dBm'], ...
                   d, PRX_sim_map_dBm, PRX_sim_exact_dBm, PRX_friis_dBm);

    text(scenario.UE(1)+0.5, scenario.UE(2)-2.2, txt, ...
        'BackgroundColor', 'w', ...
        'EdgeColor', 'k', ...
        'FontSize', 10);

    h_wall = plot(nan, nan, 'k-', 'LineWidth', 2);

    legend([h_wall, h_los, h_BS, h_UE, h_cell], ...
        {'Outer boundary', 'LOS path', 'BS', 'Selected UE', 'Closest map cell'}, ...
        'Location', 'eastoutside');

    clim([-100 -30]);
end