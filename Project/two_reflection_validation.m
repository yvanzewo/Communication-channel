clear; close all; clc;

%% ============================================================
%  GEOMETRY VALIDATION - TWO REFLECTIONS
%  Recursive image method on two perpendicular walls
%  ============================================================

%% Geometry definition
BS = [2, 3];              % base station position [m]
UE = [8, 4];              % user equipment position [m]

walls = [];

% W1: vertical wall x = 0
walls = addWall(walls, [0, 0], [0, 8], 'W1 vertical wall');

% W2: horizontal wall y = 0
walls = addWall(walls, [-5, 0], [12, 0], 'W2 horizontal wall');

% Imposed reflection sequence: first W1, then W2
reflectionSequence = [1 2];

%% Build two-reflection path using image method
[pathNodes, reflectionPoints, images, projections, isValid] = ...
    buildPathFromReflectionSequence(BS, UE, walls, reflectionSequence);

R1 = reflectionPoints(1,:);
R2 = reflectionPoints(2,:);

BS_image_1 = images(2,:);
BS_image_2 = images(3,:);

H1 = projections(1,:);
H2 = projections(2,:);

%% Distances
d_BS_R1 = norm(R1 - BS);
d_R1_R2 = norm(R2 - R1);
d_R2_UE = norm(UE - R2);

d_total = d_BS_R1 + d_R1_R2 + d_R2_UE;
d_image_UE = norm(UE - BS_image_2);

%% Angles
theta_i = zeros(1,2);
theta_r = zeros(1,2);

for k = 1:2
    wall = walls(reflectionSequence(k));

    Pprev = pathNodes(k,:);
    R = pathNodes(k+1,:);
    Pnext = pathNodes(k+2,:);

    incomingDir = (R - Pprev) / norm(R - Pprev);
    outgoingDir = (Pnext - R) / norm(Pnext - R);

    theta_i(k) = incidenceAngleFromDirection(incomingDir, wall);
    theta_r(k) = incidenceAngleFromDirection(outgoingDir, wall);
end

%% Hand-calculation expected values
R1_expected = [0, 8/5];
R2_expected = [16/7, 0];
d_expected = sqrt(149);

theta1_expected = acos(10/sqrt(149));
theta2_expected = acos(7/sqrt(149));

%% Print validation results
fprintf('============================================================\n');
fprintf('TWO-REFLECTION GEOMETRY VALIDATION\n');
fprintf('============================================================\n');

fprintf('BS position                  = [%.3f, %.3f] m\n', BS(1), BS(2));
fprintf('UE position                  = [%.3f, %.3f] m\n', UE(1), UE(2));

fprintf('\nImage points:\n');
fprintf('First image BS^(1)            = [%.3f, %.3f] m\n', BS_image_1(1), BS_image_1(2));
fprintf('Second image BS^(2)           = [%.3f, %.3f] m\n', BS_image_2(1), BS_image_2(2));

fprintf('\nProjection points:\n');
fprintf('H1                            = [%.3f, %.3f] m\n', H1(1), H1(2));
fprintf('H2                            = [%.3f, %.3f] m\n', H2(1), H2(2));

fprintf('\nReflection points:\n');
fprintf('R1 simulator                  = [%.3f, %.3f] m\n', R1(1), R1(2));
fprintf('R1 expected                   = [%.3f, %.3f] m\n', R1_expected(1), R1_expected(2));
fprintf('R2 simulator                  = [%.3f, %.3f] m\n', R2(1), R2(2));
fprintf('R2 expected                   = [%.3f, %.3f] m\n', R2_expected(1), R2_expected(2));

fprintf('\nDistances:\n');
fprintf('d(BS,R1)                      = %.3f m\n', d_BS_R1);
fprintf('d(R1,R2)                      = %.3f m\n', d_R1_R2);
fprintf('d(R2,UE)                      = %.3f m\n', d_R2_UE);
fprintf('Total reflected path          = %.3f m\n', d_total);
fprintf('Expected total path           = %.3f m\n', d_expected);
fprintf('Image BS^(2) to UE distance   = %.3f m\n', d_image_UE);

fprintf('\nAngles:\n');
fprintf('theta_i1 simulator            = %.3f deg\n', rad2deg(theta_i(1)));
fprintf('theta_r1 simulator            = %.3f deg\n', rad2deg(theta_r(1)));
fprintf('theta_1 expected              = %.3f deg\n', rad2deg(theta1_expected));

fprintf('theta_i2 simulator            = %.3f deg\n', rad2deg(theta_i(2)));
fprintf('theta_r2 simulator            = %.3f deg\n', rad2deg(theta_r(2)));
fprintf('theta_2 expected              = %.3f deg\n', rad2deg(theta2_expected));

fprintf('\nErrors:\n');
fprintf('|R1 - R1_expected|            = %.3e m\n', norm(R1 - R1_expected));
fprintf('|R2 - R2_expected|            = %.3e m\n', norm(R2 - R2_expected));
fprintf('|d_total - d_expected|        = %.3e m\n', abs(d_total - d_expected));
fprintf('|theta_i1 - theta_r1|         = %.3e deg\n', abs(rad2deg(theta_i(1)-theta_r(1))));
fprintf('|theta_i2 - theta_r2|         = %.3e deg\n', abs(rad2deg(theta_i(2)-theta_r(2))));
fprintf('Physical path valid?          = %d\n', isValid);
fprintf('============================================================\n');

%% Plot geometry
figure('Color','w');
hold on; grid on; axis equal;

% Walls
h_wall1 = plot([walls(1).p1(1), walls(1).p2(1)], ...
               [walls(1).p1(2), walls(1).p2(2)], ...
               'k-', 'LineWidth', 3);

h_wall2 = plot([walls(2).p1(1), walls(2).p2(1)], ...
               [walls(2).p1(2), walls(2).p2(2)], ...
               'k-', 'LineWidth', 3);

% Two-reflection path
h_path = plot(pathNodes(:,1), pathNodes(:,2), ...
              'r-', 'LineWidth', 2);

% Final image construction line
h_image = plot([BS_image_2(1), UE(1)], [BS_image_2(2), UE(2)], ...
               'm--', 'LineWidth', 1.5);

% Image points
h_img1 = plot(BS_image_1(1), BS_image_1(2), 'mx', ...
              'LineWidth', 2, 'MarkerSize', 10);

h_img2 = plot(BS_image_2(1), BS_image_2(2), 'm+', ...
              'LineWidth', 2, 'MarkerSize', 10);

% Projection points
h_H1 = plot(H1(1), H1(2), 'gs', ...
            'MarkerFaceColor', 'g', 'MarkerSize', 8);

h_H2 = plot(H2(1), H2(2), 'gd', ...
            'MarkerFaceColor', 'g', 'MarkerSize', 8);

% BS, UE, reflection points
h_BS = plot(BS(1), BS(2), 'bp', ...
            'MarkerFaceColor', 'b', 'MarkerSize', 14);

h_UE = plot(UE(1), UE(2), 'ro', ...
            'MarkerFaceColor', 'r', 'MarkerSize', 9);

h_R = plot(reflectionPoints(:,1), reflectionPoints(:,2), 'ko', ...
           'MarkerFaceColor', 'k', 'MarkerSize', 8);

% Normals and incidence angle arcs
for k = 1:2
    wall = walls(reflectionSequence(k));
    R = reflectionPoints(k,:);
    prevPoint = pathNodes(k,:);

    normalDir = wall.normal / norm(wall.normal);

    if dot(normalDir, prevPoint - R) < 0
        normalDir = -normalDir;
    end

    incidentDirAtR = (prevPoint - R) / norm(prevPoint - R);

    quiver(R(1), R(2), ...
           1.2*normalDir(1), 1.2*normalDir(2), ...
           0, 'k', 'LineWidth', 1.3, 'MaxHeadSize', 0.8);

    drawAngleArc(R, normalDir, incidentDirAtR, 0.7, 'k');

    bisectorDir = normalDir + incidentDirAtR;
    bisectorDir = bisectorDir / norm(bisectorDir);

    textPos = R + 1.0*bisectorDir;

    text(textPos(1), textPos(2), ...
        sprintf('\\theta_{i,%d}=%.1f^\\circ', k, rad2deg(theta_i(k))), ...
        'BackgroundColor', 'w', ...
        'EdgeColor', 'k', ...
        'FontWeight', 'bold');
end

% Labels
text(BS(1)+0.15, BS(2)+0.15, 'BS', 'Color', 'b', 'FontWeight', 'bold');
text(UE(1)+0.15, UE(2)+0.15, 'UE', 'Color', 'r', 'FontWeight', 'bold');
text(R1(1)+0.15, R1(2)+0.15, 'R1', 'Color', 'k', 'FontWeight', 'bold');
text(R2(1)+0.15, R2(2)+0.15, 'R2', 'Color', 'k', 'FontWeight', 'bold');

text(BS_image_1(1)-1.2, BS_image_1(2)+0.2, 'BS^{(1)}', ...
     'Color', 'm', 'FontWeight', 'bold');

text(BS_image_2(1)-1.2, BS_image_2(2)-0.4, 'BS^{(2)}', ...
     'Color', 'm', 'FontWeight', 'bold');

text(H1(1)+0.15, H1(2)+0.15, 'H1', 'Color', 'g', 'FontWeight', 'bold');
text(H2(1)+0.15, H2(2)+0.15, 'H2', 'Color', 'g', 'FontWeight', 'bold');

xlabel('x [m]');
ylabel('y [m]');
title('Two-reflection validation using the recursive image method');

legend([h_wall1, h_path, h_image, h_BS, h_UE, h_R, h_img1, h_img2, h_H1, h_H2], ...
       {'Reflecting walls', ...
        'Two-reflection path', ...
        'Final image construction line', ...
        'BS', ...
        'UE', ...
        'Reflection points', ...
        'First image', ...
        'Second image', ...
        'First projection point', ...
        'Second projection point'}, ...
       'Location', 'eastoutside');

xlim([-5.5 9]);
ylim([-3.5 5]);

%% ============================================================
%  LOCAL FUNCTIONS
%  ============================================================

function walls = addWall(walls, p1, p2, name)
    wall.id = numel(walls) + 1;
    wall.name = name;
    wall.p1 = p1;
    wall.p2 = p2;

    t = p2 - p1;
    wall.length = norm(t);
    wall.tangent = t / wall.length;
    wall.normal = [-wall.tangent(2), wall.tangent(1)];

    walls = [walls, wall];
end

function [pathNodes, reflectionPoints, images, projections, isValid] = ...
    buildPathFromReflectionSequence(BS, UE, walls, reflectionSequence)

    nRef = numel(reflectionSequence);

    images = zeros(nRef+1,2);
    projections = zeros(nRef,2);
    reflectionPoints = zeros(nRef,2);

    images(1,:) = BS;

    % Step 1: successive images
    for k = 1:nRef
        wall = walls(reflectionSequence(k));

        [images(k+1,:), projections(k,:)] = ...
            mirrorPointAcrossWall(images(k,:), wall);
    end

    % Step 2: recover reflection points backwards
    target = UE;
    isValid = true;

    for k = nRef:-1:1
        wall = walls(reflectionSequence(k));
        imagePoint = images(k+1,:);

        [R, ok, tWall, uRay] = segmentSegmentIntersection( ...
            wall.p1, wall.p2, imagePoint, target);

        if ~ok || tWall < 0 || tWall > 1 || uRay < 0 || uRay > 1
            isValid = false;
        end

        reflectionPoints(k,:) = R;
        target = R;
    end

    pathNodes = [BS; reflectionPoints; UE];
end

function [P_image, projection] = mirrorPointAcrossWall(P, wall)
    AP = P - wall.p1;
    projection = wall.p1 + dot(AP, wall.tangent)*wall.tangent;
    P_image = 2*projection - P;
end

function theta_i = incidenceAngleFromDirection(dir, wall)
    cosTheta = abs(dot(dir, wall.normal));
    cosTheta = min(max(cosTheta, 0), 1);
    theta_i = acos(cosTheta);
end

function [I, ok, t, u] = segmentSegmentIntersection(A, B, C, D)
    % Intersection between:
    % segment 1 = A + t(B-A)
    % segment 2 = C + u(D-C)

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

    ok = t >= -tol && t <= 1+tol && u >= -tol && u <= 1+tol;
end

function drawAngleArc(center, v1, v2, radius, colorSpec)
    v1 = v1 / norm(v1);
    v2 = v2 / norm(v2);

    a1 = atan2(v1(2), v1(1));
    a2 = atan2(v2(2), v2(1));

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
        'LineWidth', 1.7);
end