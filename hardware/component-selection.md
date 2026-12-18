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

### Boost output switch (Q3, Q4, R18-R21) - chosen

Lets the firmware disconnect the boost from the HV bus: Q3, a P-MOSFET between the boost output (J17, BOOST_OUT) and the inrush resistor R17, and Q4, an NPN that pulls Q3's gate divider to GND when the ESP32 drives BOOST_EN (IO23) high. Off by default: R18 holds Q3's gate at its source and R20 holds Q4's base low while the ESP32 boots, resets or is off. Q3 also blocks the boost's direct path (input, inductor, diode, output), so the banks are not charged to the supercapacitor voltage while it is off. Optional in use: firmware can simply keep BOOST_EN high.

Uses: the boost idles unloaded when the banks are disconnected, so the supercapacitor is not pulled down (no brown-out loop of the ESP32); disarm (switch off, then fire the coils to empty the banks); less idle draw between volleys. The 12 V gate-driver rail is fed from the HV bus, so after switching off, the reservoir (C9) keeps the drivers supplied for only about 0.5 s: fire the dump within that time, or before switching off.

Why at the boost output and not the input: at the input Q3's source sits at the supercapacitor voltage (3.3-5.5 V), so the gate can only be pulled to about -3.3 V. Every through-hole P-MOSFET in stock at Mouser needs about -10 V (V_GS(th) up to -4 V); only surface-mount parts work there. At the output the source is at about 24 V, so a standard TO-220 part gets plenty of gate drive.

Q3: Vishay IRF9Z34PBF-BE3 (TO-220, Mouser 78-IRF9Z34PBF-BE3). Datasheet (Vishay IRF9Z34S/SiHF9Z34S, same die as the TO-220 part):
- V_DS -60 V against at most 28 V.
- R_DS(on) max 0.14 Ohm at V_GS -10 V; V_GS(th) -2 to -4 V; V_GS max +-20 V.
- Gate drive: R18 and R21 (10 kOhm each) halve the boost output voltage across the gate: V_GS about -12 V at 24 V, -14 V at 28 V, -10 V at 20 V. Divider current about 1.2 mA while on.
- Current: about 0.3 A in normal running (13 mW), up to about 0.7 A while recharging the banks (70 mW), and about 4.5 A peak for about 75 ms when it switches on into empty banks through R17 (about 0.1 J). I_D -18 A. No heat sink.
- Switching: Q_g max 34 nC. Turn-on through Q4 and R21 in a few us; turn-off through R18 in tens of us.

Q4: onsemi BC337-40 (TO-92, Mouser 512-BC33740TA). V_CE up to 28 V against 45 V. Collector current 24 V / 20 kOhm = 1.2 mA. Base current (3.3 - 0.7 V) / 10 kOhm (R19) = 0.26 mA, so Q4 is hard on (h_FE >= 250). R20 100 kOhm keeps the base below 0.1 V with the GPIO floating.

BOOST_EN is on IO23: a free full GPIO on the 30-pin DevKit, not a strapping pin and not driven at boot.

### Inrush resistor (R17): 1 Ohm, 2 W - at the boost output

The boost has a direct path from input to output (inductor and diode), so when the banks are connected (power-on, or Q3 switching on) the banks (16 x 4700 uF, about 75 mF) charge from the supercapacitor with no current limit: simulated 22-27 A, above the supercapacitor's 15.3 A peak rating. R17 sits between Q3 (BOOST_SW) and the HV bus and limits this to about 4.5 A (charging in about 2.0 s). At the boost output only about 0.3 A flows in normal running, so it costs about 0.09 W; at the boost input (as first planned) 2.9 A would drop 2.9 V and stall the boost. Energy per power-on about 1 J. Footprint DIN0414 (12 x 4.5 mm).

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

The gate should stay at or above 10 V for every shot, where the MOSFET's R_DS(on) is max 8.6 mOhm. At that value the MOSFET is about 0.4 % of the 2.3 Ohm coil pair, so the coil and the bank alone set the current, as the simulation assumes. The datasheet also guarantees max 15.4 mOhm at V_GS = 6 V, so a sagging gate is not critical; near the 4.9 V Miller plateau the MOSFET is only partly on.

The lowest point is the last module of a volley, when the reservoir has discharged for about 250 ms:

```
24 V       HV bus (boost)
 -1.0 V    1N4148, V_F max at 10 mA
23 V       reservoir at the start of the volley
 -5 V      discharge over 250 ms (16 mA, 800 uF)
18 V       reservoir at the last shot; the 78L12 regulates for V_IN >= 14 V
11.4 V     12 V rail, lowest guaranteed output (11.4-12.6 V)
 -0.025 V  TC4427 output (V_OH >= VDD - 0.025 V)
 -0.26 V   divider: 10 Ohm R_O + 220 Ohm R101 + 1 Ohm R_G against 10 kOhm R102 (-2.3 %)
11.1 V     gate during the pulse
 -0.1 V    dip at turn-on (55 nC from a 1 uF X7R derated to 0.6 uF), about 1 us
11.0 V     lowest momentary gate voltage
```

Step-by-step verification with sources: tasks/gate-drive-voltage-check.md.

## 5. Coil module

### MOSFET (Q101): Infineon IPP086N10N3 G (TO-220, Mouser 726-IPP086N10N3G) - chosen

100 V, so the coil can be clamped at about 30 V for fast turn-off (see the coil clamp below). Replaces IRFB7437PBF (40 V), which only allowed a clamp of about 7 V. Not logic level, so it requires the gate driver. Same TO-220 pinout (G-D-S), so the footprint is unchanged. Buy 12 (10 + 2 spare).

Datasheet comparison (Infineon IRFB7437PbF 2015, IPP086N10N3 G Rev. 2.6, TO-220 values):

| Parameter | IRFB7437 | IPP086N10N3 G | Effect here |
|---|---|---|---|
| V_DSS | 40 V | 100 V | Worst case V_DS with the TVS clamp is about 66 V |
| Fastest coil turn-off | about 0.89 ms (6.3 V zener) | about 0.35 ms (P6KE27A) | The reason for the change |
| R_DS(on) max, V_GS 10 V | 2.0 mOhm | 8.6 mOhm | At 10.4 A: 21 vs 89 mV, 0.2 vs 0.9 W; negligible against 2.3 Ohm |
| R_DS(on), V_GS 6 V | 1.8 mOhm typ, no max | 15.4 mOhm max | Guaranteed even if the gate sags |
| V_GS(th) | 2.2-3.9 V | 2.0-3.5 V | Both fully on at 11.3 V |
| Q_g max | 225 nC | 55 nC | About 4x less from the driver's decoupling capacitor |
| Q_gd (Miller) | 51 nC | 8 nC | Faster V_DS edge at turn-off |
| C_rss | 745 pF | 21 pF | Much less dV/dt coupling back into the gate |
| Internal R_G | 2.2 Ohm | 1 Ohm | |
| E_AS single pulse | 350 mJ | 110 mJ | Both above the coil's 75 mJ; with the TVS the MOSFET should not avalanche at all |
| I_D continuous (T_C 25 C) | 195 A | 80 A | 10.4 A needed |
| P_tot / R_thJC | 230 W / 0.65 K/W | 125 W / 1.2 K/W | About 1 W during a 50 ms pulse; no heatsink |
| Body diode V_SD max / t_rr | 1.3 V / 30 ns | 1.2 V / 71 ns | Not used, D102 takes the freewheel current |
| Mouser price (1 / 10) | 27.34 / 13.50 SEK | 30.49 / 15.08 SEK | |

The smaller gate charge makes the switching edges faster, which gives a larger spike from the wiring inductance in the loop Q101 -> D102 -> D103 -> bank. R101 is therefore 220 Ohm (see below).

### Gate resistor (R101): 220 Ohm - chosen

Sets how fast the gate charges and discharges (Q_g max 55 nC, C_iss 2990 pF), and with that how fast the coil current moves from Q101 to the clamp at turn-off (di/dt). di/dt times the wiring inductance of that loop is the voltage spike on top of the clamp voltage, so R101 is chosen for di/dt, not for gate current.
- Turn-off: the gate falls from the plateau (about 0.8 V above V_th at 10.4 A, estimated from the transfer curve) to V_th with tau = (10 Ohm R_O + R101 + 1 Ohm R_G) x C_iss. With 220 Ohm, tau about 0.69 us and the current moves in about 120-190 ns: di/dt about 55-90 A/us. With 47 Ohm it was about 30-50 ns and 215-355 A/us.
- Spike L_s x di/dt with L_s about 100 nH (perfboard, about 1 nH/mm of loop plus capacitor ESL): about 5-9 V with 220 Ohm, 21-35 V with 47 Ohm. See the V_DS chain under D102/D103.
- The same di/dt in the source lead and ground wire (about 10 nH) lifts the module ground against the controller's for the same time: about 0.9 V with 220 Ohm, about 3 V with 47 Ohm, which is above the TC4427's V_IH of 2.4 V and could switch Q101 briefly back on.
- Cost: the switching edge is about 0.5-0.9 us instead of 0.15 us, and the switching loss is about 1/2 x 63 V x 10.4 A x 0.6 us = 0.2 mJ per shot. Both are negligible against a 10-50 ms pulse; the coil's own decay (0.35 ms) is set by the clamp and does not change.
- Peak gate current 12 V / 231 Ohm = about 52 mA, well below the TC4427's 1.5 A. The divider against R102 costs 2.3 % of the gate voltage (see the gate voltage chain).
- Power is negligible: about 0.7 uJ per switching event (55 nC x 12 V). A standard 0.25 W resistor is enough.
- The gate charge comes from the local 1 uF decoupling capacitor at the driver (dip about 0.1 V), not from the 12 V regulator. A whole volley takes about 0.55 uC from the 1000 uF reservoir, under 1 mV.
- Wiring: take U102's GND and J103's GND to Q101's source pin with their own wire, not through the pulse-current path.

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

### Coil clamp: D102 Vishay SB260-E3/54 + D103 Littelfuse P6KE27A (both DO-15, Mouser) - chosen

When Q101 turns off, the coil current flows drain -> D102 -> D103 -> BANK+ -> coil. D102 sets the direction; D103, a unidirectional 600 W TVS, works as a power zener and holds about 26-37 V across the coil, so the current falls almost linearly and fast. D102's cathode goes to D103's cathode. D102 is needed: without it D103 would be forward biased across the bank whenever Q101 is on. Buy 12 of each (10 + 2 spare). Mouser 625-SB260-E3 and 576-P6KE27A.

Decay (L di/dt = -(V_F + V_TVS + i R), simulated):
- The clamp sets the voltage and the coil answers with di/dt. V_TVS = V_BR + R_D x i falls from about 34 V to about 27 V as the current falls, so di/dt falls from about 43 to 23 A/ms.
- t_off about 0.34-0.36 ms over the whole V_BR tolerance, against about 2.1 ms with the Schottky alone and 0.89 ms with a 6.3 V zener.
- Below about 1 mA the TVS stops conducting; the drain then rings down to the bank voltage through the coil and C_oss (about 160 kHz), never above the clamp level. If the drain swings below 0 V, the body diode clamps it at -0.7 V.

D103, P6KE27A (Littelfuse datasheet rev. 11/20/15, ST DS0681 rev. 9 for R_D):
- V_R (stand-off) 23.1 V: not used, D103 is never reverse biased in normal operation (D102 blocks the bank voltage).
- V_BR 25.7-28.4 V at 1 mA; V_C 37.5 V at 16.3 A, so R_D = (37.5 - 28.4) / 16.3 = 0.56 Ohm and V_C at 10.4 A = 28.4 + 0.56 x 10.4 = 34.2 V.
- Temperature coefficient 0.1 %/C (typ): +7.5 % at T_j 100 C, so V_TVS up to about 36.8 V.
- Pulse: peak about 360 W, half power after 0.13 ms, about 50 mJ per shot. Fig. 2 allows about 1.5 kW at t_d 0.13 ms (about 4x margin, also after derating for a warm start); the 600 W 10/1000 us rating is about 0.87 J (about 17x). One pulse per module per volley.
- Steady state 5 W (infinite heat sink): average power is in the mW range.
- Leads 0.71-0.86 mm, fit 1.0 mm holes. Typical failure mode is a short, which falls back to a Schottky-only clamp (slower, safe).
- Polarity matters: V_BR min 25.7 V is below the bank's 28 V, so a reversed D102 or D103 would put the TVS in breakdown straight from the bank or clamp at about 1 V. Mark the cathodes on the board.

D102, SB260-E3/54 (Vishay SB220-SB260 rev. 29-Apr-2020), rechecked with the TVS:
- Reverse voltage: when Q101 is on, the bank voltage (max 28 V) is across D102. V_RRM 60 V, 2.1x margin.
- Current: 10.4 A peak, gone within 0.35 ms. I_FSM 60 A (8.3 ms).
- V_F: max 0.68 V at 2 A; fig. 3 gives about 0.85-0.9 V typical at 10 A. 1.0 V is used in the chains below.
- Heat: about 0.9 V x 1.6 mC = 1.5 mJ per shot.

Worst-case V_DS of Q101 (V_DSS 100 V, target below 0.8 x V_DSS = 80 V):

```
28 V       bank, max
 +1.0 V    D102, V_F at 10.4 A
 +36.8 V   D103 at 10.4 A, V_BR max, T_j 100 C
65.8 V     static clamp level
 +5-9 V    spike L_s x di/dt, L_s about 100 nH, R101 220 Ohm (14 V at 150 nH)
about 75 V peak (about 80 V at 150 nH)
```

With R101 at 47 Ohm the spike would be about 21-35 V (peak about 101 V). The old IRFB7437 with 47 Ohm and the Schottky alone would have reached about 53 V against its 40 V, so it would have gone into avalanche on every shot.

The spike is short (tens of ns) and small in energy (about 1/2 x L_s x I^2 = 5 uJ against E_AS 110 mJ), but it is the voltage that matters. Keep the loop Q101 drain -> D102 -> D103 -> bank capacitor -> Q101 source as short as possible. If the clamp path opens (bad solder joint), Q101 must take the whole coil energy in avalanche: about 75 mJ against E_AS 110 mJ from 25 C, so it may survive once but not repeatedly.

Coil inductance: L about 1.38 mH is an estimate, not a simulation; the coil dimensions are not final. A Wheeler estimate for the preliminary coil (252 turns, r1 5.5 mm, r2 11 mm, 15 mm long, air core) gives about 0.57 mH per coil, so 1.1-1.4 mH per pair depending on the coupling between the two coils. Only t_off and the TVS energy depend on L (both proportional); the clamp voltage, V_DS, the spike and the TVS peak power do not. The TVS has energy margin for L up to about 10x the estimate. Measure L on the first wound pair.

Verify on the first board: probe the drain with a 10x probe and a short ground spring at a reduced bank voltage (for example 12 V) before going to 24 V. The spike scales with the coil current.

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
