function path = buildPathFromSequence(env, BS, UE, reflectionWallIds)
    % Build one candidate path for a given reflection-wall sequence.
    % Example:
    % reflectionWallIds = [5 8 2]
    % means candidate path:
    % BS -> R(on wall 5) -> R(on wall 8) -> R(on wall 2) -> UE
    %
    % After reflection points are found,
    % every crossing with other walls is stored as a transmission event.

    tol = 1e-9;

    nRef = numel(reflectionWallIds);

    path.valid = false;
    path.reflectionWallIds = reflectionWallIds;
    path.reflections = []; % to store reflection points 
    path.transmissions = []; % store the transmission points
    path.nodes = [];
    path.totalLength = NaN;
    path.label = '';
    path.nReflections = nRef;
    path.nTransmissions = 0;

    %% ------------------------------------------------------------
    %  Step A - Build recursive image points
    %% ------------------------------------------------------------
    images = zeros(nRef + 1, 2); % matrix storing image points and original BS
    images(1, :) = BS;

    for i = 1:nRef
        wall = env.walls(reflectionWallIds(i)); % select the current reflection wall
        images(i+1, :) = mirrorPointAcrossWall(images(i, :), wall); % reflects the previous image across the current wall
    end

    %% ------------------------------------------------------------
    %  Step B - Recover reflection points backwards
    %% ------------------------------------------------------------
    reflectionPoints = zeros(nRef, 2); % matrix storing all reflection points
    target = UE;

    for i = nRef:-1:1
        wall = env.walls(reflectionWallIds(i));
        imagePoint = images(i+1, :);

        [R, ok, tWall, uRay] = segmentSegmentIntersection( ...
            wall.p1, wall.p2, imagePoint, target);

        % Reflection point must lie on:
        % - the finite wall segment
        % - the segment joining current image point to current target
        if ~ok
            return;
        end

        if ~(tWall > tol && tWall < 1 - tol)
            return;
        end

        if ~(uRay > tol && uRay < 1 - tol)
            return;
        end

        reflectionPoints(i, :) = R;
        target = R; % one last reflection point found, it becomes new target
    end

    %% ------------------------------------------------------------
    %  Step C - Build path nodes
    %% ------------------------------------------------------------
    nodes = [BS; reflectionPoints; UE];

    %% ------------------------------------------------------------
    %  Step D - Store reflection events and their angles
    %% ------------------------------------------------------------
    reflections = struct('wallId', {}, 'point', {}, 'theta_i', {}); % store the reflection wall, point and incidence angle

    for i = 1:nRef
        wallId = reflectionWallIds(i);
        wall   = env.walls(wallId);

        prevPoint = nodes(i, :);
        R         = nodes(i+1, :);

        incomingDir = (R - prevPoint) / norm(R - prevPoint);
        theta_i = incidenceAngleFromDirection(incomingDir, wall);

        reflections(i).wallId  = wallId;
        reflections(i).point   = R;
        reflections(i).theta_i = theta_i;
    end

    %% ------------------------------------------------------------
    %  Step E - Store transmission events on each segment
    %% ------------------------------------------------------------
    transmissions = findTransmissionEvents(env, nodes, reflectionWallIds);

    %% ------------------------------------------------------------
    %  Step F - Final path struct
    %% ------------------------------------------------------------
    path.valid = true;
    path.nodes = nodes;
    path.reflections = reflections; % all reflection informations
    path.transmissions = transmissions;
    path.nTransmissions = numel(transmissions);

    segVec = diff(nodes, 1, 1); % all segment vector
    path.totalLength = sum(sqrt(sum(segVec.^2, 2)));

    path.label = buildPathLabel(path, env);
end