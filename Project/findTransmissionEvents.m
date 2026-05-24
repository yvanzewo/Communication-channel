function transmissions = findTransmissionEvents(env, nodes, reflectionWallIds)
    % For each path segment, find all crossings with walls.
    %
    % If the segment ends on a reflection wall, that endpoint is NOT a
    % transmission point.
    %
    % If the segment starts on a reflection wall, that startpoint is NOT a
    % transmission point either.
    %
    % All other wall crossings are counted as transmission events.

    tol = 1e-9;

    nSegments = size(nodes, 1) - 1;
    nRef = numel(reflectionWallIds);

    transmissions = struct('wallId', {}, 'point', {}, 'segmentIndex', {}, ...
                           'tau', {}, 'theta_i', {}, 'theta_t', {}, ...
                           'thickness', {});

    count = 0;

    for s = 1:nSegments
        P1 = nodes(s,   :);
        P2 = nodes(s+1, :); % P1: start and P2: end of current segment

        if norm(P2 - P1) < tol
            continue;
        end

        dir = (P2 - P1) / norm(P2 - P1);

        % Reflection wall touched at segment start ( not count it )
        startReflectionWall = [];
        if s > 1
            startReflectionWall = reflectionWallIds(s-1);
        end

        % Reflection wall touched at segment end ( not count it )
        endReflectionWall = [];
        if s <= nRef
            endReflectionWall = reflectionWallIds(s);
        end

        localEvents = [];

        for w = 1:numel(env.walls) % check every wall against the current segment
            wall = env.walls(w);

            [I, ok, tauPath, tauWall] = segmentSegmentIntersection(P1, P2, wall.p1, wall.p2);

            if ~ok
                continue;
            end

            % Ignore reflection endpoint at the segment start
            if ~isempty(startReflectionWall) && w == startReflectionWall && tauPath < tol
                continue;
            end

            % Ignore reflection endpoint at the segment end
            if ~isempty(endReflectionWall) && w == endReflectionWall && tauPath > 1 - tol
                continue;
            end

            % Ignore corner-touching at endpoints of the segment if needed
            if tauPath < tol || tauPath > 1 - tol
                continue;
            end

            [theta_i, theta_t] = transmissionAngles(dir, wall);

            event.wallId      = w;
            event.point       = I;
            event.segmentIndex = s;
            event.tau         = tauPath;
            event.theta_i     = theta_i;
            event.theta_t     = theta_t;
            event.thickness   = wall.thickness;

            localEvents = [localEvents, event]; %#ok<AGROW>
        end

        % Sort transmission points in the order they appear along the segment
        if ~isempty(localEvents)
            [~, idx] = sort([localEvents.tau]);
            localEvents = localEvents(idx);

            for i = 1:numel(localEvents)
                count = count + 1;
                transmissions(count) = localEvents(i); %#ok<AGROW>
            end
        end
    end
end