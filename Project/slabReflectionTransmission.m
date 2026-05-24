function [Gamma_m, T_m, Gamma_perp, q] = slabReflectionTransmission(theta_i, wall, params)
    % Slab reflection and transmission coefficients.
    %
    % Gamma_m(theta_i) = Gamma_perp(theta_i)*(1-exp(-2j*q)) ...
    %                    /(1-Gamma_perp(theta_i)^2*exp(-2j*q))
    %
    % T_m(theta_i) = exp(-j*q)*(1-Gamma_perp(theta_i)^2) ...
    %                /(1-Gamma_perp(theta_i)^2*exp(-2j*q))
    %
    % q is the phase thickness of the slab.

    er = wall.er;
    thickness = wall.thickness;

    Gamma_perp = fresnelGammaPerp(theta_i, er);

    % Slab phase term.
    % theta_i is measured from the wall normal.
    q = params.beta * thickness * sqrt(er - sin(theta_i)^2);

    denominator = 1 - Gamma_perp^2 * exp(-2j*q);

    % Numerical protection if denominator is extremely small
    if abs(denominator) < 1e-12
        denominator = denominator + 1e-12;
    end

    Gamma_m = Gamma_perp * (1 - exp(-2j*q)) / denominator;

    T_m = exp(-1j*q) * (1 - Gamma_perp^2) / denominator;
end