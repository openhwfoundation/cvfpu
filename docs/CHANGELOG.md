# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](http://keepachangelog.com/en/1.0.0/) and this project adheres to [Semantic Versioning](http://semver.org/spec/v2.0.0.html).

In this sense, we interpret the "Public API" of a hardware module as its port/parameter list.
Versions of the IP in the same major relase are "pin-compatible" with each other. Minor relases are permitted to add new parameters as long as their default bindings ensure backwards compatibility.


## [1.0.0] - 2026-12-07

First release under the [OpenHW Foundation TRL-5 process](https://drive.google.com/drive/folders/1iPufM3R1HAJjBtXu56uRMKIqSabE0yI-). Verified with the [cvfpu-uvm](https://github.com/openhwfoundation/cvfpu-uvm) environment, tag `v1.0.0`.

### Added
- THMULTI DivSqrt unit from openC910: FP64, FP32, FP16 and SIMD [(#124)](https://github.com/openhwfoundation/cvfpu/pull/124), FP16ALT [(#130)](https://github.com/openhwfoundation/cvfpu/pull/130), external register enable [(#129)](https://github.com/openhwfoundation/cvfpu/pull/129)
- `DivSqrtSel` parameter of `fpnew_top` (type `divsqrt_unit_t`) to select the DivSqrt unit [(#124)](https://github.com/openhwfoundation/cvfpu/pull/124)
- `early_valid_o` output of `fpnew_top` to check for structural hazards [(#156)](https://github.com/openhwfoundation/cvfpu/pull/156)
- `ADDS` operation: add/subtract with the same source format for both operands [(#114)](https://github.com/openhwfoundation/cvfpu/pull/114)
- `vendor/README.md`: how the T-Head DivSqrt units are vendored and patched with `util/vendor.py` [(#199)](https://github.com/openhwfoundation/cvfpu/pull/199)
- README: CVFPU Validation and Verification section [(#205)](https://github.com/openhwfoundation/cvfpu/pull/205)
- `CONTRIBUTING.md` at the repository root [(#200)](https://github.com/openhwfoundation/cvfpu/pull/200)

### Changed
- `fpnew_top`: the `PulpDivsqrt` parameter is replaced by `DivSqrtSel`; default is `THMULTI` [(#124)](https://github.com/openhwfoundation/cvfpu/pull/124)
- `divsqrt_unit_t`: `TH32` and `THMULTI` keep their encodings (1 and 2); encodings 0 (formerly `PULP`) and 3 are reserved and stop elaboration with an error [(#193)](https://github.com/openhwfoundation/cvfpu/pull/193)
- FMA: leading-zero count replaced by the CVW leading-zero anticipator [(#149)](https://github.com/openhwfoundation/cvfpu/pull/149); positive and negative sums computed in parallel [(#132)](https://github.com/openhwfoundation/cvfpu/pull/132)
- [common_cells] Bump to v1.40.0 [(#194)](https://github.com/openhwfoundation/cvfpu/pull/194)
- No type casts or struct member access in parameter assignments [(#127)](https://github.com/openhwfoundation/cvfpu/pull/127)
- References updated to CVFPU and the OpenHW Foundation [(#200)](https://github.com/openhwfoundation/cvfpu/pull/200)

### Removed
- PULP DivSqrt unit: `PULP` value of `divsqrt_unit_t`, `fpnew_divsqrt_multi` and the `fpu_div_sqrt_mvp` dependency. `THMULTI` and `TH32` remain. FP8 division and square root are no longer available in any configuration [(#193)](https://github.com/openhwfoundation/cvfpu/pull/193)

### Fixed
- THMULTI DivSqrt:
  - lane synchronization when FP16ALT or FP8 are enabled [(#126)](https://github.com/openhwfoundation/cvfpu/pull/126)
  - NaN-boxing of narrower operands [(#160)](https://github.com/openhwfoundation/cvfpu/pull/160), [(#185)](https://github.com/openhwfoundation/cvfpu/pull/185), [(#189)](https://github.com/openhwfoundation/cvfpu/pull/189)
  - underflow at the subnormal/normal boundary [(#157)](https://github.com/openhwfoundation/cvfpu/pull/157)
  - width mismatch on `ct_vfdsu_top` ports [(#172)](https://github.com/openhwfoundation/cvfpu/pull/172)
  - simulation hang after flush [(#175)](https://github.com/openhwfoundation/cvfpu/pull/175)
  - named clear signals for FFLARNC [(#187)](https://github.com/openhwfoundation/cvfpu/pull/187)
- DivSqrt with external register enable [(#102)](https://github.com/openhwfoundation/cvfpu/pull/102)
- FMA:
  - handling of the new symmetric add operation [(#122)](https://github.com/openhwfoundation/cvfpu/pull/122)
  - non-normal addend in symmetric widening add [(#136)](https://github.com/openhwfoundation/cvfpu/pull/136)
  - rounding mode in underflow detection [(#137)](https://github.com/openhwfoundation/cvfpu/pull/137)
  - after-rounding underflow for narrow formats [(#190)](https://github.com/openhwfoundation/cvfpu/pull/190)
- Conversions:
  - infinity in F2F [(#140)](https://github.com/openhwfoundation/cvfpu/pull/140)
  - status flags for I2F and F2I [(#125)](https://github.com/openhwfoundation/cvfpu/pull/125)
  - sign extension after conversion and rounding [(#147)](https://github.com/openhwfoundation/cvfpu/pull/147)
  - NV flag for FP64 to INT32 rounding to `INT32_MIN` [(#164)](https://github.com/openhwfoundation/cvfpu/pull/164)
  - flags for negative FP to unsigned INT [(#167)](https://github.com/openhwfoundation/cvfpu/pull/167)
  - underflow at the subnormal/normal boundary [(#168)](https://github.com/openhwfoundation/cvfpu/pull/168)
- Not-equal compare with signaling NaNs [(#116)](https://github.com/openhwfoundation/cvfpu/pull/116)
- Missing assignment of `lane_early_out_valid_o` [(#162)](https://github.com/openhwfoundation/cvfpu/pull/162)
- `fpnew_pkg`: no fatal on unknown INT format, and `int_width` returns an integer [(#201)](https://github.com/openhwfoundation/cvfpu/pull/201)
- Compilation and tool issues: illegal Verilog `'0` [(#134)](https://github.com/openhwfoundation/cvfpu/pull/134), rounding-mode pipeline split for Verilator [(#128)](https://github.com/openhwfoundation/cvfpu/pull/128), enum static cast [(#150)](https://github.com/openhwfoundation/cvfpu/pull/150), semicolon after macro [(#198)](https://github.com/openhwfoundation/cvfpu/pull/198)

## [0.8.1] - 2023-08-30

### Fixed
- FMA underflow [(#95)](https://github.com/openhwgroup/cvfpu/pull/95)
- DivSqrt underflow [(#96)](https://github.com/openhwgroup/cvfpu/pull/96)
- Overflow flag of conversion to signed integer [(#97)](https://github.com/openhwgroup/cvfpu/pull/97)
- Erroneous trailing semicolon [(#99)](https://github.com/openhwgroup/cvfpu/pull/99)

## [0.8.0] - 2023-06-02

### Added
- Add external reg enable to slices [(#89)](https://github.com/openhwgroup/cvfpu/pull/89)
- Integrate new 32b divider [(#79)](https://github.com/openhwgroup/cvfpu/pull/79)

### Changed
- CHANGELOG.md, README.md and docs/README.md
- Moved @lucabertaccini to Authors
- Added Pasquale Davide Schiavone and Pascal Gouedo as maintainers

### Fixed
- multifmt slice uses wrong FP width for third operand [(#86)](https://github.com/openhwgroup/cvfpu/issues/86)
- Fix DivSqrt lanes synchronization [(#90)](https://github.com/openhwgroup/cvfpu/pull/90)

## [0.7.0] - 2023-03-20

### Added
- Citation file `CITATION.cff`
- Add support for RISC-V compliant classify in vectorial mode when the vector element width is at least 10 bits
- Add `mask` input signal to mask exceptions from inactive SIMD elements
- Add support for rounding toward odd (RISC-V V 1.0 compliant)

### Changed
- Code ownership to @lucabertaccini
- Fix licence headers

### Fixed
- Fix de-synchronization among vectorial lanes during variable-latency operations (`fdiv`, `fsqrt`)
- Correct sign for RDN in floating point multiplications ([#54](https://github.com/openhwgroup/cvfpu/issues/54), [#63](https://github.com/openhwgroup/cvfpu/issues/63), [#728](https://github.com/openhwgroup/cv32e40p/issues/728))
- Fix shift amount width in fma and fma_multi [(#66)](https://github.com/openhwgroup/cvfpu/pull/66)
- Fix f2i cast edge cases [(#64)](https://github.com/openhwgroup/cvfpu/pull/64)

## [0.6.6] - 2021-04-19

### Changed
- [common_cells] Bump common cells version [(#44)](https://github.com/pulp-platform/fpnew/issues/44)

## [0.6.5] - 2020-11-06

### Fixed
- [common_cells] Bump to fix compilation order

## [0.6.4] - 2020-10-05

### Fixed
- Updated dependencies for Bender and IPApproX [(#37)](https://github.com/pulp-platform/fpnew/issues/37)
- [fpu_div_sqrt_mvp] Bump for formal version number


## [0.6.3] - 2020-10-02

### Fixed
- Fix undriven signals for inactive case in `fpnew_fma_multi`
- Fix potentially uncovered case item in `fpnew_pkg`
- Undriven unused portions of signals in multi-format slices
- Undriven portions of the result for non-divisible unit width & format width in multi-format slices
- [fpu_div_sqrt_mvp] Bumped to fix signalling for underflows


## [0.6.2] - 2020-06-02

### Changed
- Number of pipeline registers in multi-format units is the maximum of all contained formats instead of the first format marked `MERGED`

### Fixed
- Typo in changelog
- Missing type cast breaking simulation in VCS [(#24)](https://github.com/pulp-platform/fpnew/issues/24)


## [0.6.1] - 2019-07-10

### Fixed
- A bug where the div/sqrt unit could lose operations in flight


## [0.6.0] - 2019-07-04

### Changed
- Pipelines are generated in the datapath modules instead of separate instances

### Fixed
- Don't care assignments to structs have been expanded for better tool support [(#14)](https://github.com/pulp-platform/fpnew/pull/14)
- Undriven busy signal in output pipeline bypass
- Typo in the documentation about the multiply operation
- Generation of merged slices when the first package format is disabled
- Potential simulation/synthesis mismatch of the UF flag
- Various linter warnings
- Documentation to reflect on updated pipeline distribution order
- [fpu_div_sqrt_mvp] Bumped to fix linter warnings
- [Bender] Fixed dependencies for Bender [(#15)](https://github.com/pulp-platform/fpnew/pull/15)

### Removed
- Currently unused modules: `fpnew_pipe*`, `fpnew_{f2i,f2f,i2f}_cast`


## [0.5.6] - 2019-06-12

### Changed
- Don't care logic value can be changed from the package now
- Default pipeline config in the package is now `BEFORE`

### Fixed
- Don't care values are assigned `'1` instead of `'X` by default


## [0.5.5] - 2019-06-02

### Fixed
- UF flag handling according to IEEE754-2008 [(#11)](https://github.com/pulp-platform/fpnew/issues/11)


## [0.5.4] - 2019-06-02

### Added
- Documentation about multi-format operations
- Extended pipelining description slightly
- Extended semantic versioning declaration in changelog

### Changed
- Updated diagrams in architecture documentation

### Fixed
- [common_cells] Bumped to fix src_files.yml bugs
- [fpu_div_sqrt_mvp] Bumped to fix linter warnings


## [0.5.3] - 2019-05-31

### Fixed
- ips_list.yml entry for updated common_cells


## [0.5.2] - 2019-05-31

### Fixed
- Internal pipeline bypass in cast unit


## [0.5.1] - 2019-05-27

### Fixed
- Include path for `common_cells` in `src_files.yml`


## [0.5.0] - 2019-05-27

### Added
- The FPU :)
- Initial Documentation

### Changed
- "Restarted" the changelog as the old one was stale

### Fixed
- Handling of exception flags for infinity operands
