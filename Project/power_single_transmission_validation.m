clear; close all; clc;

%% ============================================================
%  RECEIVED POWER VALIDATION - SINGLE TRANSMISSION
%  Direct LOS ray crossing one wall
%  Validation: PRX_transmitted = |T_m|^2 * PRX_Friis(d_eff)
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

% For this validation, use the resistance that makes the effective-height
% formulation exactly consistent with Friis.
% This isolates the attenuation due to T_m only.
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

%% Build single-transmission validation environment
env = buildSingleTransmissionPowerValidationEnv();

%% Scenario definition
scenario = buildSingleTransmissionPowerValidationScenario();

%% Map parameters
cellSizeMap = 1;                  % 1 m x 1 m local areas
maxReflectionsForMap = 0;         % direct path only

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

%% Transmission information from the path structure
pathLOS = pathsUE(1);

if isempty(pathLOS.transmissions)
    error('No transmission was detected. Check the geometry.');
end

Tpoint = pathLOS.transmissions(1).point;
theta_i = pathLOS.transmissions(1).theta_i;
theta_t = pathLOS.transmissions(1).theta_t;

wall = env.walls(pathLOS.transmissions(1).wallId);

%% Slab transmission coefficient
[Gamma_m, T_m, Gamma_perp, q] = slabReflectionTransmission(theta_i, wall, params);

%% Theoretical hand calculation
d_air = norm(scenario.UE - scenario.BS);
d_inside_wall = wall.thickness / cos(theta_t);
d_eff = d_air + d_inside_wall;

PRX_friis_eff_W = friisFreeSpacePower(params.PTX_W, params.GTX, params.GRX, params.lambda, d_eff);
PRX_friis_eff_dBm = W2dBm(PRX_friis_eff_W);

PRX_expected_W = abs(T_m)^2 * PRX_friis_eff_W;
PRX_expected_dBm = W2dBm(PRX_expected_W);

attenuation_Tm_dB = 20*log10(abs(T_m));
attenuation_sim_dB = PRX_sim_exact_dBm - PRX_friis_eff_dBm;

relative_error_expected = 100 * (PRX_sim_exact_W - PRX_expected_W) / PRX_expected_W;

%% Print validation results
fprintf('============================================================\n');
fprintf('SINGLE-TRANSMISSION RECEIVED-POWER VALIDATION\n');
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
fprintf('Transmission point T              = [%.3f, %.3f] m\n', Tpoint(1), Tpoint(2));
fprintf('Wall thickness                    = %.3f m\n', wall.thickness);
fprintf('d_air                             = %.3f m\n', d_air);
fprintf('d_inside_wall                     = %.3f m\n', d_inside_wall);
fprintf('d_eff                             = %.3f m\n', d_eff);

fprintf('\nAngles and coefficients:\n');
fprintf('theta_i                           = %.3f deg\n', rad2deg(theta_i));
fprintf('theta_t                           = %.3f deg\n', rad2deg(theta_t));
fprintf('Gamma_perp                        = %.6f\n', Gamma_perp);
fprintf('q                                 = %.6f rad\n', q);
fprintf('|Gamma_m|                         = %.6f\n', abs(Gamma_m));
fprintf('|T_m|                             = %.6f\n', abs(T_m));
fprintf('20log10(|T_m|)                    = %.3f dB\n', attenuation_Tm_dB);

fprintf('\nReceived power:\n');
fprintf('Friis reference at d_eff           = %.6e W = %.3f dBm\n', ...
    PRX_friis_eff_W, PRX_friis_eff_dBm);
fprintf('Expected |T_m|^2 * Friis           = %.6e W = %.3f dBm\n', ...
    PRX_expected_W, PRX_expected_dBm);
fprintf('Simulator PRX at exact UE          = %.6e W = %.3f dBm\n', ...
    PRX_sim_exact_W, PRX_sim_exact_dBm);
fprintf('Simulator PRX from map cell        = %.6e W = %.3f dBm\n', ...
    PRX_sim_map_W, PRX_sim_map_dBm);

fprintf('\nValidation checks:\n');
fprintf('Simulator - expected               = %.3e dB\n', ...
    PRX_sim_exact_dBm - PRX_expected_dBm);
fprintf('Map cell - expected                = %.3e dB\n', ...
    PRX_sim_map_dBm - PRX_expected_dBm);
fprintf('Simulator attenuation vs Friis     = %.3f dB\n', attenuation_sim_dB);
fprintf('Transmission coefficient attenuation= %.3f dB\n', attenuation_Tm_dB);
fprintf('Relative error vs expected         = %.3e %%\n', relative_error_expected);

fprintf('============================================================\n');

%% Plot validation power map
plotSingleTransmissionPowerValidationMap(env, scenario, mapData, ...
    Tpoint, PRX_sim_map_dBm, PRX_sim_exact_dBm, PRX_friis_eff_dBm, ...
    PRX_expected_dBm, attenuation_Tm_dB);

%% ============================================================
%  LOCAL VALIDATION FUNCTIONS
%  ============================================================

function env = buildSingleTransmissionPowerValidationEnv()
    % Single finite wall between BS and UE.
    % The wall thickness is chosen here to make the transmission effect visible.

    env.name = 'Single-transmission power validation';
    env.size = [12, 9];     % [width, height] in meters
    env.walls = [];
    env.doors = [];

    wallThickness = 0.05;   % [m]
    er = 4;

    % Vertical wall x = 5.5
    env.walls = addWall(env.walls, [5.5, 0], [5.5, 9], ...
        'Validation transmission wall', wallThickness, er);
end

function scenario = buildSingleTransmissionPowerValidationScenario()
    % Positions are chosen at cell centers.
    % The direct BS-UE segment crosses the wall once.

    scenario.BS = [2.5, 2.5];
    scenario.UE = [8.5, 6.5];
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

function plotSingleTransmissionPowerValidationMap(env, scenario, mapData, ...
    Tpoint, PRX_sim_map_dBm, PRX_sim_exact_dBm, PRX_friis_eff_dBm, ...
    PRX_expected_dBm, attenuation_Tm_dB)

    figure('Color','w');
    hold on;

    imagesc(mapData.xCenters, mapData.yCenters, mapData.PRX_avg_dBm);
    set(gca, 'YDir', 'normal');
    axis equal tight;
    colorbar;

    xlabel('x [m]');
    ylabel('y [m]');
    title('Single-transmission validation: <P_{RX}> map');

    % Draw wall
    wall = env.walls(1);
    h_wall = plot([wall.p1(1), wall.p2(1)], ...
                  [wall.p1(2), wall.p2(2)], ...
                  'k-', 'LineWidth', 3);

    % Draw LOS ray
    h_los = plot([scenario.BS(1), scenario.UE(1)], ...
                 [scenario.BS(2), scenario.UE(2)], ...
                 'w--', 'LineWidth', 2);

    % Draw BS and UE
    h_BS = plot(scenario.BS(1), scenario.BS(2), 'bp', ...
        'MarkerFaceColor', 'b', 'MarkerSize', 14);

    h_UE = plot(scenario.UE(1), scenario.UE(2), 'md', ...
        'MarkerFaceColor', 'm', 'MarkerSize', 10, 'LineWidth', 1.5);

    % Draw transmission point
    h_T = plot(Tpoint(1), Tpoint(2), 'kx', ...
        'LineWidth', 2, 'MarkerSize', 10);

    text(scenario.BS(1)+0.2, scenario.BS(2)+0.2, 'BS', ...
        'Color', 'b', 'FontWeight', 'bold');

    text(scenario.UE(1)+0.2, scenario.UE(2)+0.2, 'UE', ...
        'Color', 'm', 'FontWeight', 'bold');

    text(Tpoint(1)+0.2, Tpoint(2)+0.2, 'T', ...
        'Color', 'k', 'FontWeight', 'bold');

    d = norm(scenario.UE - scenario.BS);

    txt = sprintf(['d_{air} = %.2f m\n', ...
                   'P_{RX,Friis} = %.2f dBm\n', ...
                   '|T_m| attenuation = %.2f dB\n', ...
                   'P_{RX,expected} = %.2f dBm\n', ...
                   'P_{RX,sim} = %.2f dBm\n', ...
                   'P_{RX,map} = %.2f dBm'], ...
                   d, PRX_friis_eff_dBm, attenuation_Tm_dB, ...
                   PRX_expected_dBm, PRX_sim_exact_dBm, PRX_sim_map_dBm);

    text(scenario.UE(1)+0.3, scenario.UE(2)-2.3, txt, ...
        'BackgroundColor', 'w', ...
        'EdgeColor', 'k', ...
        'FontSize', 10);

    legend([h_wall, h_los, h_BS, h_UE, h_T], ...
        {'Wall', 'LOS path crossing wall', 'BS', 'Selected UE', 'Transmission point'}, ...
        'Location', 'eastoutside');

    clim([-90 -40]);
end