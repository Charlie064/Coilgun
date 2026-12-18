# Coilgun Aircraft Launcher

A multi-stage electromagnetic launcher that accelerates an A4 paper plane, with a single 10 F supercapacitor as its
only energy source. Built in Electrical Engineering Project II at KTH by a team of four.

**Status: in development.** Modelling and circuit design are under way; assembly, firmware and tests follow in
spring 2027, with a public demo on 24 Feb 2027.

![3D model of the launcher: ten coil pairs along the rail and the paper plane on the sled](docs/launcher-3d.jpg)

## How it works

- A sled with two NdFeB magnets rides along an aluminium rail past ten modules, each with a hand-wound coil on both
  sides of the rail (a Stanton-type geometry, credit below).
- The supercapacitor (Abracon ADCM-S05R5SA106RB, 5.5 V, 10 F) feeds an MT3608 boost that charges each module's own
  capacitor bank to about 24 V, so the supercapacitor only sees a small charging current, never the coil pulse.
- A Hall sensor in each module tells an ESP32 where the sled is; the ESP32 fires that module's MOSFET through a gate
  driver and switches the coil off before the magnets pass its centre.
- A TPS63070 buck-boost keeps the 3.3 V logic alive down to about 2 V, so most of the supercapacitor's energy is usable.

## Model (MATLAB)

The rail model (`matlab/rail`) computes the coupling between the magnet and each coil from first principles: the magnet
as bands of surface current, each turn of the coil as a loop, and the mutual inductance between them from Neumann's
formula. From that it gets the flux linkage and the force constant k(x) along the rail, which drive the equations of
motion.

![Flux from each magnet through every turn of its coil as the magnets pass, x_m from -15 to 15 mm, section through both coil axes](docs/coil-flux-xm.gif)

The earlier air-core tube design (`matlab/tubular`, 6 V straight from the supercapacitor, 9 coils) is kept as the
baseline: 12.0 m/s at 17.2 % efficiency.

## Electronics (KiCad 10)

- One KiCad project per board (`hardware/coil-module`, `hardware/controller`) with its perfboard layout, and a system
  project (`hardware/system`) whose overview sheet shows the boards and the cables between them.
- Every coil module: charging diode, a bank of up to four 4700 µF capacitors, IRFB7437 MOSFET with a TC4427 gate
  driver, freewheel diode and Hall sensor. The controller carries the ESP32, the 12 V rail for the gate drivers, the
  supply, measurement and the screw terminals for all cables.
- Why each component was chosen: [hardware/component-selection.md](hardware/component-selection.md).

## Repository

```
matlab/     rail/       current model: rail geometry, coupling and k(x)
            tubular/    earlier tube design, kept as a baseline
hardware/   system/ controller/ coil-module/   KiCad projects; lib/ shared symbols and footprints
docs/                   images and the exported schematic
firmware/   coilgun/    ESP32 firmware (bring-up stage)
```

## Credits

The coil geometry, with the coils on both sides of the rail and their axes perpendicular to it, is inspired by Tom
Stanton's coilgun videos on YouTube.
