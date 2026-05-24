function plotDataRateMap(env, scenario, mapData)
    % Plot data rate map in Mb/s.

    figure('Color', 'w');
    hold on;

    imagesc(mapData.xCenters, mapData.yCenters, mapData.bitRate_Mbps);
    set(gca, 'YDir', 'normal');
    axis equal tight;
    colorbar;

    xlabel('x [m]');
    ylabel('y [m]');
    title(sprintf('Data rate map with maximum %d reflections', mapData.maxReflectionsForMap));

    % Draw walls on top of data rate map
    for w = 1:numel(env.walls)
        wall = env.walls(w);
        plot([wall.p1(1), wall.p2(1)], [wall.p1(2), wall.p2(2)], ...
             'k-', 'LineWidth', 2);
    end

    % Draw BS
    plot(scenario.BS(1), scenario.BS(2), 'bp', ...
         'MarkerFaceColor', 'b', 'MarkerSize', 14);

    text(scenario.BS(1)+0.15, scenario.BS(2)+0.15, 'BS', ...
         'Color', 'b', 'FontWeight', 'bold');

    % Coverage contour at -80 dBm
    contour(mapData.xCenters, mapData.yCenters, mapData.PRX_avg_dBm, ...
            [mapData.sensitivity_dBm mapData.sensitivity_dBm], ...
            'w', 'LineWidth', 2);

    clim([0 1000]);

    h1 = plot(nan, nan, 'k-', 'LineWidth', 2);
    h2 = plot(nan, nan, 'bp', 'MarkerFaceColor', 'b', 'MarkerSize', 12);
    h3 = plot(nan, nan, 'w-', 'LineWidth', 2);

    legend([h1 h2 h3], ...
        {'Solid wall centerline', 'BS', 'Coverage limit -80 dBm'}, ...
        'Location', 'eastoutside');
end