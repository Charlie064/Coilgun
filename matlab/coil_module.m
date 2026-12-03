function mod = coil_module(N, z0, p, kt)
% COIL_MODULE  One coil module of the launcher.
%   N  : number of turns
%   z0 : start of the coil along the tube (m)
%   p  : struct from parameters() (geometry, wire, circuit)
%   kt : k table for N = 1, kt.zb (grid of z_b) and kt.k1 (k_exakt with N = 1), see k_tabell.md
%
%   k is proportional to N, so the table is computed once and scaled here.
%   The winding space is assumed full: fewer turns means thicker wire, more turns thinner wire.

mod.N     = N;
mod.z0    = z0;                                       % start of the coil (m)
mod.zc    = z0 + p.L/2;                               % centre of the coil (m)
mod.w     = sqrt(p.kf * p.L * (p.r2 - p.r1) / N) / 2; % wire radius that fills the winding space (m), N = kf*L*(r2-r1)/(2w)^2
mod.Rcoil = p.rho * N * (p.r2 + p.r1) / mod.w^2;      % R = rho*N*(r2+r1)/w^2 (ohm)
mod.R     = mod.Rcoil + p.Rext;                       % + ESR, MOSFET, wiring (ohm)
mod.k     = @(zb) N * interp1(kt.zb, kt.k1, zb - z0, 'pchip', 0);   % k for the magnet's back end at zb, relative to this coil
end
