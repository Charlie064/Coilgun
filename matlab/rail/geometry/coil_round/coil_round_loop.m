function c = coil_round_loop(rc, zc, Nphi)
% One circular coil turn (radius rc, plane z = zc): points r_c and line elements dl_c.
dphi = 2*pi/Nphi;
phi = linspace(0, 2*pi - dphi, Nphi)';

c.x = rc*cos(phi);
c.y = rc*sin(phi);
c.z = zc;

c.dlx = rc*(-sin(phi))* dphi;
c.dly = rc*(cos(phi))* dphi;
c.dlz = zeros(Nphi, 1);   % flat loop: no z component
end
