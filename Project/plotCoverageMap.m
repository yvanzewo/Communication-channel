function plotCoverageMap(env, scenario, mapData)
    % Plot binary coverage map:
    % 1 = covered
    % 0 = not covered

    figure('Color', 'w');
    hold on;

    imagesc(mapData.xCenters, mapData.yCenters, mapData.coverageMap);
    set(gca, 'YDir', 'normal');
    axis equal tight;
    colorbar;

    xlabel('x [m]');
    ylabel('y [m]');
    title(sprintf('Coverage map: area = %.2f m^2, %.2f %% covered', ...
        mapData.coverageArea_m2, mapData.coveragePercentage));

    % Draw walls on top of coverage map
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

    h1 = plot(nan, nan, 'k-', 'LineWidth', 2);
    h2 = plot(nan, nan, 'bp', 'MarkerFaceColor', 'b', 'MarkerSize', 12);

    legend([h1 h2], ...
        {'Solid wall centerline', 'BS'}, ...
        'Location', 'eastoutside');
end