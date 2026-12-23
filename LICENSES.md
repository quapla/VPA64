# Licenses

The package is published under the **Mozilla Public License 2.0** (file
[LICENSE](LICENSE)), with some parts that keep the license of their authors.

**Rewrite (C) 2026 by Steffen Frey (Quapla).** Every file of the rewrite that
was written or changed carries this notice; under the MPL 2.0 (section 3.4) it
must not be removed or altered. Since [VPA 3.64 beta1](https://sourceforge.net/projects/vpa/files/VPA/VPA%203.64%20beta1/) (2011-03-20) Steffen
Frey (Quapla) has maintained and developed VPA; VPA64 continues that work.

| Part | License | Notes |
|---|---|---|
| VPA64 (`src/vpa64`, `vpa64`) | MPL 2.0 | VPA 3.83a was published under the MPL 1.1 (<https://sourceforge.net/projects/vpa/>); section 6.2 of the MPL 1.1 allows its use under a later version. The files that come from VPA are "Incompatible With Secondary Licenses" (MPL 2.0, section 1.5 b) - see `src/vpa64/LICENSE.txt` |
| VPA64: native PHost combat (`src/vpa64/src/vpa/pvcralg.pas`) | **PCC II License Terms** (BSD-style), (c) Stefan Reuther & contributors | derived from PCC2ng; taken over through VPA-Linux - see `src/vpa64/LICENSE-PCC2.txt` |
| VPA64 4.1.73: parts derived from PCC2 / PCC2ng (friendly code list `vpa64/FCODES.TXT` and its built-in copy `phdfcode.inc` from PCC2 `specs/fcodes.cc`; PHost/THost diplomacy, PHost commands, turn signature without VPH35.DLL (`phdiplo.pas`, `phdmagic.inc`); UTIL.DAT records, experience, wormholes, Ufos (`utilext.pas`); PHost simulator set-up, movement rounding, chunnel rules, util.dat file transfer check) | **PCC II License Terms** (BSD-style), (c) Stefan Reuther & contributors | the derived places are marked in the source with the PCC2/PCC2ng file they come from - see `src/vpa64/LICENSE-PCC2.txt`; the rest of these files is MPL 2.0 |
| Turn checker c2check (`src/c2check`, `tools/specs`) | **PCC II License Terms** (BSD-style), (c) Stefan Reuther & contributors | `c2check.exe` itself is not included: its library afl ships without a licence file. The build script `src/c2check` (MPL 2.0) builds it from PCC2ng (c2ng git 1f213fc, <https://github.com/stefanreuther/c2ng>) and afl (git 09124f8, <https://github.com/stefanreuther/afl>). The ship lists in `tools/specs` come from c2ng - see `tools/LICENSE-PCC2.txt` |
| VPA64: fixes, ion storm rules, repair reports, Cyrillic help font taken from VPA-Linux | MPL 2.0 (fixes to VPA files); (c) 2026 Pablo Romano Gómez, <https://github.com/promano7/vpa-linux> | each place is marked with the VPA-Linux commit in the source; the help font comes from a public-domain Linux console font (Cyr_a8x8) |
| VPA64: small font (`src/vpa64/src/vpa/little_vpa.inc`, built into `vpa64.exe`) | **SIL Open Font License 1.1**, (c) 2025 S M Astrid Bin | made from the font Little Character; replaces the Borland font LITT - see `src/vpa64/OFL-LittleCharacter.txt`, `vpa64/OFL-LittleCharacter.txt` |
| VPA64 Suite (`src/suite`) | MPL 2.0 | `src/suite/LICENSE.txt` |
| c2nu.pl, c2connect.pl (`c2nu`) | **MIT License**, (c) Stefan Reuther | `c2nu/LICENSE-c2nu.txt`; the changes for VPA64 are under the same license |
| Perl, OpenSSL (release package only) | Artistic License / GPL, Apache 2.0 | `perl/licenses` in the package |

`vpa64/RESOURCE.PLN` (ship and planet pictures) is the picture file of VPA: the
VPA team redrew the pictures and published the file with VPA's support files
(<https://vpa.sourceforge.net/vpasupp.html>) under the MPL 1.1, like VPA itself.
It is part of VPA64 and included unchanged, under the MPL 2.0 like the rest of
VPA64 (MPL 1.1, section 6.2).

PDK (PHost Development Kit, GPL) was used only as a reference for facts (file formats, host rules); no PDK code is included.
