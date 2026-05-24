function plotPRXRegression(pathLossModel, d0)
    % Plot <PRX>[dBm] versus log10(d/d0)
    % and the extracted large-scale regression <<PRX>>.

    x = pathLossModel.x;
    PRX = pathLossModel.PRX_vector_dBm;
    PRX_fit = pathLossModel.PRX_fit_dBm;

    figure('Color', 'w');
    hold on; grid on;

    scatter(x, PRX, 18, 'filled');

    [x_sorted, idx] = sort(x);
    plot(x_sorted, PRX_fit(idx), 'k-', 'LineWidth', 2);

    xlabel('log_{10}(d/d_0)');
    ylabel('<P_{RX}> [dBm]');
    title('<P_{RX}> versus log-distance and extracted <<P_{RX}>>');

    legend('<P_{RX}> map data', 'Linear regression <<P_{RX}>>', ...
        'Location', 'southwest');

    txt = sprintf('<<P_{RX}>>(d) = %.2f - 10(%.2f)log_{10}(d/%.1f)\n\\sigma = %.2f dB', ...
        pathLossModel.PRX_d0_fit_dBm, ...
        pathLossModel.n_estimated, ...
        d0, ...
        pathLossModel.sigma_PRX_dB);

    text(0.05, max(PRX)-5, txt, ...
        'BackgroundColor', 'w', ...
        'EdgeColor', 'k', ...
        'FontSize', 10);
end