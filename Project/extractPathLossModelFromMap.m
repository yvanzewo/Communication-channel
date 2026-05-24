function pathLossModel = extractPathLossModelFromMap(mapData, scenario, params, d0)
    % Extract the large-scale path loss model from the simulated <PRX> map.
    % We use:
    % x = log10(d/d0)
    % First, we fit:
    % <<PRX>>(d)[dBm] = <<PRX>>(d0)[dBm] - 10*n*log10(d/d0)
    % Then we deduce:
    % L(d)[dB] = L(d0)[dB] + 10*n*log10(d/d0)
    % where:
    % L(d)[dB] = PTX[dBm] - <<PRX>>(d)[dBm]

    %% Build coordinate matrix of all UE local-area centers
    [Xc, Yc] = meshgrid(mapData.xCenters, mapData.yCenters);

    %% Distance from BS to each local-area center
    D = sqrt((Xc - scenario.BS(1)).^2 + (Yc - scenario.BS(2)).^2);

    %% Extract received power values
    PRX_dBm = mapData.PRX_avg_dBm; % <PRX> [dBm]

    %% Valid points for regression
    % We remove:
    % - NaN values
    % - infinite values
    % - points closer than d0
    valid = isfinite(PRX_dBm) & ~isnan(PRX_dBm) & D >= d0;

    d_vector = D(valid);
    PRX_vector_dBm = PRX_dBm(valid);

    %% Log-distance variable
    x = log10(d_vector/d0);

    %% ------------------------------------------------------------
    %  Regression of <PRX>[dBm] versus log10(d/d0)
    %% ------------------------------------------------------------
    % Model:
    % <<PRX>>(d)[dBm] = a_PRX + b_PRX*log10(d/d0)
    % But physically:
    % <<PRX>>(d)[dBm] = <<PRX>>(d0)[dBm] - 10*n*log10(d/d0)
    % So:
    % b_PRX = -10*n

    p_PRX = polyfit(x, PRX_vector_dBm, 1);

    b_PRX = p_PRX(1);
    a_PRX = p_PRX(2);

    PRX_fit_dBm = polyval(p_PRX, x);

    n_estimated = -b_PRX/10;

    %% Standard deviation around the PRX regression
    residual_PRX_dB = PRX_vector_dBm - PRX_fit_dBm;
    sigma_PRX_dB = std(residual_PRX_dB);

    %% ------------------------------------------------------------
    %  Raw link loss scatter:
    %  L_raw(d)[dB] = PTX[dBm] - <PRX>(d)[dBm]
    %% ------------------------------------------------------------

    L_raw_dB = params.PTX_dBm - PRX_vector_dBm;

    %% Regression of raw loss scatter
    % Model:
    % L(d)[dB] = L(d0)[dB] + 10*n*log10(d/d0)

    p_L = polyfit(x, L_raw_dB, 1);

    b_L = p_L(1);
    a_L = p_L(2);

    L_fit_dB = polyval(p_L, x);

    %% The slope should satisfy b_L = 10*n
    n_from_L = b_L/10;

    %% Standard deviation around the path loss regression
    residual_L_dB = L_raw_dB - L_fit_dB;
    sigma_L_dB = std(residual_L_dB);


    %% ------------------------------------------------------------
%  Fading / shadowing variability around path loss
%% ------------------------------------------------------------
% X_sigma(d) = L_raw(d) - L_fit(d)
% If the log-distance model is appropriate, X_sigma is often modeled
% as a zero-mean Gaussian variable in dB:
%
% X_sigma ~ N(0, sigma^2)
%
% A positive residual means more loss than predicted by the model.
% A negative residual means less loss than predicted by the model.

fadingResidual_dB = residual_L_dB;

mu_fading_dB = mean(fadingResidual_dB);
sigma_fading_dB = std(fadingResidual_dB);

% Standardized residuals
z_fading = (fadingResidual_dB - mu_fading_dB)/sigma_fading_dB;


    %% Store results
    pathLossModel.d0 = d0;
    pathLossModel.d_vector = d_vector;
    pathLossModel.x = x;

    pathLossModel.PRX_vector_dBm = PRX_vector_dBm;
    pathLossModel.PRX_fit_dBm = PRX_fit_dBm;
    pathLossModel.PRX_d0_fit_dBm = a_PRX;

    pathLossModel.L_raw_dB = L_raw_dB;
    pathLossModel.L_fit_dB = L_fit_dB;
    pathLossModel.L_d0_fit_dB = a_L;

    pathLossModel.n_estimated = n_estimated;
    pathLossModel.n_from_L = n_from_L;

    pathLossModel.sigma_PRX_dB = sigma_PRX_dB;
    pathLossModel.sigma_L_dB = sigma_L_dB;

    pathLossModel.p_PRX = p_PRX;
    pathLossModel.p_L = p_L;

    pathLossModel.nPoints = numel(d_vector);

    pathLossModel.residual_PRX_dB = residual_PRX_dB;
    pathLossModel.residual_L_dB = residual_L_dB;
    
    pathLossModel.fadingResidual_dB = fadingResidual_dB;
    pathLossModel.mu_fading_dB = mu_fading_dB;
    pathLossModel.sigma_fading_dB = sigma_fading_dB;
    pathLossModel.z_fading = z_fading;
    
end