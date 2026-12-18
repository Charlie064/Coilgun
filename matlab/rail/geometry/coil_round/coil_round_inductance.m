function [LA, MAB] = coil_round_inductance(pc, method, z1)
% Self-inductance of one coil and mutual inductance to the mirrored coil [H],
% explained in rail.mlx.
%   pc:     coil parameters, coil_round_params()
%   method: "matrix" (turn by turn, inductance matrix) or "wheeler"
%   z1:     near end of coil A [m]; coil B mirrors it at negative z.
%           Only needed for MAB, which only "matrix" gives.
if method == "matrix"
    if nargin < 3
        z1 = [];
    end
    [LA, MAB] = L_matrix(pc, z1);
elseif method == "wheeler"
    LA = L_wheeler(pc);
    MAB = NaN;
else
    error('Unknown method "%s", use "matrix" or "wheeler".', method)
end
end

function [LA, MAB] = L_matrix(pc, z1)
% Sum of the inductance matrix: L_A = sum_i sum_j L_ij, and the same sum
% between coil A and the mirrored coil B for M_AB.
mu0 = 4*pi*1e-7;
Nl = round((pc.r2 - pc.r1)*sqrt(pc.n));   % layers N_l: winding depth r2 - r1 / pitch p = 1/sqrt(n)
Nt = round(pc.N/Nl);                      % turns per layer N_t
drt = (pc.r2 - pc.r1)/Nl;  dzt = pc.lc/Nt;
rl = pc.r1 + ((1:Nl) - 0.5)*drt;          % layer radii [m]
a = pc.d_cu/2;                            % wire radius [m]
Y = 1;                                    % current evenly spread over the wire (DC)

% L_ij only depends on the two turns' radii and the z distance between them:
% turn i in layer l, turn j in layer m, k pitches apart along z. So each
% value is computed once and looked up in the double sum.
Lt = zeros(Nl, Nl, Nt);                   % Lt(l,m,k+1)
for l = 1:Nl
    cl = coil_round_loop(rl(l), 0, 200);
    for m = 1:Nl
        for k = 0:Nt-1
            if l == m && k == 0
                Lt(l,m,k+1) = mu0*rl(l)*(log(8*rl(l)/a) - 2 + Y/4);       % L_ii: one turn with itself
            else
                Lt(l,m,k+1) = L_cm(cl, coil_round_loop(rl(m), k*dzt, 200)); % M_ij: two different turns
            end
        end
    end
end

[layer, turn] = ndgrid(1:Nl, 1:Nt);
layer = layer(:);  turn = turn(:);        % all turns in one list: turn i is in layer(i), position turn(i)
Ntot = numel(layer);                      % Nl*Nt, about N

LA = 0;
for i = 1:Ntot                            % outer sum: the turn that receives flux
    for j = 1:Ntot                        % inner sum: the turn that makes the flux
        LA = LA + Lt(layer(i), layer(j), abs(turn(i) - turn(j)) + 1);
    end
end

MAB = NaN;
if isempty(z1)
    return
end
% Coil A turn at z1 + (t - 1/2) dzt, coil B turn at -(z1 + (u - 1/2) dzt):
% distance 2 z1 + (t + u - 1) dzt. Both counted in the same sense of rotation.
Mt = zeros(Nl, Nl, 2*Nt - 1);             % Mt(l,m,s), s = t + u - 1
for l = 1:Nl
    cl = coil_round_loop(rl(l), 0, 200);
    for m = 1:Nl
        for s = 1:2*Nt-1
            Mt(l,m,s) = L_cm(cl, coil_round_loop(rl(m), 2*z1 + s*dzt, 200));
        end
    end
end
MAB = 0;
for i = 1:Ntot                            % turn in coil A
    for j = 1:Ntot                        % turn in coil B
        MAB = MAB + Mt(layer(i), layer(j), turn(i) + turn(j) - 1);
    end
end
end

function LA = L_wheeler(pc)
% Wheeler's formula for a short multilayer air-core coil, lengths in metres.
r0 = (pc.r1 + pc.r2)/2;  h = pc.r2 - pc.r1;
LA = 31.6*pc.N^2*r0^2/(6*r0 + 9*pc.lc + 10*h) * 1e-6;
end
