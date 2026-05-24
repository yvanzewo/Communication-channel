function fieldData = computeElectricFieldForPath(path, env, scenario, params)
    % Compute the electric field contribution En of one ray path.
    % Formula:
    % En = Gamma1*Gamma2*... * T1*T2*... * E0 * exp(-j*beta*d_n)/d_n
    % where:
    % |E0| = sqrt(60*EIRP)
    % d_n includes:
    % - the geometric ray length between BS, reflections, and UE
    % - the distance travelled inside walls during transmissions
    % For each transmitted wall:
    % d_inside_wall = thickness/cos(theta_t)

    reflectionProduct = 1;
    transmissionProduct = 1;

    %% Reflection coefficient product
    for r = 1:numel(path.reflections)
        wallId = path.reflections(r).wallId;
        wall = env.walls(wallId);

        theta_i = path.reflections(r).theta_i;

        [Gamma_m, ~, ~, ~] = slabReflectionTransmission(theta_i, wall, params);

        reflectionProduct = reflectionProduct * Gamma_m;
    end

    %% Transmission coefficient product and wall internal distance
    d_inside_walls = 0;

    for t = 1:numel(path.transmissions)
        wallId = path.transmissions(t).wallId;
        wall = env.walls(wallId);

        theta_i = path.transmissions(t).theta_i;
        theta_t = path.transmissions(t).theta_t;

        [~, T_m, ~, ~] = slabReflectionTransmission(theta_i, wall, params);

        transmissionProduct = transmissionProduct * T_m;

        % Distance travelled inside the wall
        % This is required by the project modelling assumption.
        d_wall = wall.thickness / cos(theta_t);
        d_inside_walls = d_inside_walls + d_wall;
    end

    %% Total distance used in the phase and spreading factor
    d_geometric = path.totalLength;
    d_n = d_geometric + d_inside_walls;

    %% Electric field
    E_z = reflectionProduct * transmissionProduct * ...
          params.E0_abs * exp(-1j*params.beta*d_n) / d_n;

    %% Store all useful data
    fieldData.pathId = path.id;
    fieldData.E_z = E_z;
    fieldData.E_abs = abs(E_z);
    fieldData.reflectionProduct = reflectionProduct;
    fieldData.transmissionProduct = transmissionProduct;
    fieldData.d_geometric = d_geometric;
    fieldData.d_inside_walls = d_inside_walls;
    fieldData.d_n = d_n;
    fieldData.PRX_contribution_W = NaN;
    fieldData.PRX_contribution_dBm = NaN;
end