function Pimg = mirrorPointAcrossWall(P, wall)
    % Reflect point P across the infinite line supporting the wall.

    AP = P - wall.p1;
    projection = wall.p1 + dot(AP, wall.tangent) * wall.tangent;
    Pimg = 2 * projection - P;
end