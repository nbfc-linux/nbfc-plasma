README.md: .force
	./tools/update_readme.py README.md.in > README.md

pkgbuilds/nbfc-plasma/PKGBUILD: .force
	./tools/update_pkgbuild.py pkgbuilds/nbfc-plasma/PKGBUILD.in > pkgbuilds/nbfc-plasma/PKGBUILD

.force:
	@true