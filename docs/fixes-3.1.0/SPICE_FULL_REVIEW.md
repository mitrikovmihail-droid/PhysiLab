# Full independent SPICE review, 2027-01-01

## Provenance and scope

- Actual Flutter transfer: [run 53127305086](https://github.com/mitrikovmihail-droid/PhysiLab/actions/runs/53127305086), format/analyze/test job 164515813726, verified successful head `e987f88a3fae4b28dfc6d97b104e01b0de6500b5`. The transfer test builds Registry and CircuitSim, exports exact decks and captures actual app voltages at the twelve synchronized instants.
- 22 numbered gzip/base64 chunks, 49,217 compressed bytes / 259,137 JSON bytes; gzip integrity and complete sequence verified. SHA256 gzip `293549b5085a6941d61fd3ea99b50f8c712099b9d345a6dd84689ca1ecb3275f`; JSON `096a62e4d9cc45374ac94b253b29bd5bfea4dd1d6fbb51309ad76bf23ddfc329`.
- Manifest 383 CircuitDemo IDs: 241 supported exports, 142 explicitly unsupported (component-model reason per ID), one exported analytical-only case `an.detector_1`, hence exactly 240 numerical comparisons. Unsupported models are **not** counted as independently SPICE-validated.
- Native libngspice 44.2, shared native API, freshly reconstructed exact UTF-8 decks; original solver settings, tolerances and same requested sample times. Run both maximum step dt/4 and dt/16. No CJO alteration, arbitrary open resistance, numerical comparison loosened, favorable-window comparison, fixture overwrite, or production model changes.

## Results

| Method / case | dt/4 | dt/16 | Status |
|---|---:|---:|---|
| Original e987f88 standard native run | 236/240 | 236/240 | both exit 1; no reference written |
| Proposed reverse-breakdown export, standard native run | 237/240 | 237/240 | both exit 1; no reference written |
| All successful candidate DC comparisons | 116/116 | 116/116 | max relative 5.10e-7 (limit 2e-6) |
| All successful candidate AC comparisons | 49/49 | 49/49 | max relative 1.19e-4 (limit 2e-4) |
| All successful candidate transient comparisons | 72/72 | 72/72 | max relative 0.00849 / 0.00886 (limit 0.01) |
| sd.tvs_0 (new equivalent native branch) | 2.29e-14 | 2.29e-14 | standard native converges |
| sd.zener_0 | 1.22e-13 | 1.22e-13 | standard native converges |
| ac.harmonics3_0 | 3.93e-6 | 4.77e-7 | standard native converges |
| me.electromagnet_1 | 4.48e-7 | 4.48e-7 | independent native event-segment method, not standard transient |
| sd.opto_1 | 2.20e-9 | same exact algebraic result | independent native OP at prescribed states, not standard transient |
| pw.bridge_1 | 8.65e-6 | 8.65e-6 | independent SciPy DAE, **not ngspice pass** |

The final three standard native failures are convergence failures, not proved app numerical discrepancies. The independent alternative methods corroborate the model at the exact samples using unchanged 1% criterion, so 240/240 numerical cases have some independent physical agreement, but **237/240 only are standard native transient/DC/AC passes**. The strict runner must remain fail-closed and must not claim an all-native release pass. Per-case diagnostic relative errors and worst comparison entries for the 237 *completed* traces are included as `SPICE_FULL_DT4.tsv` and `SPICE_FULL_DT16.tsv`; they are diagnostics, not valid release reference files.

## Reverse-breakdown correction

The previous behavior source drives an exponential abruptly through Newton at the pulse edge. For a diode with junction voltage \(v=V_j-V_k\), app reverse part is \(I_b+I_s\), with \(I_s=0.005\), normalized \(x=(-v-U_z)/(2V_T)\). For \(-40\leq x\leq80\) this is \(I_s e^x\), exactly zero below -40, and an artificial tangent extension above 80.

A native diode shifted by ideal voltage source \(U_z\), with emission \(2\times\text{ngspice44EmissionScale}\), and offset current \(I_s\) realizes the knee. Native 44.2 uses a cubic reverse approximation for \(x<-3\), with current after offset \(I_s(3/(e|x|))^3\), plus specified gmin current. The small behavioral correction subtracts that cubic and adds the app exponential/cutoff; subtracts the native \(10^{-13}\,S\) gmin current on this shifted branch. The native diode supplies the steep forward exponential (including native limiting), so this is equivalent to the app's normal-domain law, not an altered voltage threshold/capacitance/resistance. Native law probe checks x=-300,-41,-40,-20,-10, -3±1e-5, -3, -2, 0, 1, 10, 20, with exact 5mA at knee; errors near -3 ≤1.2e-14 A, x=-10 2.6e-16 A. Above 80 the native exponential is NOT the app tangent, hence every accepted native row checks actual shifted branch voltages, and AC checks actual DC bias. Missing/invalid branch metadata or x>80 is rejected; no claim outside that domain. The unchanged ordinary diode forward branch retains the previous exporter convention.

All exported cases affected by the card were independently re-run (three IDs in table). Full candidate rerun at both refinements confirmed 237 completed native calculations, including all previously 236 successful cases, with zero numerical mismatches. Remaining failures: `me.electromagnet_1` stops at 2 ms ideal contact edge; `sd.opto_1` native transient aborts at startup; `pw.bridge_1` native diode/floating-output transient aborts around 13.58 µs / 6.661 ms. No output reference written by standard runner. Python regression suite 16/16. Flutter formatter and new Dart card test require fresh Flutter CI; not claimed run on standalone cloud.

## Alternative evidence (separate diagnostic methods)

`tool/spice/alternative_refs.py` accepts only the exact three deck hashes and setup metadata above. It cannot silently be used on changed circuits. It applies exact equivalent KCL and original sample grid. Its outputs do not create standard reference JSON or alter exclusions.

- Electromagnet: ideal switch open before t0, initial coil current 0A and no other connected source; hence exact zero current until t0. Coil current continuous at close. Replace closed switch with its unchanged Ron=.001Ω in a separate segment, start it at t0 with unchanged I=0, retain 0.05H, 6Ω, 10V and leaks, simulate to original absolute stop, shift sample times. Native complete segment at both refinements. Wider centered control ramps, alternate integration schemes and B switch still abort in simultaneous native transient.
- Optocoupler: no physical energy-storage element, input pulse is only time dependence. The same two native KCL operating points supply every requested time based on prescribed control events. Native OP high/low values correspond to actual instantaneous equations. This is a memoryless algebraic reference, **not** a successful native transient.
- Bridge: use x=p-q and y=(p+q)/2 for two output nodes. With V(t)=12√2 sin(2π50t), Is=2.52nA, n=1.752, Rs=.568Ω, C=470µF, R=100Ω, G=10^-12 S, current I(z) is exact app diode terminal law with series Rs. Solve via stable Wright omega (equivalent Lambert W), including junction cutoff x<-40 and tangent x>80. Common KCL F(y)=I(V-p)+I(-p)-I(q-V)-I(q)-G(p+q)=0; derivative ≤ -2G so unique. Differential ODE C·dx/dt=I(V-p)+I(-p)-x/R-Gp, initial x=0. Solve using SciPy 1.17.0 DOP853, rtol=1e-10, atol=1e-12, maxstep original dt/div, Brent root xtol=1e-13, rtol=1e-14. 192,038 / 768,050 RHS calls; max algebraic KCL residual 1.15e-13 A; junction normalized range [-886.462,23.554] (including root trial voltages). Reference refinement relative delta 7.56e-15. Compare source and exactly n2−n3 under existing synchronized checker. Native alternatives (internal Rs, behavioral diode app law, zero-charge operating point, trap/BE/strict trtol, pivot and KLU variations, exact invertible coordinate projection) still abort. No additional leakage or parasitic capacitance was introduced.

## Reproduction

After fetching the authenticated above job's log, decode the single complete `PHYSILAB_SPICE_V1_*` stream; verify lengths, gzip CRC and SHA256; reconstruct `manifest.json`, each original `.cir` and `.json`. On the reviewed candidate, request a NEW Flutter transfer and compare actual exported deck; the three alternative deck hashes are guarded. Run:

```
python -m unittest discover -s tool/spice -p 'test_*.py'
python tool/spice/breakdown.py
python tool/spice/alternative_refs.py /path/to/bundle.json
OUT=/unique/new/export flutter test tool/spice/export.dart
python tool/spice/run.py /unique/new/export /unique/ref4.json
SPICE_MAXSTEP_DIVISOR=16 python tool/spice/run.py /unique/refined/export /unique/ref16.json
```

Standard runner must return failure and no reference if remaining three native cases remain blocked. A successful alternative result must not replace the standard checker or count as a native pass without an explicitly reviewed method policy and full provenance.
