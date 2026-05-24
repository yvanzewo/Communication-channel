clear; close all; clc;

%% ============================================================
%  GEOMETRY VALIDATION - SINGLE REFLECTION
%  Image method on one horizontal wall
%  ============================================================

%% Geometry definition
BS = [4, 6];              % base station position [m]
UE = [16, 3];             % user equipment position [m]

wall.p1 = [0, 0];         % wall start point [m]
wall.p2 = [20, 0];        % wall end point [m]
wall.name = 'Validation horizontal wall';
wall.thickness = 0.15;
wall.er = 4;

%% Build wall tangent and normal
wallVector = wall.p2 - wall.p1;
wall.length = norm(wallVector);
wall.tangent = wallVector / wall.length;      % unit wall vector
wall.normal = [-wall.tangent(2), wall.tangent(1)];

%% Image method
[R, BS_image, projectionPoint, isPhysical, tWall, uRay] = ...
    imageReflectionPointValidation(BS, UE, wall);

%% Distances
d_BS_R = norm(R - BS);
d_R_UE = norm(UE - R);
d_total_reflected = d_BS_R + d_R_UE;

d_image_UE = norm(UE - BS_image);
d_LOS = norm(UE - BS);

%% Angles
incidentDirection = (R - BS) / norm(R - BS);
reflectedDirection = (UE - R) / norm(UE - R);

theta_i = incidenceAngleFromDirection(incidentDirection, wall);
theta_r = incidenceAngleFromDirection(reflectedDirection, wall);

%% Print results
fprintf('============================================================\n');
fprintf('SINGLE REFLECTION GEOMETRY VALIDATION\n');
fprintf('============================================================\n');

fprintf('BS position                     = [%.3f, %.3f] m\n', BS(1), BS(2));
fprintf('UE position                     = [%.3f, %.3f] m\n', UE(1), UE(2));
fprintf('Wall point A                    = [%.3f, %.3f] m\n', wall.p1(1), wall.p1(2));
fprintf('Wall point B                    = [%.3f, %.3f] m\n', wall.p2(1), wall.p2(2));

fprintf('\nWall geometry:\n');
fprintf('Wall unit vector t              = [%.3f, %.3f]\n', wall.tangent(1), wall.tangent(2));
fprintf('Wall normal vector n            = [%.3f, %.3f]\n', wall.normal(1), wall.normal(2));

fprintf('\nImage method:\n');
fprintf('Projection point H              = [%.3f, %.3f] m\n', projectionPoint(1), projectionPoint(2));
fprintf('Image BS point BS_image         = [%.3f, %.3f] m\n', BS_image(1), BS_image(2));
fprintf('Reflection point R              = [%.3f, %.3f] m\n', R(1), R(2));
fprintf('Physical reflection?            = %d\n', isPhysical);
fprintf('tWall                           = %.3f\n', tWall);
fprintf('uRay                            = %.3f\n', uRay);

fprintf('\nDistances:\n');
fprintf('d(BS,R)                         = %.3f m\n', d_BS_R);
fprintf('d(R,UE)                         = %.3f m\n', d_R_UE);
fprintf('Total reflected path            = %.3f m\n', d_total_reflected);
fprintf('Distance image BS to UE         = %.3f m\n', d_image_UE);
fprintf('Direct LOS distance             = %.3f m\n', d_LOS);

fprintf('\nAngles:\n');
fprintf('Incidence angle theta_i         = %.3f deg\n', rad2deg(theta_i));
fprintf('Reflection angle theta_r        = %.3f deg\n', rad2deg(theta_r));
fprintf('Difference |theta_i-theta_r|    = %.3e deg\n', abs(rad2deg(theta_i-theta_r)));

fprintf('============================================================\n');

%% Put results in a table
quantity = {
    'Projection point H x'
    'Projection point H y'
    'Image BS x'
    'Image BS y'
    'Reflection point R x'
    'Reflection point R y'
    'Wall tangent x'
    'Wall tangent y'
    'Wall normal x'
    'Wall normal y'
    'd(BS,R)'
    'd(R,UE)'
    'Total reflected path'
    'Image BS to UE distance'
    'Incidence angle'
    'Reflection angle'
    };

value = [
    projectionPoint(1)
    projectionPoint(2)
    BS_image(1)
    BS_image(2)
    R(1)
    R(2)
    wall.tangent(1)
    wall.tangent(2)
    wall.normal(1)
    wall.normal(2)
    d_BS_R
    d_R_UE
    d_total_reflected
    d_image_UE
    rad2deg(theta_i)
    rad2deg(theta_r)
    ];

T = table(quantity, value);
disp(T);

%% Plot geometry
figure('Color','w');
hold on; grid on; axis equal;

%% Wall
h_wall = plot([wall.p1(1), wall.p2(1)], [wall.p1(2), wall.p2(2)], ...
    'k-', 'LineWidth', 3);

%% Direct LOS line
h_los = plot([BS(1), UE(1)], [BS(2), UE(2)], ...
    'b--', 'LineWidth', 1.2);

%% Reflected path
h_ref1 = plot([BS(1), R(1)], [BS(2), R(2)], ...
    'r-', 'LineWidth', 2);

h_ref2 = plot([R(1), UE(1)], [R(2), UE(2)], ...
    'r-', 'LineWidth', 2);

%% Image construction line
h_image_line = plot([BS_image(1), UE(1)], [BS_image(2), UE(2)], ...
    'm--', 'LineWidth', 1.5);

%% Projection segment BS to H
plot([BS(1), projectionPoint(1)], [BS(2), projectionPoint(2)], ...
    'g:', 'LineWidth', 1.5);

%% Points
h_BS = plot(BS(1), BS(2), 'bp', ...
    'MarkerFaceColor', 'b', 'MarkerSize', 14);

h_UE = plot(UE(1), UE(2), 'ro', ...
    'MarkerFaceColor', 'r', 'MarkerSize', 9);

h_R = plot(R(1), R(2), 'ko', ...
    'MarkerFaceColor', 'k', 'MarkerSize', 8);

h_BS_image = plot(BS_image(1), BS_image(2), 'mx', ...
    'LineWidth', 2, 'MarkerSize', 10);

h_projection = plot(projectionPoint(1), projectionPoint(2), 'gs', ...
    'MarkerFaceColor', 'g', 'MarkerSize', 8);

%% Normal vector at reflection point
normalScale = 2;

h_normal = quiver(R(1), R(2), ...
       normalScale*wall.normal(1), normalScale*wall.normal(2), ...
       0, 'k', 'LineWidth', 1.5, 'MaxHeadSize', 0.8);

%% Draw incidence angle theta_i at the reflection point

% Direction of the normal pointing toward the incident ray side
normalDir = wall.normal / norm(wall.normal);

if dot(normalDir, BS - R) < 0
    normalDir = -normalDir;
end

% Direction from reflection point toward BS
incidentDirAtR = (BS - R) / norm(BS - R);

% Draw angle arc between normal and incident ray
arcRadius = 1.2;
drawAngleArc(R, normalDir, incidentDirAtR, arcRadius, 'k');

% Put angle label
bisectorDir = normalDir + incidentDirAtR;
bisectorDir = bisectorDir / norm(bisectorDir);

thetaTextPosition = R + 1.75 * bisectorDir;

text(thetaTextPosition(1), thetaTextPosition(2), ...
    sprintf('\\theta_i = %.1f^\\circ', rad2deg(theta_i)), ...
    'Color', 'k', ...
    'FontWeight', 'bold', ...
    'BackgroundColor', 'w', ...
    'EdgeColor', 'k');

%% Labels
text(BS(1)+0.2, BS(2)+0.2, 'BS', ...
    'Color', 'b', 'FontWeight', 'bold');

text(UE(1)+0.2, UE(2)+0.2, 'UE', ...
    'Color', 'r', 'FontWeight', 'bold');

text(R(1)+0.2, R(2)+0.2, 'R', ...
    'Color', 'k', 'FontWeight', 'bold');

text(BS_image(1)+0.2, BS_image(2)-0.4, 'BS image', ...
    'Color', 'm', 'FontWeight', 'bold');

text(projectionPoint(1)+0.2, projectionPoint(2)+0.2, 'H', ...
    'Color', 'g', 'FontWeight', 'bold');

text(R(1)+0.3, R(2)+1.8, 'normal', ...
    'Color', 'k');

%% Optional coordinate labels for important points
text(BS(1)-0.9, BS(2)-1.0, sprintf('X %.0f\nY %.0f', BS(1), BS(2)), ...
    'BackgroundColor', 'w', 'EdgeColor', [0.6 0.6 0.6]);

text(UE(1)+0.3, UE(2)-1.0, sprintf('X %.0f\nY %.0f', UE(1), UE(2)), ...
    'BackgroundColor', 'w', 'EdgeColor', [0.6 0.6 0.6]);

text(projectionPoint(1)-0.9, projectionPoint(2)-1.1, ...
    sprintf('X %.0f\nY %.0f', projectionPoint(1), projectionPoint(2)), ...
    'BackgroundColor', 'w', 'EdgeColor', [0.6 0.6 0.6]);

text(BS_image(1)-1.0, BS_image(2)-0.9, ...
    sprintf('X %.0f\nY %.0f', BS_image(1), BS_image(2)), ...
    'BackgroundColor', 'w', 'EdgeColor', [0.6 0.6 0.6]);

text(wall.p1(1)+0.3, wall.p1(2)+0.5, ...
    sprintf('X %.0f\nY %.0f', wall.p1(1), wall.p1(2)), ...
    'BackgroundColor', 'w', 'EdgeColor', [0.6 0.6 0.6]);

text(wall.p2(1)-1.1, wall.p2(2)+0.5, ...
    sprintf('X %.0f\nY %.0f', wall.p2(1), wall.p2(2)), ...
    'BackgroundColor', 'w', 'EdgeColor', [0.6 0.6 0.6]);

%% Axes and legend
xlabel('x [m]');
ylabel('y [m]');
title('Single reflection validation using the image method');

legend([h_wall, h_los, h_ref1, h_ref2, h_image_line, ...
        h_BS, h_UE, h_R, h_BS_image, h_projection, h_normal], ...
       {'Reflecting wall', ...
        'Direct LOS line', ...
        'Reflected path BS-R', ...
        'Reflected path R-UE', ...
        'Image construction line', ...
        'BS', ...
        'UE', ...
        'Reflection point', ...
        'Image BS', ...
        'Projection point', ...
        'Wall normal'}, ...
       'Location', 'eastoutside');

xlim([0 20]);
ylim([-6.5 6.5]);

%% ============================================================
%  LOCAL FUNCTIONS
%  ============================================================

function [R, P_image, projection, isPhysical, tWall, uRay] = ...
    imageReflectionPointValidation(P, Q, wall)
    % P = transmitter point, here BS
    % Q = receiver point, here UE
    %
    % Step 1: project P on the wall line.
    % Step 2: reflect P across the wall line.
    % Step 3: intersect line P_image -> Q with the wall.

    AP = P - wall.p1;

    projection = wall.p1 + dot(AP, wall.tangent) * wall.tangent;

    P_image = 2*projection - P;

    [R, ok, tWall, uRay] = segmentSegmentIntersection( ...
        wall.p1, wall.p2, P_image, Q);

    isPhysical = ok && tWall >= 0 && tWall <= 1 && uRay >= 0 && uRay <= 1;
end

function theta_i = incidenceAngleFromDirection(dir, wall)
    cosTheta = abs(dot(dir, wall.normal));
    cosTheta = min(max(cosTheta, 0), 1);
    theta_i = acos(cosTheta);
end

function [I, ok, t, u] = segmentSegmentIntersection(A, B, C, D)
    % Intersection between:
    % segment 1 = A + t(B-A), 0 <= t <= 1
    % segment 2 = C + u(D-C), 0 <= u <= 1

    tol = 1e-12;

    v1 = B - A;
    v2 = D - C;

    M = [v1(:), -v2(:)];
    rhs = (C - A).';

    if abs(det(M)) < tol
        I = [NaN, NaN];
        ok = false;
        t = NaN;
        u = NaN;
        return;
    end

    sol = M \ rhs;
    t = sol(1);
    u = sol(2);

    I = A + t*v1;

    ok = t >= -tol && t <= 1 + tol && u >= -tol && u <= 1 + tol;
end

function drawAngleArc(center, v1, v2, radius, colorSpec)
    % Draw an angle arc between two unit vectors v1 and v2.
    %
    % center    : angle vertex
    % v1, v2    : vectors defining the angle
    % radius    : radius of the arc
    % colorSpec : color of the arc

    v1 = v1 / norm(v1);
    v2 = v2 / norm(v2);

    a1 = atan2(v1(2), v1(1));
    a2 = atan2(v2(2), v2(1));

    % Force the shortest angular path
    da = a2 - a1;

    if da > pi
        a2 = a2 - 2*pi;
    elseif da < -pi
        a2 = a2 + 2*pi;
    end

    angles = linspace(a1, a2, 60);

    xArc = center(1) + radius*cos(angles);
    yArc = center(2) + radius*sin(angles);

    plot(xArc, yArc, '-', ...
        'Color', colorSpec, ...
        'LineWidth', 1.8);
end