function k = k_factor(zb, p)
% K_FACTOR  k(zb) = dLambda/dzb (pole model, Ö4).
%   zb : position of the magnet's back end (S) in m, scalar or vector
%   p  : struct from parameters()

C = p.N*pi*p.a^2*p.Br / (2*p.L*(p.r2 - p.r1));

h = @(u, r) u ./ sqrt(r.^2 + u.^2);            % h(u) = u / sqrt(r_v^2 + u^2)
g = @(w, r) h(w, r) - h(w - p.Lm, r);          % g(w) = h(w) - h(w - Lm)

integrand = @(r) g(-zb, r) - g(p.L - zb, r);   % g(-zb) - g(L - zb)
k = C * integral(integrand, p.r1, p.r2, 'ArrayValued', true);
end
