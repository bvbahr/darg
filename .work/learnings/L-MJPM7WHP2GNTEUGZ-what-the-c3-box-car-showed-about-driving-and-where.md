---
date: 2026-12-17
read_if:
  - tuning cornering, slides, braking or steering
  - moving the W scenarios onto the 4x4
  - a W gate fails after a fixture change
refs:
  - src/sources_tests/steering_tests.c3#the_car_slides_wide_at_the_limit
  - src/sources_tests/brake_tests.c3#the_full_pedal_locks_the_lighter_rear_alone_at_the_games_step
  - src/sources_tests/bump_tests.c3#crossed_ground_leaves_the_lightest_wheel_some_load
  - src/sources_tests/grip_tests.c3#a_patch_holds_the_corner_to_its_limit
  - src/sources_tests/tilt_tests.c3#the_car_tips_over_at_the_geometrys_angle
---

# L-MJPM7WHP2GNTEUGZ What the C3 box car showed about driving, and where W's gates are thin

## Observation
Each claim of L-ZKHGBSKAS25GP6BY that W carries, tested through C3's binding on the box car with the golden mass and the fitted wheel inertia, and where its gates are thin:
- A slide at the limit is a heavy brake: confirmed in kind, not in its figures, -17.3 degrees of side-slip over the window and 7.92 of 12 m/s lost (Goose about -20 and 8.4).
- Ackermann against parallel steering by under 7 points: confirmed, 6.9 points. The corner's curvature gate tells them apart by narrow margins: parallel reads 1.1196 of the bicycle's, 4.0 points over the bound, Ackermann 1.0503, 3.0 points under it.
- Within 1.2 % of the bicycle's curvature: not reproduced (L-72ESYVBJNE5OYXOX).
- Corners at 0.64 of the bicycle's acceleration at 6.5 m/s: confirmed in kind, 0.683 on the box car.
- The 0.5 rad lock makes the inner wheel 33.0 degrees: confirmed, 33.03, reached within 0.27 degrees.
- Independent corners leave the lightest wheel little load on crossed ground: confirmed, 0.120 of its static load at 0.08 m at the matched torque (springs' theory 0.356) and none at 0.15 m. The share depends on the drive as well as the springs: 0.241 at the box car's own throttle of 0.12, 0.0002 at 0.25; at the game's step 0.243.
- Lateral acceleration from per-step velocity changes: W5.3 and W7 measure it so; that yaw rate times speed overstates it is not tested here.
- Progressive understeer with load: left open, as there.

Further, from W's runs: the full pedal locks the lighter rear by a thin margin (the pedal at 1.048 of its grip torque as Goose forms it, 1.009 with the spin-down torque off), and the wheel's inertia moves the rolling rear right's spin share (0.732 on a uniform disc, 0.808 on the fitted boxes, Goose's 0.807). A slid stop is the solver's to the figure (0.9966 of v^2 / 2 mu g), the dive within 3 % of the whole car's prediction. The squat settles at 0.628 degrees against 0.443 predicted, inside W2.1's band with 0.065 degrees to spare, and the pitch falls with spring stiffness by less than inverse proportion. Softer springs do not raise the roll in a slide, as the bump stops carry the lean; a higher centre of mass does. A 2 mm patch is touched by the ground too, so a patch's figure is read with the occupancy beside it, and a patch of 0.5 still passes both W7.1 gates. Pomar's one-sub-step contact reference shortens W6.3's 0.08 m diagonal crossing to 0.233 s at 60 Hz, too short for a load window (0.1 s of settle and 12 samples), so it gives no share there; at the game's step the crossing lasts 0.44 s and the lightest wheel keeps 0.243. The box car tips at 43.5 to 45 degrees of bank, 0.91 to 0.94 of the rigid car's 48.02. Banked at 50 degrees it rolls right over (largest lean 179 degrees) and ends 3.9 degrees off the normal, on its wheels and still moving, so a bank's end lean alone cannot show whether the car tipped; the tilt table's verdict is the first angle whose end lean is over, as Goose's loop reads it, and Goose's comment that a lean past 60 degrees is over for good is not borne out. Thin margins: W7's side-slip a second after the patch (4.32 against 5 degrees) and W6.1's height crossings (3 at Goose's bound of 3).

## Why it matters
These are the box car's figures, not the 4x4's; S4 recomputes them on the 4x4 with the gates unchanged, and the thin margins named here are where a fixture change will show first. Slides and crossed-ground loads still argue for S5a's slip curve and the 4x4's axle beams (B-6HQ4DFTH67RYX6NT).
