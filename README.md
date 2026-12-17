# Coilgun Aircraft Launcher

A multi-stage electromagnetic launcher that accelerates an A4 paper plane, with a single 6 V, 10 F supercapacitor as
its only energy source. Built in Electrical Engineering Project II at KTH by a team of four.

The project combines electromagnetic modelling, power electronics, embedded systems and experimental validation.
Hand-wound, iron-cored coils, each fired by an ESP32 from Hall-effect sensors, accelerate a magnetic sled along an
aluminium rail.

**Status: in development.** Modelling and circuit design are under way; hardware assembly, firmware and tests follow
in spring 2027, with a public demo on 24 Feb 2027.

![Schematic overview: power input, ESP32 and the ten coil modules](docs/schematic-overview.png)

## The task

- All launch energy comes from one supercapacitor: Abracon ADCM-S06R0SA106RB, 6.0 V, 10 F, 90 mΩ ESR (about 180 J).
- No ready-made electromechanical parts: every coil is wound by hand.
- The design must be dimensioned from models, and the measured performance compared against them.

## How it works

The sled carries two NdFeB magnets and rides along a 30 × 60 mm aluminium rail. Each module has a pair of
iron-cored coils, one on each side of the rail, with their axes perpendicular to it (a Stanton-type geometry, credit
below). When the sled reaches a module, a Hall sensor tells the ESP32 to pulse that module's coils; the pull on the
magnets accelerates the sled, and the coil switches off before the magnets pass its centre so that it does not pull them back.

Design decisions and the reasoning behind them:

| Decision | Why |
|---|---|
| Boost to about 24 V instead of driving the coils from 6 V | For a given winding volume the copper loss depends only on the ampere-turns, so the voltage only sets the current level. At 6 V the current needed (40–80 A) exceeds the supercapacitor's 15.8 A rating, and its ESR, the MOSFET and the wiring eat a large share of the energy. At 24 V with thinner wire, the share of energy that reaches the coil rises from about 72 % to about 96 %. |
| A local capacitor bank per module | Each pulse comes from the module's own bank. The supercapacitor only sees the boost's 2 A charging current (about 0.2 V dip) instead of a 15–20 A pulse. Bank energy grows with U², so a 4700 µF bank holds 1.35 J at 24 V against 85 mJ at 6 V. |
| Iron cores, magnets magnetised perpendicular to the rail | The field leaves the iron perpendicular to the pole face, so the magnets meet the strongest field head-on. The two-sided layout cancels the sideways pull on the sled. |
| TPS63070 buck-boost for the 3.3 V logic | The microcontrollers LDO would drop out at about 4.8 V and strand 36 % of the supercapacitor's energy. The buck-boost runs down to about 2 V, so about 89 % of the energy is usable. |
| Hall sensors (DRV5023) for timing, one per module | The pulse is centred on the magnet's position, not on elapsed time, so the timing adapts as the sled speeds up. The sensors' timestamps also give the speed at every stage for comparison with the model. |

## Physics model (MATLAB)

The model is built from first principles and solved numerically. It currently models the earlier air-core tube
geometry, which is the baseline the new design is measured against.

1. **Magnet as a current sheet.** A uniformly magnetised cylinder is equivalent to a surface current M × n̂ on its side.
2. **Coupling constant k = dΛ/dz.** The flux linkage Λ between the magnet and every turn of the coil, computed exactly
   from the vector potential as a triple integral (`k_exakt.m`). The same k gives both the force F = kI and the
   back-EMF ε = -kv. It is checked against a simpler magnetic-pole model (`k_factor.m`, `k_comparison.m`): the pole
   model comes out 9 % lower.
3. **Coil resistance** from the winding geometry: R = ρN(r₁ + r₂)/w².
4. **Equation of motion**, solved with `ode45` stage by stage: m dv/dt = k(U₀ - kv)/R, with one coil switched on at a
   time. Event functions stop each stage. An energy balance (U₀I = RI² + kvI) is checked in the code.

Because k is proportional to N, k is tabulated once for N = 1 and scaled per coil (`k_tabell.md`). Without the table
the ODE solver would need thousands of 0.7 s integrals.

Baseline result (tube, 6 V straight from the supercapacitor, 9 coils, magnet only): **12.0 m/s, 17.2 % efficiency**.
Sweeping the bus voltage with the winding re-sized to about 20 A gave 20.5 m/s at 24 V, which supports the boost design.

Next in the model: k(x) for the iron-cored geometry (Neumann's formula for the mutual inductance between each turn and
the magnet's equivalent current loop as a lower bound, a magnetic circuit with μᵣ = ∞ as the upper bound), the coil
inductance L, and each bank's voltage sag during the pulse.

## Electronics (KiCad 10)

A hierarchical schematic with an A3 overview sheet and one sheet per block ([full schematic, PDF](docs/schematic.pdf)):

| Sheet | Contents |
|---|---|
| Power input | Supercapacitor, T5A slow-blow fuse (6 V / 90 mΩ short circuit is about 67 A), main switch, MT3608 boost |
| MCU supply | TPS63070 buck-boost to 3.3 V |
| Coil module (×10) | Charging diode, bank, coil pair, flyback diode, IRLZ44N low-side switch, Hall sensor, bleeder resistor |
| Hall supply | PNP high-side switch so firmware can power the sensors down |
| Measurement | Dividers that let the ESP32's ADC read the supercapacitor (6 V) and the HV bus (28 V) |
| User interface | Ready LED, debounced fire button |

## Firmware (ESP32, planned)

A state machine: BOOT → CHARGING → READY → FIRING → LOGGING. During each shot the ESP32 logs the Hall timestamps and
the voltages to RAM, then writes them to flash for read-out over serial. The supercapacitor voltage works as the fuel
gauge: energy per shot is ½C(U_before² - U_after²), which gives the measured efficiency of every shot. Firing is
locked out when there is not enough energy left for another shot.

## Repository

```
matlab/      tubular/            earlier air-core tube design (discontinued, kept as reference)
               parameters.m        magnet, coil, wire, supercapacitor
               k_exakt.m           exact k(z) from the vector potential
               k_factor.m          pole-model k(z), for comparison
               k_comparison.m      plot of exact vs pole model
               coil_module.m       one coil: turns, position, resistance, k table
               coilgun.mlx         multi-stage launch simulation (ode45)
               coilgun_ett_steg.mlx single stage: force map and motion
hardware/    coilgun-circuit/    KiCad schematic
docs/        schematic.pdf       exported schematic, all sheets
firmware/    coilgun/            ESP32 firmware (bring-up stage)
```

## Credits

The coil geometry, with the coil axes perpendicular to the rail and iron-cored coils on both sides, is inspired by
Tom Stanton's coilgun videos on YouTube.
