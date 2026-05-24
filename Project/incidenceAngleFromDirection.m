function theta_i = incidenceAngleFromDirection(dir, wall)
    cosTheta = abs(dot(dir, wall.normal));
    cosTheta = min(max(cosTheta, 0), 1);
    theta_i = acos(cosTheta);
end
