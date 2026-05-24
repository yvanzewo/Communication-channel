function label = buildPathLabel(path, env)
    % Build a readable label such as:
    % BS -> T(W5) -> R(W8) -> T(W7) -> UE

    label = 'BS';

    nSegments = size(path.nodes, 1) - 1;
    nRef = path.nReflections;

    transmissionCounter = 0;

    for s = 1:nSegments
        % transmission events on current segment
        idxSeg = find([path.transmissions.segmentIndex] == s);

        if ~isempty(idxSeg)
            [~, idxLocal] = sort([path.transmissions(idxSeg).tau]);
            idxSeg = idxSeg(idxLocal);

            for ii = 1:numel(idxSeg)
                transmissionCounter = transmissionCounter + 1;
                wallId = path.transmissions(idxSeg(ii)).wallId;
                label = sprintf('%s -> T%d(W%d)', label, transmissionCounter, wallId);
            end
        end

        % reflection after this segment (except after last segment)
        if s <= nRef
            wallId = path.reflectionWallIds(s);
            label = sprintf('%s -> R%d(W%d)', label, s, wallId);
        end
    end

    label = sprintf('%s -> UE', label);
end

