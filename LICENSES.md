# Licenses

The package is published under the **Mozilla Public License 2.0** (file
[LICENSE](LICENSE)), with two parts that keep the license of their authors.

| Part | License | Notes |
|---|---|---|
| VPA64 (`src/vpa64`, `vpa64`) | MPL 2.0 | VPA 3.83a was published under the MPL 1.1 (<https://sourceforge.net/projects/vpa/>); section 6.2 of the MPL 1.1 allows its use under a later version. The files that come from VPA are "Incompatible With Secondary Licenses" (MPL 2.0, section 1.5 b) - see `src/vpa64/LICENSE.txt` |
| VPA64 Suite (`src/suite`) | MPL 2.0 | `src/suite/LICENSE.txt` |
| Randmax64 (`src/randmax64`, `randmax64`) | MPL 2.0, by the current maintainer | the original authors (Steffen Pietsch, Thomas Voigt) did not state a license - see `src/randmax64/LICENSE.txt` |
| Randgen, Randgen64 (`src/randgen64`, `randgen64`) | **GNU GPL, version 2** | Randgen is GPL; Randgen64 is a translation of it and therefore stays GPL (`randgen64/COPYING`, `randgen64/licence.txt`) |
| c2nu.pl, c2connect.pl (`c2nu`) | **MIT License**, (c) Stefan Reuther | `c2nu/LICENSE-c2nu.txt`; the changes for VPA64 are under the same license |
| Perl, OpenSSL (release package only) | Artistic License / GPL, Apache 2.0 | `perl/licenses` in the package |

`vpa64/RESOURCE.PLN` (ship and planet pictures) is the picture file of VPA: the
VPA team redrew the pictures and published the file with VPA's support files
(<https://vpa.sourceforge.net/vpasupp.html>) under the MPL 1.1, like VPA itself.
It is part of VPA64 and included unchanged, under the MPL 2.0 like the rest of
VPA64 (MPL 1.1, section 6.2).
