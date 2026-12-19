German version: LIESMICH.txt

Perl for the VPA64 Suite
========================
Perl comes as a separate ZIP (VPA64-Suite-Perl-5.40.2.2.zip, about 13 MB) -
it is needed only once and does not change with new versions of the Suite.
Unpack it into the same folder as the Suite; then perl.exe is in
perl\perl\bin\. Without Perl only THost/PHost games with file exchange work.

This folder contains a reduced Strawberry Perl 5.40.2.2 (64 bit), only what
c2nu.pl (planets.nu) and c2connect.pl (PlanetsCentral) need: perl.exe, the
Perl core with the standard modules as well as IO::Socket::SSL,
Net::SSLeay, Mozilla::CA and OpenSSL 3.3.0 for encrypted connections.

Source: strawberry-perl-5.40.2.2-64bit-portable.zip from
https://github.com/StrawberryPerl/Perl-Dist-Strawberry/releases
(SHA1 of the original file checked: 7d7071e1a10b7ad3e7f54fc0cae407e7ce477de1).
Left out are compilers, documentation, CPAN tools and all other add-on
modules. Nothing is changed in the remaining files; the three OpenSSL/zlib
DLLs are placed next to Net\SSLeay, so that they are found without a PATH
entry.

The Suite uses this Perl by itself as long as VPA64SUITE.INI contains
"Perl=perl.exe". For a different Perl, enter its full path there.

Licenses: Perl (Artistic License / GPL), OpenSSL (Apache 2.0), zlib - see
licenses\. The runtime libraries libgcc, libstdc++ and libwinpthread come
from GCC/mingw-w64 (GPL with Runtime Library Exception or MIT/BSD).
