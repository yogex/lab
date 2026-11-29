# Chromium proof

Captured after feature dispatch on 2026-11-29 using the committed production app and throwaway SQLite files. Each desktop image is 1440 × 900. Each phone image is 375 × 812.

- `baseline-*.png` came from the integrated shell at `451cdea47d8bd884368d83c181cbf96e627c3771`.
- `f1-candidate-*.png` came from the unmerged F1 branch at `75dcead66b8590f5dcd71c8582a5d210dfff76c4`. The capture script created three example todos and completed one.
- F2 and F3 never reached implementation. F4 parked before specification. Calendar, sign-in, two-user isolation and REST isolation screenshots are unavailable.

Run `sha256sum --check SHA256SUMS` in this folder. See `../scripts/render-proof.sh` to repeat the capture.
