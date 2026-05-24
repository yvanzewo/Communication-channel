function paths = sortPaths(paths)
    if isempty(paths)
        return;
    end

    nRef = [paths.nReflections];
    L    = [paths.totalLength];

    T = [(1:numel(paths)).', nRef(:), L(:)];
    T = sortrows(T, [2 3]);

    paths = paths(T(:,1));
end
