# VPA64

VPA64 is the VGA Planets Assistant (VPA) as a 64-bit Windows program, extended
for games on [planets.nu](https://planets.nu). The repository also holds the
tools that belong to it:

| Folder | Content |
|---|---|
| `src/vpa64` | VPA64: the sources of VPA 3.83a, ported to Free Pascal / Windows 64 bit, and the scripts that make the port (`werkzeuge/port`) |
| `src/suite` | VPA64 Suite: a console program that fetches turns, runs Randgen64 and Randmax64, starts VPA64 and uploads the turn |
| `src/randmax64` | Randmax64: Randmax 3.4 for Windows 64 bit (taxes, structures, friendly codes) |
| `src/randgen64` | Randgen64: Randgen 1.4.11 rewritten in Pascal (writes the planet lines of `randmax.ini`) |
| `c2nu` | `c2nu.pl` and `c2connect.pl`: exchange with planets.nu and PlanetsCentral, extended for VPA64 |
| `vpa64`, `randmax64`, `randgen64` | the files that go next to the programs (help, message templates, examples, descriptions) |

The first commit holds the sources the work started from (VPA 3.83a, the last
public release at <https://sourceforge.net/projects/vpa/>, Randmax 3.4,
Randgen 1.4.11, c2nu.pl). The commits after it are the port and the extensions,
so `git diff` against the first commit shows every change.

The descriptions are in German for now: [README.de.md](README.de.md),
`vpa64/LIESMICH.txt`, `src/vpa64/LIESMICH-Entwicklung.txt` (how to build).

## Not in the repository

- the programs themselves (`*.exe`) and the bundled Perl - they belong into a release package
- game data and the files with the keys of a host account (`c2nu.ini`, `c2rst.txt`, ...)

`vpa64/RESOURCE.PLN` is VPA's picture file, redrawn by the VPA team and published
with VPA under the MPL; see [LICENSES.md](LICENSES.md).

Ready-to-run packages: <https://github.com/quapla/VPA64/releases>
(the Suite package, and Perl for `c2nu.pl`/`c2connect.pl` as a separate ZIP that is
unpacked into the same folder once).

## Authors

- VPA: Alex V. Ivlev and the VPA team
- Randmax: Steffen Pietsch, Thomas Voigt; Randgen: Thomas Voigt, Hantig Dacian
- c2nu.pl, c2connect.pl: Stefan Reuther
- 64-bit rewrite 2026 by Steffen Frey and Claude.ai

Licenses: see [LICENSES.md](LICENSES.md).
