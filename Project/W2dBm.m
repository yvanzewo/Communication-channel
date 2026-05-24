function P_dBm = W2dBm(P_W)
    if P_W <= 0
        P_dBm = -Inf;
    else
        P_dBm = 10*log10(P_W/1e-3);
    end
end