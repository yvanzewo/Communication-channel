function R_Mbps = powerToBitRate(PRX_dBm)
    % Convert received power into data rate.
    %
    % Rule:
    % -80 dBm -> 100 Mb/s
    % -60 dBm -> 1000 Mb/s
    %
    % The interpolation is linear in logarithmic scale:
    % log10(R_bps) = 8 at -80 dBm
    % log10(R_bps) = 9 at -60 dBm

    R_Mbps = zeros(size(PRX_dBm));

    idx_mid = PRX_dBm >= -80 & PRX_dBm < -60;
    idx_high = PRX_dBm >= -60;

    log10_R_bps = 8 + (PRX_dBm(idx_mid) + 80)/20;

    R_Mbps(idx_mid) = 10.^log10_R_bps / 1e6;
    R_Mbps(idx_high) = 1000;

    % Keep NaN locations as NaN
    R_Mbps(isnan(PRX_dBm)) = NaN;
end