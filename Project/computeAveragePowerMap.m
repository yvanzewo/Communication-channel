function mapData = computeAveragePowerMap(env, scenario, params, cellSizeMap, maxReflectionsForMap)
    % Compute <PRX> in the whole environment.
    %
    % The environment is split into local areas of about 1 m^2.
    % The UE is placed at the center of each local area.
    %
    % For each UE position:
    % 1) enumerate all valid paths from BS to UE
    % 2) compute En for every path
    % 3) compute <PRX>

    xCenters = cellSizeMap/2 : cellSizeMap : env.size(1) - cellSizeMap/2;
    yCenters = cellSizeMap/2 : cellSizeMap : env.size(2) - cellSizeMap/2;

    PRX_avg_W = zeros(numel(yCenters), numel(xCenters));
    PRX_avg_dBm = -Inf(numel(yCenters), numel(xCenters));
    nPathsMap = zeros(numel(yCenters), numel(xCenters));

    fprintf('\n============================================================\n');
    fprintf('STEP 3 - COMPUTING <PRX> MAP\n');
    fprintf('============================================================\n');
    fprintf('Map resolution              : %.2f m x %.2f m\n', cellSizeMap, cellSizeMap);
    fprintf('Number of x cells           : %d\n', numel(xCenters));
    fprintf('Number of y cells           : %d\n', numel(yCenters));
    fprintf('Maximum reflections in map  : %d\n', maxReflectionsForMap);
    fprintf('Total UE positions          : %d\n', numel(xCenters)*numel(yCenters));
    fprintf('============================================================\n\n');

    for iy = 1:numel(yCenters)
        fprintf('Computing row %d/%d...\n', iy, numel(yCenters));

        for ix = 1:numel(xCenters)

            UE_map = [xCenters(ix), yCenters(iy)];

            % Avoid evaluating exactly at the BS position
            if norm(UE_map - scenario.BS) < 0.5*cellSizeMap
                PRX_avg_W(iy, ix) = NaN;
                PRX_avg_dBm(iy, ix) = NaN;
                nPathsMap(iy, ix) = 0;
                continue;
            end

            scenarioLocal = scenario;
            scenarioLocal.UE = UE_map;

            % Enumerate paths for this UE position
            pathsLocal = enumeratePaths(env, scenarioLocal, maxReflectionsForMap);
            pathsLocal = sortPaths(pathsLocal);

            % Compute <PRX> at this UE position
            [~, PRX_W_here, PRX_dBm_here] = computeReceivedPowerFromPaths(pathsLocal, env, scenarioLocal, params);

            PRX_avg_W(iy, ix) = PRX_W_here;
            PRX_avg_dBm(iy, ix) = PRX_dBm_here;
            nPathsMap(iy, ix) = numel(pathsLocal);
        end
    end

    mapData.xCenters = xCenters;
    mapData.yCenters = yCenters;
    mapData.PRX_avg_W = PRX_avg_W;
    mapData.PRX_avg_dBm = PRX_avg_dBm;
    mapData.nPathsMap = nPathsMap;
    mapData.cellSizeMap = cellSizeMap;
    mapData.maxReflectionsForMap = maxReflectionsForMap;
end