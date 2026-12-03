# WindShear — movement reference

the canonical movement research and design synthesis lives in
[`MOVEMENT_RESEARCH.md`](MOVEMENT_RESEARCH.md).

this page is a redirect because existing links to
`docs/movement_reference.md` still need to work. the report covers the engine
and game sources it cites, the confidence of that evidence, the locked
WindShear model, corrections to movement folklore, and the tests that
characterise accidental movement gains. all speed figures in the report are in
metres per second (m/s).

the movement system is back and wired to the first-person view. the controller
is `addons/windshear/movement/lancer_controller.gd` and the player node runs
it.
