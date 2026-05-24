function walls = addWall(walls, p1, p2, name, thickness, er)
    wall.id        = numel(walls) + 1;
    wall.name      = name;
    wall.p1        = p1;
    wall.p2        = p2;
    wall.thickness = thickness;   % used later for transmitted field
    wall.er        = er;          % relative permittivity

    t = p2 - p1;
    wall.length = norm(t);
    wall.tangent = t / norm(t); % unit wall vector

    % One normal vector 
    wall.normal = [-wall.tangent(2), wall.tangent(1)];

    walls = [walls, wall];
end