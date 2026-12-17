function k = k_exakt(zb, p)
% K_EXAKT  k(zb) = dLambda/dzb (vector potential, Ö5).
%   zb : position of the magnet's back end (S) in m, scalar (for a vector: arrayfun)
%   p  : struct from parameters()

R = @(phi, u, rv) sqrt(u.^2 + rv.^2 + p.a^2 - 2*p.a*rv.*cos(phi));                      % distance |R| between magnet ring and coil turn, u = z - z'

C = p.N / (p.L * (p.r2 - p.r1)) * p.Br * p.a / 2;                                       % constant

% rv*[I(rv, z-(zb+Lm)) - I(rv, z-zb)] with the phi integral written out, cos(phi) factored out
integrand = @(phi, z, rv) rv .* cos(phi) .* ( 1./R(phi, z - (zb + p.Lm), rv) ...        % front end
                                            - 1./R(phi, z - zb,          rv) );         % back end

k = C * integral3(integrand, 0, 2*pi, 0, p.L, p.r1, p.r2);                              % ∫ dphi, ∫ dz, ∫ dr_v
end
