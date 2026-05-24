clear; close all; clc;

%% =========================
% 1D FREE-SPACE VALIDATION
%  Direct LOS path only
%  =========================

%% Constants
c = 3e8;                 % speed of light [m/s]
f = 26e9;                % carrier frequency [Hz]
lambda = c/f;            % wavelength [m]

PTX_dBm = 20;            % transmit power [dBm]
PTX_W = dBm2W(PTX_dBm);  % transmit power [W]

% Lossless vertical half-wave dipole gain in horizontal plane
GTX = 16/(3*pi);         % linear gain
GRX = 16/(3*pi);         % linear gain

GTX_dB = 10*log10(GTX);
GRX_dB = 10*log10(GRX);

%% Distance vector
d = linspace(1, 200, 1000);   % BS-UE distance [m]

%% Friis free-space received power
PRX_W = friisFreeSpace(PTX_W, GTX, GRX, lambda, d);
PRX_dBm = W2dBm(PRX_W);

%% Path loss
inv_pathLoss_dB = -PTX_dBm + PRX_dBm;  % inverse of path loss (1/L)

%% Bit rate from received power
bitRate_Mbps = powerToBitRate(PRX_dBm);

%% Coverage area in 1D
coverageThreshold_dBm = -80;
covered = PRX_dBm >= coverageThreshold_dBm;

d_coverage = max(d(covered));

fprintf('Frequency = %.2f GHz\n', f/1e9);
fprintf('Wavelength = %.4f m\n', lambda);
fprintf('Dipole gain = %.2f linear; = %.2f dB\n', GTX, GTX_dB);
fprintf('Coverage distance for PRX >= -80 dBm: %.2f m\n', d_coverage);

%% Reference values for validation
d_test = [1 10 100];
PRX_test_dBm = W2dBm(friisFreeSpace(PTX_W, GTX, GRX, lambda, d_test));

disp(' ');
disp('Free-space validation points:');
disp(table(d_test.', PRX_test_dBm.', ...
    'VariableNames', {'Distance_m', 'PRX_dBm'}));

%% Plot received power
figure;
plot(d, PRX_dBm, 'LineWidth', 1.5);
grid on;
xlabel('Distance d [m]');
ylabel('P_{RX} [dBm]');
title('Free-space received power using Friis formula');
yline(-80, '--', 'Sensitivity = -80 dBm');
yline(-60, '--', '1 Gb/s cap threshold');

%% Plot path loss
figure;
semilogx(d, inv_pathLoss_dB, 'LineWidth', 1.5);
grid on;
xlabel('Distance d [m]');
ylabel('P_{RX}/P_{TX} [dB]: Inverse Path loss ');
title('Free-space path loss');

%% Plot bit rate
figure;
plot(d, bitRate_Mbps, 'LineWidth', 1.5);
grid on;
xlabel('Distance d [m]');
ylabel('Bit rate [Mb/s]');
title('Bit rate deduced from received power');

%% Simple 2D ray drawing
BS = [0, 0];
UE = [50, 30];

figure;
plot([BS(1), UE(1)], [BS(2), UE(2)], 'LineWidth', 2);
hold on;
plot(BS(1), BS(2), 'o', 'MarkerSize', 8, 'LineWidth', 2);
plot(UE(1), UE(2), 'x', 'MarkerSize', 8, 'LineWidth', 2);
grid on; axis equal;
xlabel('x [m]');
ylabel('y [m]');
title('Free-space direct ray between BS and UE');
legend('LOS ray', 'BS', 'UE');

d_BS_UE = norm(UE - BS);
PRX_BS_UE_dBm = W2dBm(friisFreeSpace(PTX_W, GTX, GRX, lambda, d_BS_UE));

fprintf('\nFor UE at (%.1f, %.1f) m:\n', UE(1), UE(2));
fprintf('Distance BS-UE = %.2f m\n', d_BS_UE);
fprintf('Received power = %.2f dBm\n', PRX_BS_UE_dBm);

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
    % Project rule:
    % -80 dBm -> 100 Mb/s
    % -60 dBm -> 1000 Mb/s
    % Below -80 dBm: no communication
    % Above -60 dBm: capped at 1 Gb/s

    R_Mbps = zeros(size(PRX_dBm));

    idx_mid = PRX_dBm >= -80 & PRX_dBm < -60;
    idx_high = PRX_dBm >= -60;

    % Linear relation in log scale:
    % log10(R) = 8 at -80 dBm
    % log10(R) = 9 at -60 dBm
    log10_R_bps = 8 + (PRX_dBm(idx_mid) + 80)/20;

    R_Mbps(idx_mid) = 10.^log10_R_bps / 1e6;
    R_Mbps(idx_high) = 1000;
end