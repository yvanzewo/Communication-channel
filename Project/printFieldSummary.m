function printFieldSummary(pathFields)
    % Print useful electric-field information path by path.

    if isempty(pathFields)
        fprintf('No field contribution because no valid path was found.\n');
        return;
    end

    fprintf('Electric-field contributions by path:\n');
    fprintf('------------------------------------------------------------\n');

    for k = 1:numel(pathFields)
        fprintf('Path %3d | |E_n| = %.4e V/m | d_n = %.3f m | PRX_n = %.2f dBm\n', ...
            pathFields(k).pathId, ...
            pathFields(k).E_abs, ...
            pathFields(k).d_n, ...
            pathFields(k).PRX_contribution_dBm);

        fprintf('         d_geometric = %.3f m | d_inside_walls = %.3f m\n', ...
            pathFields(k).d_geometric, ...
            pathFields(k).d_inside_walls);

        fprintf('         |Reflection product| = %.4e | |Transmission product| = %.4e\n', ...
            abs(pathFields(k).reflectionProduct), ...
            abs(pathFields(k).transmissionProduct));

        fprintf('------------------------------------------------------------\n');
    end
end