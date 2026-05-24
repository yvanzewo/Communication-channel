clear; close all; clc;

%% ============================================================
%  STEP 1 - APARTMENT RAY ENGINE
%  Draw valid ray paths between BS and UE
%  ============================================================

%% User parameters
maxReflectionsGenerated = 3;    % generate all paths up to this number of reflections
maxReflectionsToPlot    = 3;    % plot only paths with number of reflections <= this value

%plotMode = 'selected';  
plotMode = 'all';             % 'all' or 'selected'
selectedPathId = 14;           % used only if plotMode = 'selected'


%% RF parameters for electric-field and received-power computation
c = 3e8;                  % speed of light [m/s]
f = 26e9;                 % carrier frequency [Hz]
lambda = c/f;             % wavelength [m]
beta = 2*pi/lambda;       % phase constant in air [rad/m]

PTX_dBm = 20;             % transmit power [dBm]
PTX_W = dBm2W(PTX_dBm);   % transmit power [W]

% Vertical lossless half-wave dipoles in horizontal propagation plane
GTX = 16/(3*pi);          % linear gain
GRX = 16/(3*pi);          % linear gain

EIRP_W = PTX_W * GTX;     % equivalent isotropically radiated power [W]

% |E0| = sqrt(60*EIRP)
E0_abs = sqrt(60*EIRP_W);

% Transversal effective height of the RX half-wave dipole in horizontal
% plane
% h_e = lambda/pi * 1_z
heRX = lambda/pi;

% RX antenna  resistance.

RaRX = 73; %120/GRX;

% Parameters stored in one structure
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

%% Build simplified apartment model
env = buildApartmentModel();

%% Scenario definition
scenario = buildScenario();

%% Enumerate valid paths
paths = enumeratePaths(env, scenario, maxReflectionsGenerated);

%% Sort paths for cleaner display
paths = sortPaths(paths);

%% Print summary
fprintf('============================================================\n');
fprintf('STEP 1 - VALID RAY PATHS IN THE APARTMENT\n');
fprintf('============================================================\n');
fprintf('Number of walls                : %d\n', numel(env.walls));
fprintf('Maximum generated reflections  : %d\n', maxReflectionsGenerated);
fprintf('Number of valid paths found    : %d\n', numel(paths));
fprintf('BS position                    : [%.2f, %.2f] m\n', scenario.BS(1), scenario.BS(2));
fprintf('UE position                    : [%.2f, %.2f] m\n', scenario.UE(1), scenario.UE(2));
fprintf('============================================================\n\n');

printPathSummary(paths, env);

%% Draw apartment and paths
drawApartmentAndPaths(env, scenario, paths, maxReflectionsToPlot, plotMode, selectedPathId);

%% ============================================================
%  STEP 2 - ELECTRIC FIELD OF ALL VALID PATHS FOR ONE UE
%  Compute En for the current UE position
%  ============================================================

[pathFields, PRX_avg_W, PRX_avg_dBm] = computeReceivedPowerFromPaths(paths, env, scenario, params);

fprintf('\n============================================================\n');
fprintf('STEP 2 - ELECTRIC FIELD AND <PRX> FOR CURRENT UE\n');
fprintf('============================================================\n');
fprintf('Number of valid paths used = %d\n', numel(pathFields));
fprintf('<PRX> = %.4e W\n', PRX_avg_W);
fprintf('<PRX> = %.2f dBm\n', PRX_avg_dBm);
fprintf('============================================================\n\n');

printFieldSummary(pathFields);

%% ============================================================
%  STEP 3 - <PRX> MAP IN THE WHOLE ENVIRONMENT
%  UE is placed at the center of each 1 m^2 local area
%  ============================================================

cellSizeMap = 1;                          % 1 m x 1 m local areas
maxReflectionsForMap = maxReflectionsGenerated;

mapData = computeAveragePowerMap(env, scenario, params, cellSizeMap, maxReflectionsForMap);

%% ============================================================
%  STEP 4 - DATA RATE MAP AND COVERAGE AREA
%  Data rate is deduced from <PRX>
%  Coverage is defined by <PRX> >= -80 dBm
%  ============================================================

sensitivity_dBm = -80;      % minimum received power for coverage
mapData = addDataRateAndCoverage(mapData, sensitivity_dBm);

fprintf('\n============================================================\n');
fprintf('STEP 4 - DATA RATE MAP AND COVERAGE AREA\n');
fprintf('============================================================\n');
fprintf('Sensitivity threshold = %.1f dBm\n', sensitivity_dBm);
fprintf('Coverage area = %.2f m^2\n', mapData.coverageArea_m2);
fprintf('Total environment area = %.2f m^2\n', mapData.totalArea_m2);
fprintf('Coverage percentage = %.2f %%\n', mapData.coveragePercentage);
fprintf('============================================================\n\n');

plotAveragePowerMap(env, scenario, mapData);
plotDataRateMap(env, scenario, mapData);
plotCoverageMap(env, scenario, mapData);


%% ============================================================
%  STEP 5 - PATH LOSS MODEL EXTRACTION
%  Use <PRX>[dBm] map data versus log10(d/d0)
%  d0 = 1 m
%  ============================================================

d0 = 1;     % reference distance [m]

pathLossModel = extractPathLossModelFromMap(mapData, scenario, params, d0);

fprintf('\n============================================================\n');
fprintf('STEP 5 - PATH LOSS MODEL EXTRACTION\n');
fprintf('============================================================\n');
fprintf('Reference distance d0 = %.2f m\n', d0);
fprintf('Number of valid map points used = %d\n', pathLossModel.nPoints);

fprintf('\nLinear regression of <PRX>[dBm] versus log10(d/d0):\n');
fprintf('<<PRX>>(d) [dBm] = %.2f - 10*(%.2f)*log10(d/%.1f)\n', ...
    pathLossModel.PRX_d0_fit_dBm, pathLossModel.n_estimated, d0);

fprintf('\nEquivalent path loss model:\n');
fprintf('L(d) [dB] = %.2f + 10*(%.2f)*log10(d/%.1f)\n', ...
    pathLossModel.L_d0_fit_dB, pathLossModel.n_estimated, d0);

fprintf('\nStandard deviation around the regression:\n');
fprintf('sigma_PRX = %.2f dB\n', pathLossModel.sigma_PRX_dB);
fprintf('sigma_L   = %.2f dB\n', pathLossModel.sigma_L_dB);
fprintf('============================================================\n\n');

plotPRXRegression(pathLossModel, d0);
plotRawLinkLossRegression(pathLossModel, d0);
%00plotPathLossModel(pathLossModel, d0);

% Fading 
fprintf('\n============================================================\n');
fprintf('STEP 6 - FADING VARIABILITY AROUND PATH LOSS\n');
fprintf('============================================================\n');
fprintf('Mean residual mu = %.3f dB\n', pathLossModel.mu_fading_dB);
fprintf('Standard deviation sigma = %.3f dB\n', pathLossModel.sigma_fading_dB);
fprintf('============================================================\n\n');

plotFadingResidualVsDistance(pathLossModel, d0);
plotFadingResidualHistogram(pathLossModel);
%plotFadingQQPlot(pathLossModel);

%% ============================================================
%  LOCAL FUNCTIONS
%  ============================================================

function scenario = buildScenario()
    % BS at the center of the indoor environment
    % UE in another room

    %scenario.BS = [10.0, 12.5];
    scenario.BS = [2, 1.5];
    scenario.UE = [17.8, 22.5];
end


function printPathSummary(paths, env)
    if isempty(paths)
        fprintf('No valid path found.\n');
        return;
    end

    fprintf('List of valid paths:\n');
    fprintf('------------------------------------------------------------\n');

    for k = 1:numel(paths)
        fprintf('Path %3d | #Reflections = %d | #Transmissions = %d | Length = %.3f m\n', ...
            paths(k).id, paths(k).nReflections, paths(k).nTransmissions, paths(k).totalLength);
        fprintf('         %s\n', paths(k).label);

        % Reflection detail
        for r = 1:numel(paths(k).reflections)
            wallId = paths(k).reflections(r).wallId;
            Rp = paths(k).reflections(r).point;
            fprintf('         R%d on W%d (%s) at [%.3f, %.3f], theta_i = %.2f deg\n', ...
                r, wallId, env.walls(wallId).name, Rp(1), Rp(2), ...
                rad2deg(paths(k).reflections(r).theta_i));
        end

        % Transmission detail
        for t = 1:numel(paths(k).transmissions)
            wallId = paths(k).transmissions(t).wallId;
            Tp = paths(k).transmissions(t).point;
            fprintf('         T%d through W%d (%s) at [%.3f, %.3f], theta_i = %.2f deg, theta_t = %.2f deg\n', ...
                t, wallId, env.walls(wallId).name, Tp(1), Tp(2), ...
                rad2deg(paths(k).transmissions(t).theta_i), ...
                rad2deg(paths(k).transmissions(t).theta_t));
        end

        fprintf('------------------------------------------------------------\n');
    end
end
