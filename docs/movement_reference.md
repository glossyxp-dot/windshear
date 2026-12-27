# WindShear — Movement Reference

It is evident that the canonical movement research and design synthesis lives in [`MOVEMENT_RESEARCH.md`](MOVEMENT_RESEARCH.md).

This page is a redirect. Existing links to `docs/movement_reference.md` still need to work. The report covers the engine and game sources it cites, the confidence of that evidence, the locked WindShear model, corrections to movement folklore, and the tests that characterise accidental movement gains. All speed figures in the report are in metres per second (m/s).

The movement system is back and wired to the first-person view. The controller is `addons/windshear/movement/lancer_controller.gd` and the player node runs it.
