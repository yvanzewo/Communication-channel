% ELEC-H415 Communication Channels - Ray-Tracing Simulator
% Step 1: Free-Space Baseline Validation

clear; clc; close all;

%% 1. Initialization and System Parameters
f = 26e9;           % Operating frequency: 26 GHz
c = 3e8;            % Speed of light in m/s
lambda = c / f;     % Wavelength
P_tx_dBm = 20;      % Transmit power in dBm
P_tx = (10^(P_tx_dBm / 10)) * 1e-3; % Transmit power in Watts

% Antenna gains (Lossless half-wave dipole in the horizontal plane, theta = 90 deg)
G_tx = 16 / (3 * pi); 
G_rx = 16 / (3 * pi); 

%% 2. Environment Grid (Local areas of ~1 sqm)
% Let's define a 100m x 100m area around the BS
x_min = -500; x_max = 500;
y_min = -500; y_max = 500;
resolution = 1; % 1 meter step creates 1 sqm local areas

[X, Y] = meshgrid(x_min:resolution:x_max, y_min:resolution:y_max);

% BS Location (Center of the grid)
x_bs = 0; 
y_bs = 0;

%% 3. Determine Propagation Paths & Calculate <P_RX>
% Determine the distance of the direct path for each local area
d = sqrt((X - x_bs).^2 + (Y - y_bs).^2);

% Avoid division by zero at the exact BS location
d(d == 0) = eps; 

% Free Space Path Loss (Friis Formula)
P_rx_watts = P_tx * G_tx * G_rx .* (lambda ./ (4 * pi * d)).^2;

% Convert power to dBm
P_rx_dBm = 10 * log10(P_rx_watts / 1e-3);

%% 4. Plot the Average Received Power Map
figure('Name', 'Power Map');
imagesc(x_min:x_max, y_min:y_max, P_rx_dBm);
set(gca, 'YDir', 'normal'); % Set Y-axis to point upwards
colorbar;
title('Average Received Power <P_{RX}> [dBm] (Free Space)');
xlabel('X [m]'); ylabel('Y [m]');
hold on;
plot(x_bs, y_bs, 'r^', 'MarkerFaceColor', 'r', 'MarkerSize', 8);
legend('Base Station (BS)');

%% 5. Deduce the Coverage Area
% Assuming an arbitrary UE sensitivity threshold for now (e.g., -75 dBm)
sensitivity_dBm = -75; 
coverage_map = P_rx_dBm >= sensitivity_dBm;

figure('Name', 'Coverage Area');
imagesc(x_min:x_max, y_min:y_max, coverage_map);
set(gca, 'YDir', 'normal');
colormap(flipud(gray)); % White for coverage, Black for out of bounds
title(['BS Coverage Area (Sensitivity = ', num2str(sensitivity_dBm), ' dBm)']);
xlabel('X [m]'); ylabel('Y [m]');
hold on;
plot(x_bs, y_bs, 'r^', 'MarkerFaceColor', 'r', 'MarkerSize', 8);

%% 6. Deduce the Path Loss Model
% Flatten arrays to fit the canonical model: P_rx(d) = P_rx(d0) - 10*n*log10(d)
d_flat = d(:);
P_rx_flat = P_rx_dBm(:);

% Filter out distances < 1m to avoid near-field anomalies in the log fit
valid_idx = d_flat >= 1;
d_valid = d_flat(valid_idx);
P_rx_valid = P_rx_flat(valid_idx);

% Create linear regression matrix: y = A*x + B -> P_rx = -10*n*log10(d) + P0
% We want to find [P0; n]
X_fit = [ones(length(d_valid), 1), -10 * log10(d_valid)];
coeffs = X_fit \ P_rx_valid; % Least squares solution

P_rx_d0 = coeffs(1);
n_estimated = coeffs(2);

% Plot empirical data against the fitted model
figure('Name', 'Path Loss Model Fit');
semilogx(d_valid, P_rx_valid, 'b.', 'MarkerSize', 2);
hold on;
d_fit_plot = logspace(0, log10(max(d_valid)), 100);
P_fit_plot = P_rx_d0 - 10 * n_estimated * log10(d_fit_plot);
semilogx(d_fit_plot, P_fit_plot, 'r-', 'LineWidth', 2);
title(['Path Loss Model Extraction: n \approx ', num2str(n_estimated, '%.2f')]);
xlabel('Distance d [m] (Log Scale)'); 
ylabel('<P_{RX}> [dBm]');
legend('Simulated Data', 'Canonical Model Fit');
grid on;