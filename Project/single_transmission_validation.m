clear; close all; clc;

%% ============================================================
%  GEOMETRY VALIDATION - SINGLE TRANSMISSION
%  Detection of one transmission point through one wall
%  ============================================================

%% Geometry definition
BS = [2, 2];              % base station position [m]
UE = [8, 6];              % user equipment position [m]

wall.p1 = [5, 0];         % wall start point [m]
wall.p2 = [5, 10];        % wall end point [m]
wall.name = 'Validation vertical wall';
wall.thickness = 0.15;    % wall thickness [m]
wall.er = 4;              % relative permittivity

%% Build wall tangent and normal
wallVector = wall.p2 - wall.p1;
wall.length = norm(wallVector);
wall.tangent = wallVector / wall.length;
wall.normal = [-wall.tangent(2), wall.tangent(1)];

%% Find transmission point
[Tpoint, ok, tauPath, tauWall] = segmentSegmentIntersection( ...
    BS, UE, wall.p1, wall.p2);

%% Compute ray direction
dir = (UE - BS) / norm(UE - BS);

%% Compute incidence and transmission angles
[theta_i, theta_t] = transmissionAngles(dir, wall);

%% Distances
d_geometric = norm(UE - BS);
d_inside_wall = wall.thickness / cos(theta_t);
d_effective = d_geometric + d_inside_wall;

%% Expected hand-calculation values
T_expected = [5, 4];
theta_i_expected = acos(3/sqrt(13));
theta_t_expected = asin((1/sqrt(wall.er)) * sin(theta_i_expected));
d_inside_expected = wall.thickness / cos(theta_t_expected);

%% Print results
fprintf('============================================================\n');
fprintf('SINGLE TRANSMISSION GEOMETRY VALIDATION\n');
fprintf('============================================================\n');

fprintf('BS position                     = [%.3f, %.3f] m\n', BS(1), BS(2));
fprintf('UE position                     = [%.3f, %.3f] m\n', UE(1), UE(2));
fprintf('Wall point A                    = [%.3f, %.3f] m\n', wall.p1(1), wall.p1(2));
fprintf('Wall point B                    = [%.3f, %.3f] m\n', wall.p2(1), wall.p2(2));

fprintf('\nWall geometry:\n');
fprintf('Wall unit vector t              = [%.3f, %.3f]\n', wall.tangent(1), wall.tangent(2));
fprintf('Wall normal vector n            = [%.3f, %.3f]\n', wall.normal(1), wall.normal(2));

fprintf('\nTransmission point:\n');
fprintf('Transmission found?             = %d\n', ok);
fprintf('T simulator                     = [%.3f, %.3f] m\n', Tpoint(1), Tpoint(2));
fprintf('T expected                      = [%.3f, %.3f] m\n', T_expected(1), T_expected(2));
fprintf('tauPath                         = %.3f\n', tauPath);
fprintf('tauWall                         = %.3f\n', tauWall);

fprintf('\nAngles:\n');
fprintf('theta_i simulator               = %.3f deg\n', rad2deg(theta_i));
fprintf('theta_i expected                = %.3f deg\n', rad2deg(theta_i_expected));
fprintf('theta_t simulator               = %.3f deg\n', rad2deg(theta_t));
fprintf('theta_t expected                = %.3f deg\n', rad2deg(theta_t_expected));

fprintf('\nDistances:\n');
fprintf('Geometric BS-UE distance         = %.3f m\n', d_geometric);
fprintf('Distance inside wall simulator   = %.3f m\n', d_inside_wall);
fprintf('Distance inside wall expected    = %.3f m\n', d_inside_expected);
fprintf('Effective distance convention    = %.3f m\n', d_effective);

fprintf('\nErrors:\n');
fprintf('|T - T_expected|                 = %.3e m\n', norm(Tpoint - T_expected));
fprintf('|theta_i error|                  = %.3e deg\n', abs(rad2deg(theta_i - theta_i_expected)));
fprintf('|theta_t error|                  = %.3e deg\n', abs(rad2deg(theta_t - theta_t_expected)));
fprintf('|d_wall error|                   = %.3e m\n', abs(d_inside_wall - d_inside_expected));

fprintf('============================================================\n');

%% Plot geometry
figure('Color','w');
hold on; grid on; axis equal;

% Wall
h_wall = plot([wall.p1(1), wall.p2(1)], [wall.p1(2), wall.p2(2)], ...
    'k-', 'LineWidth', 3);

% BS-UE ray
h_ray = plot([BS(1), UE(1)], [BS(2), UE(2)], ...
    'r-', 'LineWidth', 2);

% Points
h_BS = plot(BS(1), BS(2), 'bp', ...
    'MarkerFaceColor', 'b', 'MarkerSize', 14);

h_UE = plot(UE(1), UE(2), 'ro', ...
    'MarkerFaceColor', 'r', 'MarkerSize', 9);

h_T = plot(Tpoint(1), Tpoint(2), 'kx', ...
    'LineWidth', 2, 'MarkerSize', 10);

% Normal vector at transmission point
normalDir = wall.normal / norm(wall.normal);

if dot(normalDir, BS - Tpoint) < 0
    normalDir = -normalDir;
end

normalScale = 1.5;
h_normal = quiver(Tpoint(1), Tpoint(2), ...
    normalScale*normalDir(1), normalScale*normalDir(2), ...
    0, 'k', 'LineWidth', 1.5, 'MaxHeadSize', 0.8);

% Incidence angle arc
incidentDirAtT = (BS - Tpoint) / norm(BS - Tpoint);
drawAngleArc(Tpoint, normalDir, incidentDirAtT, 0.9, 'k');

bisectorDir = normalDir + incidentDirAtT;
bisectorDir = bisectorDir / norm(bisectorDir);
thetaTextPosition = Tpoint + 1.25 * bisectorDir;

text(thetaTextPosition(1), thetaTextPosition(2), ...
    sprintf('\\theta_i = %.1f^\\circ', rad2deg(theta_i)), ...
    'Color', 'k', ...
    'FontWeight', 'bold', ...
    'BackgroundColor', 'w', ...
    'EdgeColor', 'k');

% Transmission angle label
text(Tpoint(1)+0.35, Tpoint(2)-0.75, ...
    sprintf('\\theta_t = %.1f^\\circ', rad2deg(theta_t)), ...
    'Color', 'k', ...
    'FontWeight', 'bold', ...
    'BackgroundColor', 'w', ...
    'EdgeColor', 'k');

% Labels
text(BS(1)+0.15, BS(2)+0.15, 'BS', ...
    'Color', 'b', 'FontWeight', 'bold');

text(UE(1)+0.15, UE(2)+0.15, 'UE', ...
    'Color', 'r', 'FontWeight', 'bold');

text(Tpoint(1)+0.15, Tpoint(2)+0.15, 'T', ...
    'Color', 'k', 'FontWeight', 'bold');

text(wall.p1(1)+0.15, wall.p1(2)+0.15, 'A', ...
    'Color', 'k', 'FontWeight', 'bold');

text(wall.p2(1)+0.15, wall.p2(2)-0.35, 'B', ...
    'Color', 'k', 'FontWeight', 'bold');

xlabel('x [m]');
ylabel('y [m]');
title('Single transmission validation through one wall');

legend([h_wall, h_ray, h_BS, h_UE, h_T, h_normal], ...
    {'Wall', 'Direct ray BS-UE', 'BS', 'UE', ...
     'Transmission point', 'Wall normal'}, ...
    'Location', 'eastoutside');

xlim([1 9]);
ylim([0 10]);