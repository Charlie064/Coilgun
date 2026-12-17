function L = L_cm(c, M)
% Mutual inductance between two closed loops c and M (Neumann's formula).
mu0 = 4*pi*1e-7;

R = sqrt((c.x-M.x').^2 + (c.y-M.y').^2 + (c.z-M.z').^2); % |r_c-r_M|
dldl = [c.dlx, c.dly, c.dlz] * [M.dlx, M.dly, M.dlz]'; % dl_c * dl_M
L = mu0/(4*pi) * sum(dldl./R, "all");
end
