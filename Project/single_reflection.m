clear; close all; clc;

%% ============================================================
%  SINGLE REFLECTION VALIDATION USING IMAGE METHOD
%  Direct path + one reflected path on one finite wall
%  ============================================================

%% Constants
c = 3e8;                  % speed of light [m/s]
f = 26e9;                 % carrier frequency [Hz]
lambda = c/f;             % wavelength [m]
beta = 2*pi/lambda;       % phase constant [rad/m]

PTX_dBm = 20;             % transmit power [dBm]
PTX_W = dBm2W(PTX_dBm);   % transmit power [W]

% Vertical lossless half-wave dipoles in horizontal propagation plane
GTX = 16/(3*pi);          % linear gain
GRX = 16/(3*pi);          % linear gain

% Material relative permittivity
er = 4;

%% ============================================================
%  Geometry: change these values to test different scenarios
%  ============================================================

BS = [40, 130];            % base station position [x, y] in meters
UE = [190, 60];           % user equipment position [x, y] in meters

% Reflecting wall, defined by two points
% Case: horizontal ground-like reflecting surface
wall.P1 = [0, 0];
wall.P2 = [200, 0];


%% Direct path
d1 = norm(UE - BS);

directComplex = exp(-1j*beta*d1)/d1;

%% Reflected path using image method
[reflectionPoint, BS_image, isPhysical] = imageReflectionPoint(BS, UE, wall.P1, wall.P2);

if isPhysical
    d_BS_to_R = norm(reflectionPoint - BS);
    d_R_to_UE = norm(UE - reflectionPoint);
    d2 = d_BS_to_R + d_R_to_UE;

    theta_i = incidenceAngle(BS, reflectionPoint, wall.P1, wall.P2);
    Gamma_perp = reflectionCoeffPerp(theta_i, er);

    reflectedComplex = Gamma_perp * exp(-1j*beta*d2)/d2;
else
    d2 = NaN;
    theta_i = NaN;
    Gamma_perp = NaN;
    reflectedComplex = 0;
end

%% Received powers
PRX_direct_W = PTX_W * GTX * GRX * (lambda/(4*pi))^2 * abs(directComplex)^2;

PRX_total_W = PTX_W * GTX * GRX * (lambda/(4*pi))^2 * ...
    abs(directComplex + reflectedComplex)^2;

PRX_direct_dBm = W2dBm(PRX_direct_W);
PRX_total_dBm = W2dBm(PRX_total_W);

%% Print results
fprintf('===== Single reflection validation =====\n');
fprintf('Frequency = %.2f GHz\n', f/1e9);
fprintf('Wavelength = %.4f m\n', lambda);
fprintf('BS position = [%.2f, %.2f] m\n', BS(1), BS(2));
fprintf('UE position = [%.2f, %.2f] m\n', UE(1), UE(2));

fprintf('\nDirect path:\n');
fprintf('d1 = %.3f m\n', d1);
fprintf('PRX direct only = %.2f dBm\n', PRX_direct_dBm);

fprintf('\nReflected path:\n');
if isPhysical
    fprintf('Reflection point = [%.3f, %.3f] m\n', reflectionPoint(1), reflectionPoint(2));
    fprintf('Image BS = [%.3f, %.3f] m\n', BS_image(1), BS_image(2));
    fprintf('d2 = %.3f m\n', d2);
    fprintf('theta_i = %.2f degrees\n', rad2deg(theta_i));
    fprintf('Gamma_perp = %.4f\n', Gamma_perp);
    fprintf('PRX total = %.2f dBm\n', PRX_total_dBm);
else
    fprintf('No physical reflected path on this finite wall.\n');
    fprintf('PRX total = PRX direct only = %.2f dBm\n', PRX_total_dBm);
end

fprintf('\nDifference due to reflection = %.2f dB\n', PRX_total_dBm - PRX_direct_dBm);

%% Plot geometry and ray paths
figure;
hold on; grid on; axis equal;

% Plot wall
plot([wall.P1(1), wall.P2(1)], [wall.P1(2), wall.P2(2)], ...
    'k-', 'LineWidth', 3);

% Plot BS and UE
plot(BS(1), BS(2), 'kp', 'MarkerSize', 14, 'MarkerFaceColor', 'k');
plot(UE(1), UE(2), 'ro', 'MarkerSize', 9, 'LineWidth', 2);

% Plot direct ray
plot([BS(1), UE(1)], [BS(2), UE(2)], ...
    'b--', 'LineWidth', 1.5);

% Plot reflected ray if physical
if isPhysical
    plot(BS_image(1), BS_image(2), 'gx', 'MarkerSize', 10, 'LineWidth', 2);

    plot([BS(1), reflectionPoint(1)], [BS(2), reflectionPoint(2)], ...
        'm-', 'LineWidth', 2);

    plot([reflectionPoint(1), UE(1)], [reflectionPoint(2), UE(2)], ...
        'm-', 'LineWidth', 2);

    plot(reflectionPoint(1), reflectionPoint(2), 'mo', ...
        'MarkerSize', 8, 'MarkerFaceColor', 'm');

    legend('Reflecting wall', 'BS', 'UE', 'Direct ray', ...
        'Image BS', 'Reflected ray', 'Reflection point');
else
    legend('Reflecting wall', 'BS', 'UE', 'Direct ray');
end

xlabel('x [m]');
ylabel('y [m]');
title('Single reflection validation using image method');

%% ============================================================
%  LOCAL FUNCTIONS
%  ============================================================

function P_W = dBm2W(P_dBm)
    P_W = 1e-3 .* 10.^(P_dBm/10);
end

function P_dBm = W2dBm(P_W)
    P_dBm = 10*log10(P_W/1e-3);
end

function [R, P_image, isPhysical] = imageReflectionPoint(P, Q, A, B)
    % P = transmitter point, here BS
    % Q = receiver point, here UE
    % A, B = two points defining the finite reflecting wall
    %
    % Step 1: reflect P across the infinite line AB to get P_image.
    % Step 2: draw line from P_image to Q.
    % Step 3: intersection with wall line gives reflection point R.
    % Step 4: verify R lies on the finite wall segment.

    wallVector = B - A;
    wallUnit = wallVector / norm(wallVector);

    % Projection of AP on the wall
    AP = P - A;
    projection = A + dot(AP, wallUnit) * wallUnit;

    % Image of P across the wall line
    P_image = 2*projection - P;

    % Intersection between line P_image -> Q and wall A -> B
    [R, isIntersecting, t_wall, ~] = lineIntersection(A, B, P_image, Q);

    % Physical reflection exists only if intersection lies on finite wall segment
    isPhysical = isIntersecting && t_wall >= 0 && t_wall <= 1;
end

function [P_intersect, isIntersecting, t, u] = lineIntersection(A, B, C, D)
    % Line 1: A + t(B-A)
    % Line 2: C + u(D-C)

    v1 = B - A;
    v2 = D - C;

    M = [v1(:), -v2(:)]; % matrix of 2*2
    rhs = (C - A).';

    if abs(det(M)) < 1e-12 % check if the two line are parrallel 
        P_intersect = [NaN, NaN];
        isIntersecting = false;
        t = NaN;
        u = NaN;
        return;
    end

    sol = M \ rhs; % back slash using to perform inv(M)
    t = sol(1);
    u = sol(2);

    P_intersect = A + t*v1;
    isIntersecting = true;
end

function theta_i = incidenceAngle(P, R, A, B)
    % Incidence angle measured from the normal to the wall.
    % P = BS, R = reflection point, A-B = wall.

    incidentDirection = (R - P) / norm(R - P); % unit vector

    wallVector = B - A;
    wallUnit = wallVector / norm(wallVector);

    % A normal vector to the wall
    normal1 = [-wallUnit(2), wallUnit(1)];

    % We use abs because either normal direction gives the same incidence angle
    cosTheta = abs(dot(incidentDirection, normal1));

    % Numerical protection
    cosTheta = min(max(cosTheta, 0), 1);

    theta_i = acos(cosTheta);
end

function Gamma = reflectionCoeffPerp(theta_i, er)
    % Perpendicular-polarization Fresnel reflection coefficient
    % Medium 1 = air, medium 2 = dielectric with relative permittivity er

    Gamma = (cos(theta_i) - sqrt(er - sin(theta_i).^2)) ./ ...
            (cos(theta_i) + sqrt(er - sin(theta_i).^2));
end