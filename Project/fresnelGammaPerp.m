function Gamma = fresnelGammaPerp(theta_i, er)
    % Perpendicular-polarization Fresnel reflection coefficient.
    %
    % Medium 1 = air
    % Medium 2 = dielectric wall with relative permittivity er

    Gamma = (cos(theta_i) - sqrt(er - sin(theta_i)^2)) / ...
            (cos(theta_i) + sqrt(er - sin(theta_i)^2));
end