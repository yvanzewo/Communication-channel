function drawAngleArc(center, v1, v2, radius, colorSpec)
    v1 = v1 / norm(v1);
    v2 = v2 / norm(v2);

    a1 = atan2(v1(2), v1(1));
    a2 = atan2(v2(2), v2(1));

    da = a2 - a1;

    if da > pi
        a2 = a2 - 2*pi;
    elseif da < -pi
        a2 = a2 + 2*pi;
    end

    angles = linspace(a1, a2, 60);

    xArc = center(1) + radius*cos(angles);
    yArc = center(2) + radius*sin(angles);

    plot(xArc, yArc, '-', ...
        'Color', colorSpec, ...
        'LineWidth', 1.7);
end