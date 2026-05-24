function mapData = addDataRateAndCoverage(mapData, sensitivity_dBm)
    % Deduce the data rate map and the coverage area from <PRX>.
    % Coverage condition:
    % <PRX> >= sensitivity_dBm
    % Data rate rule:
    % - below -80 dBm: 0 Mb/s
    % - at -80 dBm: 100 Mb/s
    % - at -60 dBm: 1000 Mb/s
    % - above -60 dBm: capped at 1000 Mb/s

    %% Data rate map
    mapData.bitRate_Mbps = powerToBitRate(mapData.PRX_avg_dBm);

    %% Coverage map
    mapData.sensitivity_dBm = sensitivity_dBm;
    mapData.coverageMap = mapData.PRX_avg_dBm >= sensitivity_dBm;

    % Remove NaN points if any
    mapData.coverageMap(isnan(mapData.PRX_avg_dBm)) = false;

    %% Coverage area
    % Each pixel represents cellSizeMap^2 m^2
    mapData.coverageArea_m2 = sum(mapData.coverageMap(:)) * mapData.cellSizeMap^2;

    %% Total simulated area
    validCells = ~isnan(mapData.PRX_avg_dBm);
    mapData.totalArea_m2 = sum(validCells(:)) * mapData.cellSizeMap^2;

    %% Coverage percentage
    mapData.coveragePercentage = 100 * mapData.coverageArea_m2 / mapData.totalArea_m2;
end