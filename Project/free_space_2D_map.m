clear; close all; clc;

%% =========================
%  FREE-SPACE 2D POWER MAP
%  One BS, many UE positions
%  =========================

%% Constants
c = 3e8;                  % speed of light [m/s]
f = 26e9;                 % carrier frequency [Hz]
lambda = c/f;             % wavelength [m]

PTX_dBm = 20;             % transmit power [dBm]
PTX_W = dBm2W(PTX_dBm);   % transmit power [W]

% Vertical lossless half-wave dipoles in horizontal propagation plane
GTX = 16/(3*pi);          % linear gain
GRX = 16/(3*pi);          % linear gain

%% Environment definition
%rectangular outdoor area of 200 m x 200 m
x_min = 0; x_max = 200;
y_min = 0; y_max = 200;

cellSize = 0.5;             % local area resolution: cellsize m x cellSize m

x = x_min:cellSize:x_max;
y = y_min:cellSize:y_max;

[X, Y] = meshgrid(x, y);

%% Base station position
BS = [100, 100];          % BS at center of the map [m]

%% Distance from BS to each UE position
D = sqrt((X - BS(1)).^2 + (Y - BS(2)).^2);

% Avoid distance = 0 at the exact BS position
D(D < cellSize) = cellSize;

%% Free-space received power at each grid point
PRX_W = friisFreeSpace(PTX_W, GTX, GRX, lambda, D);
PRX_dBm = W2dBm(PRX_W);

%% Data rate map
bitRate_Mbps = powerToBitRate(PRX_dBm);

%% Coverage map
sensitivity_dBm = -80;
coverageMap = PRX_dBm >= sensitivity_dBm;

%% Estimate coverage area
% Each pixel represents 1 m^2 here
coverageArea_m2 = sum(coverageMap(:)) * cellSize^2;

fprintf('Frequency = %.2f GHz\n', f/1e9);
fprintf('Wavelength = %.4f m\n', lambda);
fprintf('Transmit power = %.1f dBm\n', PTX_dBm);
fprintf('Dipole gain = %.2f linear; = %.2f dB\n', GTX, 10*log10(GTX));
fprintf('Coverage area for PRX >= -80 dBm = %.1f m^2\n', coverageArea_m2);

%% Plot received power map
figure;
imagesc(x, y, PRX_dBm);
set(gca, 'YDir', 'normal');
axis equal tight;
colorbar;
xlabel('x [m]');
ylabel('y [m]');
title('Free-space received power map P_{RX} [dBm]');
hold on;
plot(BS(1), BS(2), 'kp', 'MarkerSize', 14, 'MarkerFaceColor', 'k');
contour(X, Y, PRX_dBm, [-80 -80], 'k', 'LineWidth', 2);
legend('BS', 'Coverage limit -80 dBm');

%% Plot data rate map
figure;
imagesc(x, y, bitRate_Mbps);
set(gca, 'YDir', 'normal');
axis equal tight;
colorbar;
xlabel('x [m]');
ylabel('y [m]');
title('Free-space data rate map [Mb/s]');
hold on;
plot(BS(1), BS(2), 'kp', 'MarkerSize', 14, 'MarkerFaceColor', 'k');

%% Plot binary coverage map
figure;
imagesc(x, y, coverageMap);
set(gca, 'YDir', 'normal');
axis equal tight;
colorbar;
xlabel('x [m]');
ylabel('y [m]');
title('Free-space coverage map: 1 = covered, 0 = not covered');
hold on;
plot(BS(1), BS(2), 'kp', 'MarkerSize', 14, 'MarkerFaceColor', 'k');

%% Extract path loss model from the map
% Path loss [dB]= PTX[dBm] - PRX[dBm]
pathLoss_dB = PTX_dBm - PRX_dBm;

% Use all points except the BS point
valid = D(:) >= cellSize;

d_vector = D(valid);
PL_vector = pathLoss_dB(valid);

% Fit path loss law:
% PL(d) = PL(d0) + 10*n*log10(d/d0)
% choose d0 = 1 m
d0 = 1;
Xfit = log10(d_vector/d0);
Yfit = PL_vector;

p = polyfit(Xfit, Yfit, 1);

slope = p(1);
intercept = p(2);

n_estimated = slope/10;
PL_d0_estimated = intercept;

fprintf('\nEstimated path loss model from the 2D map:\n');
fprintf('PL_{Estimated}(d) = %.2f + 10*(%.2f)*log10(d/%.1f)\n', ...
    PL_d0_estimated, n_estimated, d0);

fprintf('\n Theoritical path loss mode in free space:\n')
fprintf('PL_{Theoritical}(d) =%.2f + 10*(%.2f)*log10(d)\n', ...
    -10*log10(GTX)-10*log10(GRX) +20*log10(f)-147.5,2)

%% Plot fitted path loss model
figure;
scatter(d_vector, PL_vector, 10, 'filled');
hold on;

d_fit = linspace(min(d_vector), max(d_vector), 500);
PL_fit = PL_d0_estimated + 10*n_estimated*log10(d_fit/d0);

plot(d_fit, PL_fit, 'LineWidth', 2);
grid on;
xlabel('Distance d [m]');
ylabel('Path loss [dB]');
title('Path loss extracted from free-space 2D map');
legend('Map points', 'Fitted path loss law');

%% =========================
%  LOCAL FUNCTIONS
%  =========================

function PRX_W = friisFreeSpace(PTX_W, GTX, GRX, lambda, d)
    PRX_W = PTX_W .* GTX .* GRX .* (lambda ./ (4*pi*d)).^2;
end

function P_W = dBm2W(P_dBm)
    P_W = 1e-3 .* 10.^(P_dBm/10);
end

function P_dBm = W2dBm(P_W)
    P_dBm = 10*log10(P_W/1e-3);
end

function R_Mbps = powerToBitRate(PRX_dBm)
    R_Mbps = zeros(size(PRX_dBm));

    idx_mid = PRX_dBm >= -80 & PRX_dBm < -60;
    idx_high = PRX_dBm >= -60;

    log10_R_bps = 8 + (PRX_dBm(idx_mid) + 80)/20;

    R_Mbps(idx_mid) = 10.^log10_R_bps / 1e6;
    R_Mbps(idx_high) = 1000;
end