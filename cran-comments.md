## R CMD check results

0 errors | 0 warnings | 1 note

* This is a new release.
* 'Tobii', reported as possibly misspelled in the Description, is the name of
  the manufacturer, cited as the author of the Developer Guide.

## Test environments

* local: macOS 27 (arm64), R 4.6.2
* win-builder: R devel (2026-12-10 r91053)
* GitHub Actions:
  * Ubuntu 26.04: R devel (2026-12-11 r91059), R 4.6.2 and R 4.5.3
  * macOS 26 (arm64): R 4.6.2
  * Windows Server: R 4.6.2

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
