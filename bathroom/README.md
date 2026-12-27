# Bathroom

An OpenSCAD model of our bathroom (all units in cm), plus a 3D-printable dollshouse version split into parts and arranged on print plates.

![Bathroom model](bathroom.png)

![Floor plan](plan.png)

- `bathroom.scad`: full-size room model
- `dollshouse.scad`: scaled printable parts (shell, ceiling, shelf, tub, basin, toilet, radiator)
- `dollshouse/`: exported part STLs
- `plates/`: print plates built from the parts
- `tools/`: scripts to arrange plates and check them with a slicer

Run `make` to build the plates and `make check` to slice them and report warnings (needs `openscad` and Bambu Studio).

![Dollshouse assembly](dollshouse/assembly.png)
