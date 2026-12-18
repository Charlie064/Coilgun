function pc = coil_round_params()
% Solenoid coil parameters [SI-units]

% Bore: M4 screw through the centre (mounting, or a core later).
pc.d_screw = 0.0044;  % Clearance hole for M4 [m]
pc.t_wall  = 0.0010;  % PLA bobbin wall [m], 2-3 perimeters at 0.4 mm nozzle

% Winding: placeholders until the coil dimensioning.
pc.r1 = pc.d_screw/2 + pc.t_wall;  % Inner radius [m]
pc.r2 = 0.0097;       % Outer radius [m]
pc.lc = 0.015;        % Coil length [m]
pc.N  = 250;          % Coil turns

% Wire: Electrokit 41004115, 0.50 mm PUR enamelled copper.
pc.d_cu  = 0.50e-3;   % Copper diameter [m]
pc.d_out = 0.544e-3;  % Overall diameter [m], IEC 60317 grade 1 max
pc.rho   = 0.08706;   % Resistance per metre at 20 C [Ohm/m], IEC nominal
pc.A_cu  = pi*pc.d_cu^2/4;  % Copper cross-section [m^2]

pc.n = pc.N/(pc.lc*(pc.r2 - pc.r1));  % Turn density [turns/m^2]
% n = N/(l_c(r2 - r1)) = N/(N*A_cu/k_f) = k_f/A_cu: each turn takes up A_cu/k_f of the window

pc.l_wire = pc.N*pi*(pc.r1 + pc.r2);  % Wire length per coil [m]
pc.R  = pc.rho*pc.l_wire;             % Resistance per coil [Ohm]
pc.kf = pc.n*pc.A_cu;                 % Copper fill this winding needs; about 0.5 is the limit by hand
end
