function drawApartmentAndPaths(env, scenario, paths, maxReflectionsToPlot, plotMode, selectedPathId)
    figure('Color', 'w');
    hold on; axis equal; grid on;

    % Draw walls
    for w = 1:numel(env.walls)
        wall = env.walls(w);
        plot([wall.p1(1), wall.p2(1)], [wall.p1(2), wall.p2(2)], ...
             'k-', 'LineWidth', 2);
    end

    % Note:
    % Open doors are not drawn with a specific color.
    % They appear naturally as gaps between wall segments.

    % Draw BS and UE
    plot(scenario.BS(1), scenario.BS(2), 'bp', ...
         'MarkerFaceColor', 'b', 'MarkerSize', 14);

    plot(scenario.UE(1), scenario.UE(2), 'md', ...
         'MarkerFaceColor', 'm', 'MarkerSize', 10, 'LineWidth', 1.5);

    text(scenario.BS(1)+0.15, scenario.BS(2)+0.15, 'BS', ...
         'Color', 'b', 'FontWeight', 'bold');

    text(scenario.UE(1)+0.15, scenario.UE(2)+0.15, 'UE', ...
         'Color', 'm', 'FontWeight', 'bold');

    % Color by number of reflections
    cmap = lines(maxReflectionsToPlot + 1);

    % Fixed marker colors for reflection/transmission points
    % This keeps the legend consistent with the plotted points.
    reflectionMarkerColor = [0 0 0];          % black
    transmissionMarkerColor = [0.15 0.15 0.15]; % dark gray

    % Select which paths must be plotted
    pathsToPlot = [];

    if strcmpi(plotMode, 'selected')
        for k = 1:numel(paths)
            if paths(k).id == selectedPathId
                pathsToPlot = k;
                break;
            end
        end

        if isempty(pathsToPlot)
            warning('Selected path ID %d was not found. No ray path plotted.', selectedPathId);
        end

    elseif strcmpi(plotMode, 'all')
        for k = 1:numel(paths)
            if paths(k).nReflections <= maxReflectionsToPlot
                pathsToPlot = [pathsToPlot, k]; %#ok<AGROW>
            end
        end

    else
        error('plotMode must be either ''all'' or ''selected''.');
    end

    % Draw paths
    for idx = 1:numel(pathsToPlot)
        k = pathsToPlot(idx);

        if paths(k).nReflections > maxReflectionsToPlot && strcmpi(plotMode, 'all')
            continue;
        end

        if paths(k).nReflections <= maxReflectionsToPlot
            col = cmap(paths(k).nReflections + 1, :);
        else
            col = [0.85 0.33 0.10]; % fallback color if selected path has more reflections
        end

        nodes = paths(k).nodes;

        % Draw polyline
        plot(nodes(:,1), nodes(:,2), '-', 'Color', col, 'LineWidth', 1.6);

        % Draw reflection points
        for r = 1:numel(paths(k).reflections)
            R = paths(k).reflections(r).point;
            plot(R(1), R(2), 'o', ...
                 'Color', reflectionMarkerColor, ...
                 'MarkerFaceColor', reflectionMarkerColor, ...
                 'MarkerSize', 6);
        end

        % Draw transmission points
        for t = 1:numel(paths(k).transmissions)
            T = paths(k).transmissions(t).point;
            plot(T(1), T(2), 'x', ...
                 'Color', transmissionMarkerColor, ...
                 'LineWidth', 1.7, ...
                 'MarkerSize', 7);
        end
    end

    xlim([-0.5, env.size(1)+0.5]);
    ylim([-0.5, env.size(2)+0.5]);

    xlabel('x [m]');
    ylabel('y [m]');

    if strcmpi(plotMode, 'selected')
        title(sprintf('Selected ray path: Path %d', selectedPathId));
    else
        title(sprintf('Large indoor ray paths (ploting only paths with <= %d reflections)', maxReflectionsToPlot));
    end

    % Legend
    h1 = plot(nan, nan, 'k-', 'LineWidth', 2);
    h2 = plot(nan, nan, 'bp', 'MarkerFaceColor', 'b', 'MarkerSize', 12);
    h3 = plot(nan, nan, 'md', 'MarkerFaceColor', 'm', 'MarkerSize', 9, 'LineWidth', 1.5);
    h4 = plot(nan, nan, 'o', ...
              'Color', reflectionMarkerColor, ...
              'MarkerFaceColor', reflectionMarkerColor, ...
              'MarkerSize', 6);
    h5 = plot(nan, nan, 'x', ...
              'Color', transmissionMarkerColor, ...
              'LineWidth', 1.7, ...
              'MarkerSize', 7);

    legend([h1 h2 h3 h4 h5], ...
        {'Solid wall centerline', 'BS', 'UE', 'Reflection point', 'Transmission point'}, ...
        'Location', 'eastoutside');
end