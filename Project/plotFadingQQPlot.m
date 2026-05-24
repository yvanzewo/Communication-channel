function plotFadingQQPlot(pathLossModel)
    % Q-Q plot of fading residuals against a Gaussian distribution.
    %
    % If residuals are Gaussian, points should be close to the y = x line.

    X_sigma = pathLossModel.fadingResidual_dB;
    X_sigma = X_sigma(isfinite(X_sigma));

    mu = mean(X_sigma);
    sigma = std(X_sigma);

    X_sorted = sort(X_sigma(:));
    N = numel(X_sorted);

    p = ((1:N)' - 0.5) / N;

    % Theoretical Gaussian quantiles using inverse error function
    gaussian_quantiles = mu + sigma * sqrt(2) * erfinv(2*p - 1);

    figure('Color', 'w');
    hold on; grid on; axis equal;

    plot(gaussian_quantiles, X_sorted, 'o', 'MarkerSize', 5);

    minVal = min([gaussian_quantiles; X_sorted]);
    maxVal = max([gaussian_quantiles; X_sorted]);

    plot([minVal maxVal], [minVal maxVal], 'k-', 'LineWidth', 2);

    xlabel('Theoretical Gaussian quantiles [dB]');
    ylabel('Empirical residual quantiles [dB]');
    title('Q-Q plot of fading / shadowing residuals');

    legend('Residual quantiles', ...
           'Gaussian reference line', ...
           'Location', 'best');
end