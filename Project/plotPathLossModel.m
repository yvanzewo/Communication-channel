function plotPathLossModel(pathLossModel, d0)
    % Plot extracted path loss model:
    %
    % L(d)[dB] = L(d0)[dB] + 10*n*log10(d/d0)

    x = pathLossModel.x;
    L_raw = pathLossModel.L_raw_dB;
    L_fit = pathLossModel.L_fit_dB;

    figure('Color', 'w');
    hold on; grid on;

    scatter(x, L_raw, 18, 'filled');

    [x_sorted, idx] = sort(x);
    plot(x_sorted, L_fit(idx), 'r-', 'LineWidth', 2.5);

    xlabel('log_{10}(d/d_0)');
    ylabel('Path loss L(d) [dB]');
    title('Extracted path loss canonical model');

    legend('Raw loss data', 'Extracted path loss model', ...
        'Location', 'northwest');

    txt = sprintf('L(d) = %.2f + 10(%.2f)log_{10}(d/%.1f)\n\\sigma = %.2f dB', ...
        pathLossModel.L_d0_fit_dB, ...
        pathLossModel.n_estimated, ...
        d0, ...
        pathLossModel.sigma_L_dB);

    text(0.05, min(L_raw)+5, txt, ...
        'BackgroundColor', 'w', ...
        'EdgeColor', 'k', ...
        'FontSize', 10);
end