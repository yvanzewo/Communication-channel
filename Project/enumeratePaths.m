function paths = enumeratePaths(env, scenario, maxReflections)
    % Generate all valid paths with:
    % 0 reflection, 1 reflection, ..., maxReflections
    % Transmissions are not limited:
    % once a broken path is constructed, every crossing with other walls
    % is registered as a transmission event.

    wallIds = 1:numel(env.walls);

    paths = [];
    pathCounter = 0;

    for nRef = 0:maxReflections
        sequences = generateReflectionSequences(wallIds, nRef); % generate all possible sequence based on #reflections

        for k = 1:numel(sequences)
            seq = sequences{k};

            path = buildPathFromSequence(env, scenario.BS, scenario.UE, seq);

            if path.valid
                pathCounter = pathCounter + 1;
                path.id = pathCounter;
                paths = [paths, path];
            end
        end
    end
end

