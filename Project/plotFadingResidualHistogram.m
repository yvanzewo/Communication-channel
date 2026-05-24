function plotFadingResidualHistogram(pathLossModel)
    % Plot histogram of fading residuals and overlay Gaussian PDF.
    %
    % If the residuals are Gaussian in dB, the histogram should look close
    % to the fitted normal density.

    X_sigma = pathLossModel.fadingResidual_dB;
    X_sigma = X_sigma(isfinite(X_sigma));

    mu = mean(X_sigma);
    sigma = std(X_sigma);

    nBins = max(8, round(sqrt(numel(X_sigma))));

    x_pdf = linspace(min(X_sigma), max(X_sigma), 400);
    gaussian_pdf = (1/(sigma*sqrt(2*pi))) * ...
        exp(-0.5*((x_pdf - mu)/sigma).^2);

    figure('Color', 'w');
    hold on; grid on;

    histogram(X_sigma, nBins, 'Normalization', 'pdf');

    plot(x_pdf, gaussian_pdf, 'k-', 'LineWidth', 2.5);

    xlabel('X_\sigma = L_{raw} - L_{fit} [dB]');
    ylabel('Probability density');
    title('Distribution of fading / shadowing residuals');

    legend('Residual histogram', ...
           'Gaussian fit', ...
           'Location', 'best');

    txt = sprintf('\\mu = %.2f dB\n\\sigma = %.2f dB', ...
        pathLossModel.mu_fading_dB, ...
        pathLossModel.sigma_fading_dB);

    text(min(X_sigma)+0.05*(max(X_sigma)-min(X_sigma)), ...
         max(gaussian_pdf)*0.75, ...
         txt, ...
         'BackgroundColor', 'w', ...
         'EdgeColor', 'k', ...
         'FontSize', 10);
end