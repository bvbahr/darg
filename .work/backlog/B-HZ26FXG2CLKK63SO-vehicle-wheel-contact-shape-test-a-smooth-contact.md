---
created: 2026-12-16
---

# B-HZ26FXG2CLKK63SO Vehicle wheel contact shape: test a smooth contact proxy against the loaded, constrained wheel before choosing a shape or step rate

## Why
Box3D's cylinder at the pin is a polygonal hull of at most 32 sides with no rounding. In S3's seam spike (PR #19) a 0.375 m drum strayed 121 mm at 60 Hz and 22 mm at 240 Hz over one flat box with no seam, so a faceted wheel may hop where no seam is. Astra judged it a separate vehicle risk: measure it on the real wheel joint (W) or the 4x4 (S2, S4).

## Done-when
<!-- Optional. Write one observable outcome per line, starting each with "- ". -->

## Notes
TODO
