function [pathFields, PRX_avg_W, PRX_avg_dBm] = computeReceivedPowerFromPaths(paths, env, scenario, params)
    % Compute the electric field En for every valid path.
    % Then compute:
    % <PRX> = 1/(8*RaRX) * sum_n | h_e_RX * En |^2
    % Assumption:
    % E and h_e have the same direction, along z.

    pathFields = struct('pathId', {}, 'E_z', {}, 'E_abs', {}, ...
                        'reflectionProduct', {}, 'transmissionProduct', {}, ...
                        'd_geometric', {}, 'd_inside_walls', {}, 'd_n', {}, ...
                        'PRX_contribution_W', {}, 'PRX_contribution_dBm', {});

    if isempty(paths)
        PRX_avg_W = 0;
        PRX_avg_dBm = -Inf;
        return;
    end

    PRX_contributions_W = zeros(1, numel(paths));

    for k = 1:numel(paths)
        fieldData = computeElectricFieldForPath(paths(k), env, scenario, params);

        % Since E and h_e_RX are along the same z-direction:
        % |h_e . E|^2 = |h_e * E_z|^2
        PRX_k_W = (abs(params.heRX * fieldData.E_z)^2) / (8*params.RaRX);

        fieldData.PRX_contribution_W = PRX_k_W;
        fieldData.PRX_contribution_dBm = W2dBm(PRX_k_W);

        pathFields(k) = fieldData; 
        PRX_contributions_W(k) = PRX_k_W;
    end

    % Average received power according to the course formula:
    % sum of the power carried by all MPCs
    PRX_avg_W = sum(PRX_contributions_W);
    PRX_avg_dBm = W2dBm(PRX_avg_W);
end