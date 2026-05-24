function [theta_i, theta_t] = transmissionAngles(dir, wall)
    % Compute incidence and transmission angles for a segment crossing a wall.
    % We assume:
    % - medium 1 = air (n1 = 1)
    % - medium 2 = wall (n2 = sqrt(er))
    %
    % These values are stored now and will be used later in Step 2.

    % cosTheta = abs(dot(dir, wall.normal));
    % cosTheta = min(max(cosTheta, 0), 1);
    % theta_i = acos(cosTheta);
    theta_i = incidenceAngleFromDirection(dir, wall);


    n1 = 1;
    n2 = sqrt(wall.er);

    sinTheta_t = (n1 / n2) * sin(theta_i); % use snell law
    sinTheta_t = min(max(sinTheta_t, 0), 1);
    theta_t = asin(sinTheta_t);
end
