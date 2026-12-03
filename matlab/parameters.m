function p = parameters()
% Magnet (NdFeB, Ø8x10)
p.a     = 4e-3;      % radius (m)
p.Lm    = 10e-3;     % length (m)
p.Br    = 1.3;       % remanence = mu0*M0 (T)
p.rhoNd = 7500;      % density (kg/m^3)

% Coil (winding space)
p.L  = 10e-3;        % length (m)
p.r1 = 4.5e-3;       % inner radius (m)
p.r2 = 7.5e-3;       % outer radius (m)
p.N  = 90;           % turns

% Wire
p.w     = 0.25e-3;                       % wire radius, copper only (m), 0.5 mm wire
p.rho   = 1.68e-8;                       % copper resistivity at 20 °C (ohm m)
p.kf    = 0.75;                          % fill factor: copper share of the winding area (round wire + enamel)

% Circuit
p.U     = 6;                             % supercap voltage (V), ADCM-S06R0SA106RB: U_R = 6.0 V
p.ESR   = 0.090;                         % supercap ESR (ohm), datasheet max at 1 kHz
p.C     = 10;                            % capacitance (F), tolerance 0/+30 %, for the discharge model
p.Ipeak = 15.8;                          % datasheet peak current (A), discharge to U/2 in 1 s
p.Lw    = pi*p.N*(p.r2 + p.r1);          % wire length L_wire (m), = integral of 2*pi*r_c dN
p.A     = pi*p.w^2;                      % wire cross-section (m^2)
p.Rcoil = p.rho * p.Lw / p.A;            % coil resistance R = rho*Lw/A = rho*N*(r2+r1)/w^2 (ohm)
p.Rrest = 0.02;                          % MOSFET + wiring (ohm), estimate
p.Rext  = p.ESR + p.Rrest;               % everything outside the coil (ohm)
p.R     = p.Rcoil + p.Rext;              % total resistance (ohm)

% Constants
p.mu0 = 4*pi*1e-7;   % vacuum permeability
end

%[appendix]{"version":"1.0"}
%---
