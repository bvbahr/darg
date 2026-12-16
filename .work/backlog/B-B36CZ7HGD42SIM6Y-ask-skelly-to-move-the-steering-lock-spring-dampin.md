---
created: 2026-12-16
---

# B-B36CZ7HGD42SIM6Y Ask skelly to move the steering lock, spring, damping, rest length and drag into its content

## Why
The values skelly keeps only as code constants (MAX_STEER_RADIANS, RAYCAST_TUNING, RESISTANCE) are darg tuning content that cites them (content/vehicle_tuning.json), a copy that can drift when skelly moves (D-VI6GHHVTED4CSCEW).

## Done-when
- skelly holds each value in its content, or the owner decides darg keeps the tuning
- content/vehicle_tuning.json is dropped or its citations updated, with the pin bump and a regenerated golden if needed

## Notes
TODO
