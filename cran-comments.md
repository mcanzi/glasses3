## R CMD check results

0 errors | 0 warnings | 1 note

* This is a new release.

## Test environments

* local: macOS (arm64), R 4.6.2
* win-builder: R devel
* GitHub Actions: ubuntu-latest (R devel, R release, R oldrel-1),
  macos-latest (R release), windows-latest (R release)

## Comments

* 'Tobii Pro Glasses 3' and 'Tobii Pro Lab' are the names of the eye tracker
  and of the manufacturer's analysis software. The package reads the files the
  eye tracker writes and does not use or include any Tobii software. The README
  and the package help page state that the package is not affiliated with
  Tobii.
* The file formats follow the manufacturer's Developer Guide, cited in the
  Description as Tobii AB (2023). The package implements no published
  statistical method.
* The example recording in inst/extdata is simulated and holds no data from a
  real person.
