clear; close all; clc;

%% ============================================================
%  STEP 1 - APARTMENT RAY ENGINE
%  Draw valid ray paths between BS and UE
%  ============================================================

%% User parameters
maxReflectionsGenerated = 1;    % generate all paths up to this number of reflections
maxReflectionsToPlot    = 1;    % plot only paths with number of reflections <= this value

%plotMode = 'selected';  
plotMode = 'all';             % 'all' or 'selected'
selectedPathId = NaN;             % used only if plotMode = 'selected'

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
%  LOCAL FUNCTIONS
%  ============================================================

function scenario = buildScenario()
    % BS at the center of the indoor environment
    % UE in another room

    scenario.BS = [10.0, 12.5];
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
