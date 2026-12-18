function pc = coil_round_params()
% Solenoid coil parameters [SI-units]
% Inner radius from the bore (screw + PLA bobbin), outer radius from the
% number of turns, wire and fill factor.

% Bore: M4 screw through the centre (mounting, or a core later).
pc.d_screw = 0.0044;  % Clearance hole for M4 [m]
pc.t_wall  = 0.0010;  % PLA bobbin wall [m], 2-3 perimeters at 0.4 mm nozzle

% Wire: Electrokit 41004115, 0.50 mm PUR enamelled copper.
pc.d_cu  = 0.50e-3;   % Copper diameter [m]
pc.d_out = 0.544e-3;  % Overall diameter [m], IEC 60317 grade 1 max
pc.rho   = 0.08706;   % Resistance per metre at 20 C [Ohm/m], IEC nominal
pc.kf    = 0.50;      % Copper fill: copper area / winding window, hand wound

pc.N  = 250;          % Coil turns
pc.lc = 0.015;        % Coil length [m]

pc.r1 = pc.d_screw/2 + pc.t_wall;                  % Inner radius [m]
pc.A_cu = pi*pc.d_cu^2/4;                          % Copper cross-section [m^2]
pc.r2 = pc.r1 + pc.N*pc.A_cu/(pc.kf*pc.lc);        % Outer radius [m]

pc.l_wire = pc.N*pi*(pc.r1 + pc.r2);               % Wire length per coil [m]
pc.R = pc.rho*pc.l_wire;                           % Resistance per coil [Ohm]
end
