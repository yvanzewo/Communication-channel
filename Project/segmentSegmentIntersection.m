function [I, ok, t, u] = segmentSegmentIntersection(A, B, C, D)
    % Intersection between:
    % segment 1 = A + t(B-A), 0<=t<=1
    % segment 2 = C + u(D-C), 0<=u<=1

    tol = 1e-12;

    v1 = B - A;
    v2 = D - C;

    M = [v1(:), -v2(:)];
    rhs = (C - A).';

    if abs(det(M)) < tol
        I = [NaN, NaN];
        ok = false;
        t = NaN;
        u = NaN;
        return;
    end

    sol = M \ rhs;
    t = sol(1);
    u = sol(2);

    I = A + t * v1;

    ok = (t >= -tol && t <= 1 + tol && u >= -tol && u <= 1 + tol);
end