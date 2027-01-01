# Native ngspice reference remediation — eight audit deviations

**Scope:** independent targeted verification against the original eight F12 cases, using native ngspice 44.2 (installed shared C API) and the unchanged release-candidate Dart solver sources from e1e5f589d010e042446e3ea9ef64d1e04e533bd4. The standalone harness manually reconstructs the eight catalogue netlists; it verifies the physical and numerical defect causes and candidate export. It is not a complete Flutter catalogue export, Android test, or license/hardware conformity claim.

## Exact-equivalent export changes

- Native switch `ROFF=1e309` is parsed as infinity by this tested version; native model diagnostics explicitly return `roff=inf`, `goff=0`, `ron=0.01`, `gon=100`. The ngspice source computes conductance using reciprocal resistance (https://raw.githubusercontent.com/imr/ngspice/master/src/spicelib/devices/sw/swmparam.c). The mandatory runner preflight rejects a different version, a nonzero off conductance, or changed on conductance. Verify any other ngspice version explicitly before using it. This is not a general assumption that overflow notation is portable SPICE.
- PWM starts in the Dart model's actual state at t=0 (including inverse polarity). `PULSE` is only an analog **control** waveform for the ideal native switch; a finite centered ramp gives exactly the physical threshold transition time (including the existing numerical phase bias). Duty endpoints and delay are explicit. No artificial leakage or smoothing of physical output is introduced. Native timed switches also use centred control edges. An ideal B voltage source produces the discrete pulse voltage, without finite physical output slew.
- With the old B ternary switch exporter, ngspice boost aborted at 1.1600001 ms, and SEPIC aborted at 3.59274 ps. Direct native SW with exact off conductance solved boost, but SEPIC still aborted because old control starts low whereas the app starts high. Correcting the **initial condition and phase**, not changing R/L/C or convergence tolerances, gives full-duration SEPIC convergence with CJO=0.
- ngspice 44.2 thermal factor at 300 K is 0.025851991011651636 V; app exact SI factor 0.025851999786435535 V. `N_eff=N*SI_Vt/ngspice_Vt` makes n·Vt mathematically identical, not a physical diode edit. Native preflight checks the original and normalized currents independently. Old logamp strict difference 3.37048228e-6; normalized 8.65e-10 residual consistent with small numerical gmin term. App SI constants retained. See upstream https://raw.githubusercontent.com/imr/ngspice/master/src/include/ngspice/const.h.
- No fallback that adds CJO or relaxes solver tolerances. Runner aborts on incomplete data, aborted analysis, nonfinite data, decreasing time, ambiguous coincident samples or prescribed-jump-bracketing. Reference metadata records verified solver version and refinement. A duplicate native timestamp is allowed only as a legitimate left/right limit, never chosen opportunistically at a requested sample. Existing analytical-only precision rectifier exclusion is explicitly printed, not labeled a SPICE pass.

## Native results

Relative maximum absolute node-voltage error / maximum absolute native reference voltage, all 12 requested transient times (no comparison across a prescribed edge), strict original DC 2e-6 and transient 1e-2 limits. Native ngspice used unchanged reltol=1e-6, abstol=1e-14, vntol=1e-9, gmin=1e-13 and Gear integration. Each transient ran to exact requested end, all native convergence diagnostics clean, try=0. The independent shared runner returned 8/8 fresh references at both reference maxstep dt/4 and dt/16.

| Case | Relative dt/4 | Relative dt/16 |
|---|---:|---:|
| an.logamp_1 (DC) | 8.64883e-10 | same |
| ps.disconnector_0 | 1.00808e-13 | 1.00808e-13 |
| ps.dpst_0 | 6.82282e-7 | 4.03674e-8 |
| an.amreceiver_0 | 0.000152797 | 0.002196650 |
| pw.boost_0 | 0.000387071 | 0.000386664 |
| pw.chargepump_1 | 0.001240765 | 0.001253812 |
| pw.sepic_0 | 0.004121990 | 0.004116179 |
| sd.scs_0 | 0.000851176 | 0.000839156 |

AM reference refinement changes its numerical value slightly; both references remain below unchanged 1% and the finer one is explicitly reported. No claim that error decreases monotonically for every circuit.

Standalone Dart tests ran the candidate's same timing/endpoint/diode controls and prescribed-event metadata (5 checks passed). Python strict preflight regression (4 checks passed) covers exact parameters, wrong version, nonzero off leakage, erroneous normalized current. Full Flutter control test and complete catalogue comparison still need execution by the integration worker.

## Reproduce on a complete Flutter checkout

```sh
# Existing installed ngspice CLI or installed native libngspice 44.2.
python3 tool/spice/preflight.py
python3 -m unittest discover -s tool/spice -p 'test_*.py'
flutter test test/solver/spice_export_control_test.dart
# Use a new empty scratch directory; do not overwrite historical test fixture.
OUT=/tmp/physilab-spice-fresh flutter test tool/spice/export.dart
python3 tool/spice/run.py /tmp/physilab-spice-fresh /tmp/physilab-ref4.json
REF=/tmp/physilab-ref4.json flutter test tool/spice/synchronized_test.dart
SPICE_MAXSTEP_DIVISOR=16 python3 tool/spice/run.py /tmp/physilab-spice-fresh /tmp/physilab-ref16.json
REF=/tmp/physilab-ref16.json flutter test tool/spice/synchronized_test.dart
```

Do not release or claim complete independent SPICE verification until the full fresh set and its synchronized test succeed. No CI, release branch, application code, signing or historical fixture changes in this isolated proposal.
