function plotFadingResidualVsDistance(pathLossModel, d0)
    % Plot the fading/shadowing residual around the path loss model.
    %
    % X_sigma(d) = L_raw(d) - L_fit(d)
    %
    % Positive residual: more loss than predicted.
    % Negative residual: less loss than predicted.

    x = pathLossModel.x;
    X_sigma = pathLossModel.fadingResidual_dB;

    mu = pathLossModel.mu_fading_dB;
    sigma = pathLossModel.sigma_fading_dB;

    figure('Color', 'w');
    hold on; grid on;

    plot(x, X_sigma, '.', 'MarkerSize', 10);

    yline(mu, 'k-', 'LineWidth', 2);
    yline(mu + sigma, 'k--', 'LineWidth', 1.5);
    yline(mu - sigma, 'k--', 'LineWidth', 1.5);

    xlabel(sprintf('log_{10}(d/d_0), d_0 = %.1f m', d0));
    ylabel('X_\sigma = L_{raw} - L_{fit} [dB]');
    title('Fading / shadowing residual around the path loss model');

    legend('Residual map data', ...
           '\mu', ...
           '\mu \pm \sigma', ...
           'Location', 'best');

    txt = sprintf('\\mu = %.2f dB\n\\sigma = %.2f dB', mu, sigma);

    text(min(x)+0.05*(max(x)-min(x)), ...
         min(X_sigma)+0.85*(max(X_sigma)-min(X_sigma)), ...
         txt, ...
         'BackgroundColor', 'w', ...
         'EdgeColor', 'k', ...
         'FontSize', 10);
end