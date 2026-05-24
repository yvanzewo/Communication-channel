function [walls, doors] = addWallWithOpenDoors(walls, doors, p1, p2, doorCenters, doorWidths, name, thickness, er)
    % Add a wall containing one or several open doors.
    %
    % Important:
    % - a door is an opening, so it is not added to env.walls
    % - the wall is split into solid wall segments around the door opening
    % - rays crossing the door opening will not see any wall interaction

    tol = 1e-9;

    wallVector = p2 - p1;
    wallLength = norm(wallVector);
    wallUnit = wallVector / wallLength;

    if isempty(doorCenters)
        walls = addWall(walls, p1, p2, name, thickness, er);
        return;
    end

    if size(doorCenters, 1) == 1
        doorCenters = reshape(doorCenters, 1, 2);
    end

    if numel(doorWidths) == 1
        doorWidths = doorWidths * ones(1, size(doorCenters, 1));
    end

    openings = zeros(size(doorCenters, 1), 2);

    for d = 1:size(doorCenters, 1)
        center = doorCenters(d, :);
        centerPosition = dot(center - p1, wallUnit);

        doorStart = centerPosition - doorWidths(d)/2;
        doorEnd   = centerPosition + doorWidths(d)/2;

        doorStart = max(0, doorStart);
        doorEnd   = min(wallLength, doorEnd);

        openings(d, :) = [doorStart, doorEnd];
    end

    % Sort door openings along the wall
    openings = sortrows(openings, 1);

    currentPosition = 0;
    segmentIndex = 0;

    for d = 1:size(openings, 1)
        doorStart = openings(d, 1);
        doorEnd   = openings(d, 2);

        % Solid wall segment before the door
        if doorStart > currentPosition + tol
            segmentIndex = segmentIndex + 1;

            segP1 = p1 + currentPosition * wallUnit;
            segP2 = p1 + doorStart * wallUnit;

            walls = addWall(walls, segP1, segP2, ...
                sprintf('%s - segment %d', name, segmentIndex), thickness, er);
        end

        % Door opening
        doorP1 = p1 + doorStart * wallUnit;
        doorP2 = p1 + doorEnd   * wallUnit;

        doors = addDoor(doors, doorP1, doorP2, sprintf('%s - open door %d', name, d));

        currentPosition = max(currentPosition, doorEnd);
    end

    % Solid wall segment after the last door
    if currentPosition < wallLength - tol
        segmentIndex = segmentIndex + 1;

        segP1 = p1 + currentPosition * wallUnit;
        segP2 = p2;

        walls = addWall(walls, segP1, segP2, ...
            sprintf('%s - segment %d', name, segmentIndex), thickness, er);
    end
end



