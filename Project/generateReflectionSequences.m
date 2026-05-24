function sequences = generateReflectionSequences(wallIds, nRef)

    % Generate all wall sequences of length nRef
    % We forbid immediate repetition of the same wall:
    % [3 3] is discarded.

    if nRef == 0 % no reflection: direct path
        sequences = {[]};
        return;
    end

    if nRef == 1
        sequences = cell(1, numel(wallIds));
        for i = 1:numel(wallIds)
            sequences{i} = wallIds(i);
        end
        return; % work done for 1 reflection
    end

    shorter = generateReflectionSequences(wallIds, nRef - 1);
    sequences = {};

    for i = 1:numel(shorter)
        baseSeq = shorter{i};
        lastWall = baseSeq(end);

        for w = wallIds
            if w ~= lastWall % append wall if isn't the same as previous
                sequences{end+1} = [baseSeq, w]; %#ok<AGROW>
            end
        end
    end
end