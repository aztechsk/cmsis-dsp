# CMSIS-DSP

Local GIT repository containing selected source files from the ARM CMSIS-DSP
library used by embedded projects targeting Cortex-M and Cortex-A cores.

The repository is maintained as a local source copy so the exact CMSIS-DSP
implementation used by the firmware can be versioned together with project
development.

## License

The CMSIS-DSP source files in this repository are licensed under the
Apache License 2.0.

Original source files retain their ARM copyright and SPDX notices.

See [LICENSE](LICENSE) for the full license text.

## Copyright

Copyright (C) ARM Limited or its affiliates.

Individual source files may contain more specific copyright years and
attribution information.

## Startup radar diagnostics (DSP-TEST-01A)

`cmsis_dsp_test()` retains the original sin/cos, CFFT1024 and dot-product
self-tests. With `CMSIS_DSP_TEST == 1`, an additional radar test is enabled
by default on ARMv7E-M (Cortex-M4/M7). Set `CMSIS_DSP_RADAR_TEST` to 0 in
`sysconf.h` to run only the original tests, or to 1 to explicitly enable the
scalar-layout radar test. The test uses the project `msg(INF, ...)` logger;
call it once from task context after logging initialization. The test is
not reentrant. It does not access hardware registers, configure hardware,
change the scheduler configuration or directly mask interrupts. Floating-point
support is provided by the existing firmware. The optional timing test uses
FreeRTOS `xTaskGetTickCount()` and `vTaskDelay(1)` between measured batches;
it does not configure any timer or DWT. Set `CMSIS_DSP_RADAR_BENCH` to 0 in
`sysconf.h` to disable timing while retaining numerical diagnostics.

FFT256 and FFT512 are exercised with zero, DC, impulse, Nyquist, on-bin
and off-bin tones. ADC tones use the current BGT60-SENSE preprocessing
(integer mean, x8 and Q15 Hamming); Q15, Q31 and F32 FFTs receive the same
preprocessed input. Q31 and F32 comparisons therefore measure FFT error,
not the benefits of higher-precision ADC preprocessing. No ARM library
implementation is modified. The original 8192-byte input and 4096-byte
output buffers are reused through typed unions, with no new large buffers
or heap allocation. The diagnostic needs additional linked code/tables and
caller task stack space; check the target map and task stack high-water mark.

Output:

- `M re im mag sq power`: raw complex Q15 input, CMSIS magnitude, CMSIS
  magnitude squared, and full unsigned 32-bit sum of squares. The extreme
  `-32768,-32768` row is observational, not a pass/fail assertion.
- `D N case hash k re,im mag sq power F32m e15x1e3/e31x1e5 pkM/P/31/F`:
  transform length; input case; numeric Q15 input hash; selected bin;
  raw Q15 complex result, magnitude, squared magnitude and direct power;
  F32 complex reference in milli-Q15 counts; maximum component errors
  over DC through Nyquist in Q15 counts scaled by 1000 (Q15) or 100000
  (Q31); peak indices for Q15 magnitude, Q15 direct power, Q31 and F32.
  The tone cases search bins 12 through 63; other cases search all
  nonnegative-frequency bins. Ties select the first bin. `A` cases are
  bin 37, `O` cases are bin 37.375; their suffix is the nominal ADC
  amplitude in LSB. `Z/DC/I/NY` bypass preprocessing. The hash identifies
  the preprocessed input, so small differences in `cosf()` can be detected.
- `DSP TIME: tick_hz=...`: actual configured RTOS tick frequency.
- `T N op rep=... ticks=...`: elapsed RTOS ticks for a batch. FFT measurements
  include copying the original typed input before each transform, since the
  RFFTs can overwrite their input. Magnitude and power measurements process
  N/2 bins (the SENSE layout). Input generation, initialization, conversion,
  logging and task delays are outside the measurement. The batch doubles from
  64 repetitions up to 4096 until at least 20 ticks elapse; `lowres` means
  the limit was reached before 20 ticks. The elapsed time includes interrupts
  and preemption, and is not an isolated CPU-cycle measurement. Average
  microseconds per operation = ticks * 1000000 / (tick_hz * rep). Timing is
  observational and never changes the test status.
- `DSP-TEST-01A: END bad=0`: all broad sanity checks passed. A `!` marks an
  out-of-tolerance case; all cases are printed before returning -5. An
  RFFT initialization failure returns -4. Weak-signal peaks and the
  standalone edge magnitude cases are deliberately diagnostic, not
  required to match a reference peak or pass exact-bit checks.

The diagnostic is not a full CMSIS-DSP qualification. In particular, its
raw Nyquist test uses +/-8192 Q15 counts, avoiding a known signed
intermediate overflow in this source version's Q31 split for the
+/-16384 vector. Multi-chirp integration and real ADC capture are separate
follow-up tests.

## Multi-chirp radar diagnostics (DSP-TEST-02)

The new section follows DSP-TEST-01A if the earlier tests succeed. Set
`CMSIS_DSP_RADAR_PIPE_TEST` to 0 to retain only DSP-TEST-01A; the new section
is enabled by default when `CMSIS_DSP_RADAR_TEST == 1`. No additional include
paths, hardware access, RTOS configuration or heap allocation are required.
The original 8192-byte work and 4096-byte reference buffers are shared with
this test. The FFT512/8-chirp and FFT256/4-chirp profiles use one synthetic
12-bit ADC chirp at a time. A different deterministic phase and noise sequence
is generated per chirp; each pipeline receives identical raw ADC codes.

Four pipelines are compared:

- `F32`: exact mean of the ADC codes (for these lengths), float Hamming,
  normalized real FFT and mean complex power. This is the target reference.
- `M15`: existing SENSE-01A integer mean, x8 Q15 scale, Q15 Hamming, RFFT,
  CMSIS Q15 magnitude and integer mean magnitude. Its 32-bit accumulator
  matches the production SENSE baseline. Reported power is the square of
  this mean magnitude converted to the common units, not mean power.
- `P15`: same Q15 preprocessing/RFFT, unsigned 32-bit complex power with
  a 64-bit sum across chirps. Reported mean power retains the fractional
  information from averaging and does not use CMSIS magnitude squared.
- `P31`: direct 12-bit to Q31 conversion using x2^18 per ADC LSB and an
  exact mean in that scale (N divides 2^18), Hamming coefficients generated
  from the float window and quantized to Q31, normalized Q31 RFFT, and
  unsigned 64-bit complex power. The centered ADC input is strictly below
  half scale, retaining headroom for the DC/Nyquist split. Each power is
  shifted right by log2(chirps) before summation to prevent overflow even
  for full-scale complex Q31 inputs; the per-chirp loss is below one unit
  in the unshifted integer power after division. No change to the CMSIS
  implementations is made.

The numerical section processes ten scenarios per profile: `ZERO` (DC
2048), `A1`, `A2`, `O1`, `A64`, `CLOSE` (64 and 32 LSB at bins 37/39),
`WEAK` (512 and 2 LSB at 37/45), `LEAK` (512 and 2 LSB at 37.375/45),
`NOISE` (64 and 2 LSB at 37/45 plus uniform integer noise in [-4,4]), and
`MAX` (2047 LSB). `A` denotes on-bin 37 and `O` denotes off-bin 37.375.
The two tone phases advance by 1/8 and 3/8 turns per chirp, respectively.
The phase and ADC quantization are synthetic; these are not measured RF
returns or claims of real-world detectability.

Output after the DSP-TEST-01A section:

- `E N power=... avg8=...`: unsigned hexadecimal 64-bit power of two
  INT32_MIN components and the eight-chirp average; both must equal 2^63.
- `E N raw=t dc=actual/expected ny=actual/expected`: Q31 FFT DC and Nyquist
  checks against direct integer sums of the preprocessed samples. Cases
  0 through 4 are all 4095, alternating 0/4095 in both polarities, one
  full-scale impulse at the center, and a half-frame step. Tolerance is
  64 Q31 output counts; imaginary components must be zero. This validates
  the selected input headroom on those cases, not unrestricted upstream FFT
  inputs. The unsafe raw +/-0.5 full-scale vector is not executed.
- `P N case mode hash pk=i/j p=a/b a/b=c/d e=v`: raw frame FNV-style hash;
  first maximum and largest bin outside its +/-2-bin neighborhood;
  their levels; levels at the two nominated tone bins (floor of fractional
  bin); and maximum absolute deviation from F32 in bins 12..63. All
  levels and errors are rounded to ADC LSB squared times 1024, using the
  FFT normalized by N, with no factor of two or coherent-gain correction.
  `M15` is squared mean magnitude in these units. The secondary index is
  not necessarily a local peak or a second reflector. Ties choose the
  first eligible positive bin, or 12 if there is none. Weak-peak selection
  and M15/P15 errors are observational. P31 must match F32 within
  3 report units + 0.01 percent of the reference at every ROI bin. Raw
  hashes must agree across all pipelines. The test does not require a weak
  reflector to exceed the noise or leakage from a strong reflector.
- `B N case k:p ...`: P31 profile around the nominated second tone (five
  bins, same power units); helps distinguish close peaks and leakage.
- `U N mode chirps=c rep=r ticks=t`: elapsed RTOS ticks for r complete
  pipeline runs, each with c chirps. The benchmark includes mean removal,
  window multiplication, FFT, magnitude/power, integration and averaging
  over all N/2 bins. Input generation, window setup, FFT initialization
  and report conversion are excluded. The same pre-generated ADC chirp
  is repeated within each measured frame to retain the existing RAM
  footprint. The runtime length/mode dispatch differs from the production
  compile-time-specialized implementation. Batches start at 4 frames and
  double up to 256 to reach 20 ticks; preemption is included and lowres
  denotes insufficient tick resolution. Time per frame is ticks * 1000 /
  (tick_hz * rep) milliseconds. F32 is a numerical reference only in this
  benchmark. `CMSIS_DSP_RADAR_BENCH == 0` disables both timing sections.
- `DSP-TEST-02: END bad=0`: numerical checks passed. Initialization failure
  returns -6; failed checks return -7. Check task stack high-water mark,
  target map and the hardware log. This remains a one-shot non-reentrant
  diagnostic for task context, not a production radar implementation.

### Report pacing (DSP-TEST-02A)

The numerical and timing tests are unchanged. To give the terminal task time
to drain queued output, the multi-chirp test pauses after its initial
header, each edge-test group, each numerical scenario and each profile's
benchmark group. The default pause is 100 ms, rounded to RTOS ticks with an
extra tick to avoid a shorter interval due to tick phase. Set
`CMSIS_DSP_RADAR_PIPE_REPORT_DELAY_MS` in `sysconf.h` to increase the pause
for a slower output path, or to 0 to disable pacing. These pauses are
outside measured intervals and do not configure hardware. They reduce
output pressure but do not guarantee delivery on a congested logger.

Unused `../ucdrv/inc` and `../ucdrv/src` include paths are removed from both
build descriptions based on the observed CrossWorks Release dependencies.
The `../sys/src` (terminal header) and `../freertos/src/inc` paths remain.
