German version: LIESMICH.txt

Icon of VPA64 and the Suite
===========================
vpa64.ico      the icon (16 to 256 pixels), for shortcuts
vpa64-256.png  the same as a picture
shot.png       the VPA64 picture (640x480) from which the large sizes are cut
drafts2.py     cuts and assembles the map pieces (draft F)
drafts.py      draws the small version (draft A: range circle)
mkicon2.py     builds vpa64.ico from them (Python with Pillow and cairocffi)
vpa64.rc       resource description; vpa64.res is made from it with
   x86_64-w64-mingw32-windres --preprocessor=./pp.sh -O res -i vpa64.rc -o vpa64.res
vpa64.res is with the sources of VPA64 and the Suite and is linked in when
compiling ({$R ...}).
