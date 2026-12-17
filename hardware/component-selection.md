# Component selection - coilgun

Why each component was chosen. Components are selected on guaranteed datasheet values (min/max) at the real operating point, not on typical curves. Sections without content are not reviewed yet.

## 1. Energy storage

### Supercapacitor

Preliminary: Abracon ADCM-S05R5SA106RB (10 F, 5.5 V, two cells in series in one module, no balancing required per datasheet, Mouser). One in use at a time, spares bought. Same series as the original ADCM-S06R0SA106RB (6 V), which is out of stock.

- Charge to at most 5.5 V (surge 5.7 V for at most 30 s).
- ESR max 80 mOhm, nominal current 4.74 A (5 s discharge from 5.5 V to 2.75 V), peak current 15.28 A (1 s).
- Usable energy from 5.5 V down to 3 V: 1/2 x 10 x (5.5^2 - 3^2) = 106 J.
- Size 25.5 x 13 x 36 mm, pin spacing 17.8 mm (7 perfboard holes).
- For bench testing, the supercapacitor can be replaced by a lab supply at up to 6 V (everything after the main switch accepts it); the supercapacitor must then be disconnected.

### Fuse and main switch

## 2. Charging (24 V HV bus)

### Boost converter

### Inrush resistor

### Charge diode (D101): Vishay SB260-E3/54 (DO-15, Mouser) - confirmed

Lets the boost converter charge the module bank but stops the bank from discharging back into the HV bus. The coil pulse does not pass through it; it only carries charging current. Buy 12 (10 + 2 spare). Replaces 1N5822, whose 1.2-1.3 mm leads do not fit 1.0 mm perfboard holes.

When it is stressed: at power-on (the bank's share of the inrush), after a shot (the empty bank takes the whole boost current while the other diodes are reverse biased), and when another module fires (the bus falls while this bank is full, so the diode is reverse biased).

Datasheet check (Vishay SB220-SB260, doc 88717, rev. 29-Apr-2020):
- Repetitive reverse voltage V_RRM 60 V. Our case: about 24 V (full bank while the bus falls), at most about 28 V. 2.5x margin.
- Average forward current I_F(AV) 2.0 A. Our case: about 0.5 A from the boost after a shot. 4x margin.
- Surge current I_FSM 60 A (8.3 ms half sine). Our case: about 1.3 A at power-on with the inrush resistor, about 5-7 A without (module 1 holds about 25 % of the total capacitance). At least 8x margin.
- Forward voltage V_F max 0.68 V at 2 A, lower at 0.5 A. The bank charges to about 23.5 V, about 1.6 % less energy than with a 1N5822.
- Reverse leakage I_R max 0.5 mA at 60 V and 25 C. The diode is only reverse biased briefly during volleys, so this does not matter.
- Thermal: R_thJA 45 C/W, T_J max 150 C. 0.5 A x 0.5 V = about 0.25 W, about +11 C.
- Lead diameter 0.71-0.86 mm, fits 1.0 mm perfboard holes.

## 3. Logic and measurement

### Microcontroller

### 3.3 V supply

### Voltage measurement

## 4. Gate drive

### 12 V rail regulator: LM78L12 (TO-92, LCSC C126067)

Supplies the gate drivers in all modules with 12 V from the 24 V HV bus. One regulator on the main board; the 12 V rail is daisy-chained between modules through a 2-pole screw terminal (12 V IN | 12 V OUT).

Datasheet: HTC LM78LXX Rev 1.5.

| Parameter | Datasheet | Our case | OK |
|---|---|---|---|
| V_IN abs max | 35 V | 23.3 V (24 V minus 0.7 V check diode) | yes |
| V_IN recommended | 14.5-27 V | 23.3 V | yes |
| V_OUT | 11.4-12.6 V | below gate driver and MOSFET gate limits | yes |
| Dropout | 1.7 V | input may sag to about 14 V before 12 V is lost | yes |
| Bias current I_B | 4.3 mA typ, 6.5 mA max | accepted idle cost | - |
| P_D max | 0.77 W at 25 C | about 0.2 W | yes |
| theta_JA (junction to ambient, TO-92) | 162 C/W | +32 C | yes |
| T_J max | 150 C | about 57 C at 25 C ambient | yes |
| TO-92 pinout | 1 OUT, 2 GND, 3 IN | check on the purchased part | ! |

Power and temperature:
- P = (U_in - U_out) x I_out + U_in x I_B = (23.3 - 12) x 0.004 + 23.3 x 0.0065 = about 0.2 W.
- dT = P x theta_JA = 0.2 x 162 = about 32 C. Cross-check: (150 - 25) / 162 = 0.77 W = P_D max. No heatsink needed.

Idle consumption: about 0.1 W, roughly 20 % of the system's armed idle draw. Chosen over LP2951 (low quiescent current) because it is simpler (fewer parts, 35 V rating) and LP2951 would only extend system idle time by about 25 %.

Supporting components:

| Component | Function | Sizing |
|---|---|---|
| 1N4148 | Check valve: the reservoir cannot drain back into the HV bus when the bus sags | Reverse voltage at most about 24 V (rated 75-100 V), forward current about 10 mA (rated 200 mA) |
| 1000 uF / 35 V electrolytic (confirmed, Nichicon UVR1V102MHD1TO, 12.5 x 20 mm, 5 mm lead spacing, on the controller board) | Reservoir that keeps the regulator supplied while the HV bus is low | See "Reservoir requirement" below. Rating >= 1.25 x 28 V. |
| 0.33 uF ceramic at IN | Bypass: regulator stability and fast transients (datasheet Note 2) | Close to the pins; the electrolytic is too slow for this |
| 0.1 uF ceramic at OUT | Bypass: regulator stability (datasheet Note 2) | Close to the pins |

Why the HV bus sags: each module bank connects to the bus through its charge diode. When a module fires, its bank empties within a few ms and the bus is pulled down to that bank's voltage, because the boost converter can only supply about 0.5 A and refills a 4-capacitor bank at only about 0.03 V/ms. The next modules fire while the bus is still low, so in practice the bus stays low for the whole volley. Without the check diode and reservoir, the 12 V rail would collapse during the volley and the remaining modules' gate drivers would lose their supply.

Reservoir requirement: the reservoir alone must keep the gate drivers supplied for the whole volley and still deliver at least x volts at the end, where x is set by the gate driver chain:
- The MOSFET needs at least 10 V on the gate, because its datasheet guarantees R_DS(on) only at V_GS = 10 V.
- The TC4427 output equals its supply, so the 78L12 must give at least 10 V.
- The 78L12 needs about 2 V of dropout, so the reservoir must stay above about 12 V.

Below about 14 V in, the 78L12 stops regulating and its output follows the input about 2 V lower (for example 10 V in gives about 8 V out). The TC4427 stops working below 4.5 V supply.

The reservoir discharges linearly at dU/dt = I / C. Worst case from the datasheets, I is about 16 mA (78L12 bias 6.5 + 1.5 mA, ten TC4427 at 0.2 mA idle or 2 mA on, 1.2 mA through R102 per gate that is on, two modules on at once). A volley with the simulated sled speeds (about 1-2.5 m/s, 60 mm between modules) takes about 200-250 ms. From 23 V after 250 ms:
- 220 uF: falls about 73 V/s, below 12 V within about 150 ms. Not enough.
- 1000 uF at -20 % (800 uF): falls about 20 V/s, down to about 18 V. The 78L12 still regulates (it needs 14 V). The gate reaches 10 V only when the reservoir is down to about 12.3 V, after about 0.5 s.

The full chain to the gate is under "Worst-case gate voltage" in section 4.

Preliminary source change: LM78L12ACZ (TI) is obsolete at Mouser; preliminary replacement ST L78L12ACZ (Mouser, in stock). The dimensioning above must be re-checked against the ST datasheet, including pinout.

### Bypass capacitors at the 78L12 - confirmed

- IN: TDK FG28X7R1H334KRT06, 0.33 uF, 50 V, X7R, radial leaded (5 mm lead spacing). Buy 2.
- OUT: TDK FG28X7R1H104KNT06, 0.1 uF, 50 V, X7R, radial leaded. Buy 20: one here plus the 14 x 100 nF already in the schematic (10 Hall sensor decouplers, TPS63070, sense dividers), plus spares.

Why: the 78L12 has an internal feedback loop that can oscillate with inductive supply wiring. The datasheets (HTC and ST) recommend 0.33 uF at the input and 0.1 uF at the output, as close to the regulator as possible. The output capacitor also helps the regulator respond when a gate driver refills its local 1 uF.

Why ceramic: an electrolytic has high ESR (about 0.3-0.8 Ohm here) and behaves inductively at high frequency, so it cannot handle fast transients. The 1000 uF reservoir and the bypass capacitors do different jobs and both are needed.

Checks:
- Voltage: IN sees at most about 27 V and OUT 12 V, against a 50 V rating.
- Dielectric X7R: +-15 % from -55 to +125 C. Y5V or Z5U would lose most of the capacitance.
- DC bias: X7R loses some capacitance under DC voltage; at about 24 V on a 50 V part typically 10-30 %, leaving about 0.23-0.3 uF at the input. The datasheet value is a recommendation, and the regulator stays stable.
- Placement: within about 1 cm of the 78L12 pins, short leads, same ground point as the regulator GND pin. This matters more than the exact value.
- Leads about 0.5 mm, fit 1.0 mm perfboard holes.

### Check valve: onsemi 1N4148TA (DO-35, Mouser) - confirmed

Lets current into the 12 V reservoir but not back out into the HV bus when the bus sags during a volley. Buy 10 (one used).

Datasheet check (onsemi 1N914/1N4148):
- Repetitive reverse voltage V_RRM 100 V (breakdown at least 75 V at 5 uA). Our case: the reservoir sits at about 23 V while the bus falls towards 0 V, so about 24 V reverse. 3-4x margin.
- Average forward current I_O 200 mA. Our case: about 10 mA (78L12 plus gate drivers). 20x margin.
- Surge current I_FSM 4 A for 1 ms, 1 A for 1 s. Our case: all capacitors on the bus charge together and share the current in proportion to their capacitance (i = C x dU/dt). The 1000 uF reservoir is about 1.3 % of the total (about 75 mF), so it sees about 70 mA at power-on (about 5 A in total) and about 7 mA while the boost charges at 0.5 A.
- Forward voltage V_F max 1.0 V at 10 mA (typical about 0.7 V). The 78L12 gets about 23 V, above its 14.5 V minimum. 
- Reverse leakage max 25 nA at 20 V. Does not drain the reservoir.
- Power dissipation P_D 500 mW. Our case: 10 mA x 0.8 V = about 8 mW.
- Reverse recovery time t_rr 4 ns. Not relevant: the diode only feeds the 78L12 and is not in the switching path; it turns from forward to reverse slowly (over ms) at a few mA.
- Package DO-35, through-hole.

A resistor would not work (no check-valve function). A 1N5822 Schottky would also work but is oversized and leaks more.

### Gate driver

Preliminary: Microchip TC4427ACPA (PDIP-8, non-inverting), one per module, channel A only. Mouser.

#### Worst-case gate voltage

The gate must stay at or above 10 V for every shot, because the MOSFET's R_DS(on) (max 2.0 mOhm) is only guaranteed at V_GS = 10 V. At that value the MOSFET is about 0.1 % of the 2.3 Ohm coil pair, so the coil and the bank alone set the current, as the simulation assumes. Below 10 V the datasheet only has typical curves, and near the 4 V Miller plateau the MOSFET is only partly on.

The lowest point is the last module of a volley, when the reservoir has discharged for about 250 ms:

```
24 V       HV bus (boost)
 -1.0 V    1N4148, V_F max at 10 mA
23 V       reservoir at the start of the volley
 -5 V      discharge over 250 ms (16 mA, 800 uF)
18 V       reservoir at the last shot; the 78L12 regulates for V_IN >= 14 V
11.4 V     12 V rail, lowest guaranteed output (11.4-12.6 V)
 -0.025 V  TC4427 output (V_OH >= VDD - 0.025 V)
 -0.06 V   divider: 10 Ohm R_O + 47 Ohm R101 against 10 kOhm R102 (-0.6 %)
11.3 V     gate during the pulse
 -0.4 V    dip at turn-on (225 nC from a 1 uF X7R derated to 0.6 uF), about 1 us
10.9 V     lowest momentary gate voltage
```

Step-by-step verification with sources: tasks/gate-drive-voltage-check.md.

## 5. Coil module

### MOSFET

Preliminary: Infineon IRFB7437PBF (40 V, R_DS(on) max 2.0 mOhm at V_GS 10 V, TO-220, Mouser). Replaces IRLB3034PbF, which is obsolete. Not logic level, so it requires the gate driver. Datasheet review pending.

Earlier review of IRLB3034PbF, conduction from fig. 1 (typical 3.0 V gate curve):
- R = 0.2 V / 40 A = 5 mOhm, compared with 3.3 mOhm at 30 A.
- Power in the transistor: 0.2 V x 40 A = 8 W.
- Total power drawn is about 24 V x 40 A = 960 W, so the transistor's share is about 0.8 %.

### Gate resistor (R101): 47 Ohm - chosen

Limits the current pulse that charges and discharges the MOSFET gate, which behaves like a capacitor (Q_g max 225 nC).
- Peak gate current: 12 V / (about 10 Ohm driver output + 47 Ohm + 2.2 Ohm internal gate resistance) = about 0.2 A, well below the TC4427's 1.5 A.
- Without R101 the peak would be about 1 A. That would also be within limits, but gives steeper edges with more ringing and noise.
- Switching speed is not important here: an edge of about 1 us is negligible against a coil pulse of 10-50 ms.
- Power is negligible: about 2.7 uJ per switching event (225 nC x 12 V), independent of the resistor value. A standard 0.25 W resistor is enough.
- The gate charge comes from the local 1 uF decoupling capacitor at the driver (dip about 0.2 V for about 1 us), not from the 12 V regulator. A whole volley takes about 2.3 uC from the 1000 uF reservoir, about 2 mV.

### Gate pulldown (R102)

### Bank capacitor (C101)

Chosen: Nichicon UVR1V472MHD (4700 uF, 35 V, 18 x 35.5 mm, Mouser). Buy 18.

Each module has four parallel slots (C1-C4), so the bank can be 4.7 / 9.4 / 14.1 / 18.8 mF and is tuned later by soldering on more capacitors.

Initial fit, modules 1-10: 4, 3, 2, 1, 1, 1, 1, 1, 1, 1 (16 capacitors) + 2 spare.

Why graded: the bank time constant tau = R x C sets how long the bank holds its voltage (down to 37 % after one tau). It should be at least as long as the pulse. The pulse is the time the magnet needs to reach the coil centre, so it is longest in the first modules where the sled is slow.

Estimated pulse length (quick two-stage simulation, 30 g sled): module 1 about 35-50 ms, module 2 about 17-26 ms, shorter after that.

Bank time constant, with R = coil pair + ESR + MOSFET + wiring:
- 175 turns (1.17 Ohm): 5.5 ms per capacitor, so 5.5 / 11 / 16.5 / 22 ms with 1 / 2 / 3 / 4 capacitors.
- 300 turns (3.3 Ohm): 15.5 ms per capacitor, so 15.5 / 31 / 46 / 62 ms with 1 / 2 / 3 / 4 capacitors.

With 300 turns, 4 / 3 / 2 capacitors in modules 1-3 give tau of about 62 / 46 / 31 ms, at or above the estimated pulse lengths; later modules with shorter pulses are matched by one capacitor. Charge left in the bank after a pulse is not lost; it stays for the next shot.

### Freewheel diode (D102)

### Bleeder resistor

### Perfboard

Preliminary: Electrokit EKB11, 70 x 90 mm, 806 plated holes, double sided, 1.0 mm holes. Buy 12. The smallest standard size where a 2 x 2 bank (about 41 x 41 mm) fits with the MOSFET, gate driver, diodes and four terminals. Final size is set when the components are placed in KiCad and the hole count is measured on a real board. Controller board: Electrokit EKB12, 80 x 120 mm, 30 x 43 plated holes, double sided, 1.0 mm holes, 4 mounting holes 3 mm, 34 SEK. Buy 1 (2 with a spare). Chosen over the 7 x 9 cm Elegoo board because the controller's parts (20 screw terminals, the ESP32 socket) cover about 79 % of 7 x 9 cm, against about 52 % of EKB12; the space between the ESP32 socket rows is also usable.

### Terminals

- Screw terminals (2-pole, 5.08 mm) and the XT30 connector for the supercapacitor are available in the elab: not ordered.
- Supercapacitor connector: XT30, male vertical PCB mount (XT30PB-M) on the board, female on the supercapacitor lead and on a bench-supply lead (XT30 to banana plugs). Polarised and rated 15 A. Its pins need about 1.8 mm holes, so two perfboard holes must be drilled out.

## 6. Coils

Goal: a longer bank time constant tau = R x C. More turns give a higher resistance, so more turns of thinner wire in the same winding volume (r1 = 5.5 mm, r2 = 11 mm, length 15 mm). Target about 250-300 turns per coil instead of 175.

Chosen (preliminary): enamelled copper wire 0.50 mm, about 250 turns per coil, Electrokit art. 41004115 (57 m roll). 300 turns would need about 0.45 mm wire (discontinued at Electrokit) or about 71 % copper fill, which is not realistic by hand.

Why not thinner: for a given number of turns, the thickest wire that fits is best (lower resistance, same force per ampere). A quick simulation with the graded banks gave the best result between 0.50 and 0.60 mm; 0.40 mm was about 10 % worse.

Number of turns and wire length, 0.50 mm:
- Winding window: (11 - 5.5) mm x 15 mm = 82.5 mm^2. About 60 % of it is copper by hand winding: 49.5 mm^2.
- Wire cross-section: pi x 0.25^2 = 0.196 mm^2, so N = 49.5 / 0.196 = about 252 turns.
- Mean turn length: 2 x pi x 8.25 mm = 51.8 mm.
- Wire per coil: 252 x 0.0518 m = 13.1 m; per pair 26.1 m; 10 pairs 261 m.
- With one test pair and about 10 % waste: about 315 m, i.e. 6 rolls of 57 m (342 m).

Resistance per pair: R = 0.0172 Ohm mm^2/m x 26.1 m / 0.196 mm^2 = about 2.3 Ohm. Peak current 24 V / 2.4 Ohm = about 10 A. tau = 11 / 22 / 33 / 44 ms with 1 / 2 / 3 / 4 capacitors.

Coil shape is not final. A quick sweep with 0.50 mm wire (graded banks, 30 g sled) favoured shorter and wider coils, because turns far from the magnet add resistance but little flux: outer radius 13 mm and length 10 mm gave about 15 % more speed after two modules than 11 mm and 15 mm, with almost the same wire (about 266 m for 10 pairs). 6 rolls (342 m) cover both shapes.

Verify after winding the first coil: count turns, measure resistance (1 A from a bench supply, R = U/I), and wind the rest to the same resistance.

## 7. Sensors

### Hall sensor

Preliminary: TI DRV5023AJELPGMQ1 (TO-92, Mouser).

## 8. Sled and cores
