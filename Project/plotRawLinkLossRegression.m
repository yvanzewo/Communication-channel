function plotRawLinkLossRegression(pathLossModel, d0)
    % Plot raw link loss data:
    %
    % L_raw(d)[dB] = PTX[dBm] - <PRX>(d)[dBm]
    %
    % against log10(d/d0), with the linear regression.

    x = pathLossModel.x;
    L_raw = pathLossModel.L_raw_dB;
    L_fit = pathLossModel.L_fit_dB;

    figure('Color', 'w');
    hold on; grid on;

    scatter(x, L_raw, 18, 'filled');

    [x_sorted, idx] = sort(x);
    plot(x_sorted, L_fit(idx), 'k-', 'LineWidth', 2);

    xlabel('log_{10}(d/d_0)');
    ylabel('L_{raw} = P_{TX} - <P_{RX}> [dB]');
    title('extraction of pathloss');

    legend('P_{TX} - <P_{RX}> map data', 'PathLoss: L(d)', ...
        'Location', 'northwest');

    txt = sprintf('Regression: L(d) = %.2f + 10(%.2f)log_{10}(d/%.1f)\n\\sigma = %.2f dB', ...
        pathLossModel.L_d0_fit_dB, ...
        pathLossModel.n_estimated, ...
        d0, ...
        pathLossModel.sigma_L_dB);

    text(0.05, min(L_raw)+15, txt, ...
        'BackgroundColor', 'w', ...
        'EdgeColor', 'k', ...
        'FontSize', 10);
end