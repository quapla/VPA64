{ VPA64 - 64-bit rewrite 2026: changes and additions (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
{$V-}{$I-}{$PACKRECORDS 1}{$CODEALIGN VARMIN=1}{$CODEALIGN VARMAX=1}{$CODEALIGN CONSTMIN=1}{$CODEALIGN CONSTMAX=1}{$I switches.inc}
Unit TCombat;           (* The True VGA Planets Combat Simulation *)
{$A-}
{DEFINE GR_DEBUG}
{DEFINE TIMEBAR}

Interface

uses TPCompat,    AuxF,VPAData;

const   RotPic  : set of byte =
                [ 5..7,9..20,29..34,45..47,49,50,54..69,72..74,76..82,85..90,
                  92,96..105,108..110,112..114,119,120,128..136,140,
                  142,143,146,147 ];
        FliPic  : set of byte = [ 1..4,23..28,39..43,84,106,117,125,141,144 ];
        ExplPic = 51;
        SurrPic = 115;
        { VCR palette colors (default Black & White) }
        _Green  = 11;
        _Red    = 12;
        _Gray   = 13;
        _Yellow = 14;
        { PLANETS palette colors (default Black,White,Brown,LGray,LBlue,LGreen,LRed,Yellow)}
        __Gray          = 8;
        __DarkGray      = 11;
        __VeryDarkGray  = 13;

        ImgSize = 14*4*104+16; {PORT: was 104*104 div 2+6; a picture 105 wide did not fit} { 104x104 image size }

var     img     : array [LRtype] of ^IntArr;
        pal     : array [0..15,1..3] of byte;
        img256: array [0..104*104+16] of byte;

procedure convertImage(var sr; var dst:array of byte);
procedure Combat (var vcr:VCRData; Animate:boolean; speed:byte; Sounds,KeyIntr:boolean);
procedure TCombatInit (VCRPalette:boolean);
procedure TCombatFinish;
{ 4.0.29: planets.nu rules that differ from fight to fight.  The values below
  are those of every THost fight; the simulator changes them for one fight. }
const   NuTorpMiss : array [LRtype] of int = (35,35);   { torpedoes fired by this side: random 1..100 below this misses }
        NuTorpDist : array [LRtype] of int = (300,300); { torpedoes of this side fire below this distance }
        NuFtrDef   : array [LRtype] of int = (0,0);     { % of the fighter shots at this side that miss }
        NuBeamRate : array [LRtype] of int = (1,1);     { 4.1.15: charge a beam of this side gains per step }
        NuTorpRate : array [LRtype] of int = (1,1);     { charge a tube of this side gains per step }
        NuBeamKill : array [LRtype] of int = (0,0);     { crew kill factor of this side's beams, 0 = by race (Privateer 3) }
        NuCrewDef  : array [LRtype] of int = (0,0);     { % of the crew kill this side does not take }
        NuSquad    : array [LRtype] of boolean = (No,No); {4.1.19: squadron - a lost ship is replaced by the next one}
        NuShMax    : array [LRtype] of int = (100,100);   {4.1.19: highest shield of an undamaged ship (Shield Generator)}
procedure NuCombatDefaults;
{ 4.1.71: native PHost combat (PVCRALG).  caps = capabilities of the VCR file,
  phost3 = PHost 3/4 (False: PHost 2), simul = the record comes from the combat
  simulator: dd[].race is then the race and PvcrSimPlayer the player whose
  PHost options apply (0 = the first player of this race) }
const   PvcrSimPlayer : array [LRtype] of int = (0,0);
procedure CombatPHost (var vcr:VCRData; Animate:boolean; speed:byte; Sounds,KeyIntr:boolean;
                       caps:word; phost3,simul:boolean);
procedure LoadPic (lr:LRtype; pic:byte; rot,fli,truncpal,process:boolean);
procedure SetPal;
procedure EndShow (lr:LRtype; destroyed,snd:boolean; xl,yl,xr,yr:int);   {4.1.84: how a fight ends, outside of the fight}

Implementation

uses    ptcgraph,StrF,Screen,Keyboard,PVCRALG;   {4.1.71: PVCRALG}

{ 4.0a13: every wait of the combat animation is a quarter of the DOS value and
  exact (PreciseDelay); hides Delay of unit AuxF inside this unit }
procedure Delay (ms:word);
  begin
    PreciseDelay(ms/4);
  end;

{ 4.0a13: rounding of the combat formulas.  THost and PHost round a half to the
  even number (as Round does), planets.nu rounds a half up. }
function VRound (x:double) : long;
  var   r : long;
  begin
    if Addon.NU then
    begin
      r:=Trunc(x+0.5);
      if (x+0.5<0) and (r<>x+0.5) then dec(r);  { floor for negative values }
      VRound:=r;
    end
    else VRound:=Round(x);
  end;

const   SY      = 146;
        SR      = 30;
        BR      = 2;
        LY      = 416;
        LN      = 4;
        TN      = 10;
        TR      = 5;
        TY      = 391;
        FR      = 7;
        ER      = 3;
        DDelay  = 5;
        WAIT    : byte = 5*DDelay;
        TX      : array [LRType] of byte = (13,53);

type    ImArr   = array[0..103,0..103] of byte;

const   VCRpal  : array [0..3*16-1] of byte =           { VCR palette }
                      ( 0,0,0,          {0}  {Black}
                        0,0,0,          {1}  {l-1}
                        0,0,0,          {2}  {l-2}
                        0,0,0,          {3}  {l-3}
                        0,0,0,          {4}  {l-4}
                        0,0,0,          {5}  {l-5}
                        0,0,0,          {6}  {r-1}
                        0,0,0,          {7}  {r-2}      { R,B,G }
                        0,0,0,          {8}  {r-3}
                        0,0,0,          {9}  {r-4}
                        0,0,0,          {10} {r-5}
                        $0C, $0C, $37,  {11} {Green}
                        $3A, $00, $00,  {12} {Red}
                        $0B, $0B, $0B,  {13} {Gray}
                        $3C, $00, $3B,  {14} {Yellow}
                        $39, $39, $39   {15} {White}    );

        PLpal   : array [0..3*16-1] of byte =           { PLANETS.EXE palette }
                      ( $00, $00, $00,
                        $18, $00, $01,
                        $1F, $15, $16,
                        $22, $18, $1D,          { R,B,G }
                        $1C, $17, $20,
                        $12, $0E, $09,
                        $25, $03, $12,
                        $2A, $2A, $2A,
                        $14, $16, $13,
                        $00, $3E, $00,
                        $0C, $0C, $37,
                        $11, $11, $11,
                        $3A, $00, $00,
                        $0B, $0B, $0B,
                        $3C, $00, $3B,
                        $39, $39, $39 );

        (* Lemmings Gag *)

        Lemming : array [0..7,LRType,1..52] of byte =
        (
             ( (7,0,11,0,
                $00,$00,$00,$00,
{........}      $00,$00,$00,$00,        { 2 = Green = 11 = 1011 }
{..2222..}      $3C,$00,$3C,$3C,        { 0 = White = 15 = 1111 }
{..220...}      $38,$08,$38,$38,        { 1 = Red   = 12 = 1100 }
{...000..}      $1C,$1C,$1C,$1C,
{...01...}      $18,$18,$08,$08,
{...01...}      $18,$18,$08,$08,
{...01...}      $18,$18,$08,$08,
{...11...}      $18,$18,$00,$00,
{..011...}      $38,$38,$20,$20,
{...00...}      $18,$18,$18,$18,
                $00,$00,$00,$00),
               (7,0,11,0,
                $00,$00,$00,$00,
                $00,$00,$00,$00,
                $3C,$00,$3C,$3C,
                $1C,$10,$1C,$1C,
                $38,$38,$38,$38,
                $18,$18,$10,$10,
                $18,$18,$10,$10,
                $18,$18,$10,$10,
                $18,$18,$00,$00,
                $1C,$1C,$04,$04,
                $18,$18,$18,$18,
                $00,$00,$00,$00) ),
             ( (7,0,11,0,
                $00,$00,$00,$00,
{...2.2..}      $14,$00,$14,$14,
{..222...}      $38,$00,$38,$38,
{..220...}      $38,$08,$38,$38,
{...000..}      $1C,$1C,$1C,$1C,
{...01...}      $18,$18,$10,$10,
{..011...}      $38,$38,$20,$20,
{..011.0.}      $3A,$3A,$22,$22,
{...11.0.}      $1A,$1A,$02,$02,
{..11.0..}      $34,$34,$04,$04,
{..00....}      $30,$30,$30,$30,
                $00,$00,$00,$00),
               (7,0,11,0,
                $00,$00,$00,$00,
                $28,$00,$28,$28,
                $1C,$00,$1C,$1C,
                $1C,$10,$1C,$1C,
                $38,$38,$38,$38,
                $18,$18,$08,$08,
                $1C,$1C,$04,$04,
                $5C,$5C,$44,$44,
                $58,$58,$40,$40,
                $2C,$2C,$20,$20,
                $0C,$0C,$0C,$0C,
                $00,$00,$00,$00) ),
             ( (7,0,11,0,
                $00,$00,$00,$00,
{........}      $00,$00,$00,$00,
{..2.2...}      $28,$00,$28,$28,
{..222...}      $38,$00,$38,$38,
{...20...}      $18,$08,$18,$18,
{...000..}      $1C,$1C,$1C,$1C,
{..001...}      $38,$38,$30,$30,
{..011...}      $38,$38,$20,$20,
{.00111..}      $7C,$7C,$60,$60,
{..1111..}      $3C,$3C,$00,$00,
{.00..00.}      $66,$66,$66,$66,
                $00,$00,$00,$00),
               (7,0,11,0,
                $00,$00,$00,$00,
                $00,$00,$00,$00,
                $14,$00,$14,$14,
                $1C,$00,$1C,$1C,
                $18,$10,$18,$18,
                $38,$38,$38,$38,
                $1C,$1C,$0C,$0C,
                $1C,$1C,$04,$04,
                $3E,$3E,$06,$06,
                $3C,$3C,$00,$00,
                $66,$66,$66,$66,
                $00,$00,$00,$00) ),
             ( (7,0,11,0,
                $00,$00,$00,$00,
{........}      $00,$00,$00,$00,
{...22...}      $18,$00,$18,$18,
{..2202..}      $3C,$08,$3C,$3C,
{..2000..}      $3C,$1C,$3C,$3C,
{...01...}      $18,$18,$10,$10,
{...01...}      $18,$18,$10,$10,
{..011...}      $38,$38,$20,$20,
{...11...}      $18,$18,$00,$00,
{.01111..}      $7C,$7C,$40,$40,
{.0..00..}      $4C,$4C,$4C,$4C,
                $00,$00,$00,$00),
               (7,0,11,0,
                $00,$00,$00,$00,
                $00,$00,$00,$00,
                $18,$00,$18,$18,
                $3C,$10,$3C,$3C,
                $3C,$38,$3C,$3C,
                $18,$18,$08,$08,
                $18,$18,$08,$08,
                $1C,$1C,$04,$04,
                $18,$18,$00,$00,
                $3E,$3E,$02,$02,
                $32,$32,$32,$32,
                $00,$00,$00,$00) ),
             ( (7,0,11,0,
                $00,$00,$00,$00,
{........}      $00,$00,$00,$00,
{..2222..}      $3C,$00,$3C,$3C,
{..220...}      $38,$08,$38,$38,
{..2000..}      $3C,$1C,$3C,$3C,
{...01...}      $18,$18,$10,$10,
{...10...}      $18,$18,$08,$08,
{...01...}      $18,$18,$10,$10,
{...11...}      $18,$18,$00,$00,
{..011...}      $38,$38,$20,$20,
{...00...}      $18,$18,$18,$18,
                $00,$00,$00,$00),
               (7,0,11,0,
                $00,$00,$00,$00,
                $00,$00,$00,$00,
                $3C,$00,$3C,$3C,
                $1C,$10,$1C,$1C,
                $3C,$38,$3C,$3C,
                $18,$18,$08,$08,
                $18,$18,$10,$10,
                $18,$18,$08,$08,
                $18,$18,$00,$00,
                $1C,$1C,$04,$04,
                $18,$18,$18,$18,
                $00,$00,$00,$00) ),
             ( (7,0,11,0,
                $00,$00,$00,$00,
{...2.2..}      $14,$00,$14,$14,
{..222...}      $38,$00,$38,$38,
{..220...}      $38,$08,$38,$38,
{...000..}      $1C,$1C,$1C,$1C,
{...01...}      $18,$18,$10,$10,
{...10...}      $18,$18,$08,$08,
{...10.0.}      $1A,$1A,$0A,$0A,
{...11.0.}      $1A,$1A,$02,$02,
{..11.0..}      $34,$34,$04,$04,
{..00....}      $30,$30,$30,$30,
                $00,$00,$00,$00),
               (7,0,11,0,
                $00,$00,$00,$00,
                $28,$00,$28,$28,
                $1C,$00,$1C,$1C,
                $1C,$10,$1C,$1C,
                $38,$38,$38,$38,
                $18,$18,$08,$08,
                $18,$18,$10,$10,
                $58,$58,$50,$50,
                $58,$58,$40,$40,
                $2C,$2C,$20,$20,
                $0C,$0C,$0C,$0C,
                $00,$00,$00,$00) ),
             ( (7,0,11,0,
                $00,$00,$00,$00,
{........}      $00,$00,$00,$00,
{..2.2...}      $28,$00,$28,$28,
{..222...}      $38,$00,$38,$38,
{...20...}      $18,$08,$18,$18,
{...000..}      $1C,$1C,$1C,$1C,
{...10...}      $18,$18,$08,$08,
{...10...}      $18,$18,$08,$08,
{...110..}      $1C,$1C,$04,$04,
{..1111..}      $3C,$3C,$00,$00,
{.00..00.}      $66,$66,$66,$66,
                $00,$00,$00,$00),
               (7,0,11,0,
                $00,$00,$00,$00,
                $00,$00,$00,$00,
                $14,$00,$14,$14,
                $1C,$00,$1C,$1C,
                $18,$08,$18,$18,
                $38,$38,$38,$38,
                $18,$18,$10,$10,
                $18,$18,$10,$10,
                $38,$38,$20,$20,
                $3C,$3C,$00,$00,
                $66,$66,$66,$66,
                $00,$00,$00,$00) ),
             ( (7,0,11,0,
                $00,$00,$00,$00,
{........}      $00,$00,$00,$00,
{...22...}      $18,$00,$18,$18,
{..2202..}      $3C,$08,$3C,$3C,
{..2000..}      $3C,$1C,$3C,$3C,
{...01...}      $18,$18,$10,$10,
{...01...}      $18,$18,$10,$10,
{...10...}      $18,$18,$08,$08,
{...11...}      $18,$18,$00,$00,
{.01111..}      $7C,$7C,$40,$40,
{.0..00..}      $4C,$4C,$4C,$4C,
                $00,$00,$00,$00),
               (7,0,11,0,
                $00,$00,$00,$00,
                $00,$00,$00,$00,
                $18,$00,$18,$18,
                $3C,$10,$3C,$3C,
                $3C,$38,$3C,$3C,
                $18,$18,$08,$08,
                $18,$18,$08,$08,
                $18,$18,$10,$10,
                $18,$18,$00,$00,
                $3E,$3E,$02,$02,
                $32,$32,$32,$32,
                $00,$00,$00,$00) )      );

        BeamSoundBase   = 256;
        BeamSound       : array [0..10] of int = (1760,1440,1152,896,672,480,320,192,96,32,0);
        TorpSoundBase   = 1000;
        TorpSound       : array [0..10] of int = (1760,1440,1152,896,672,480,320,192,96,32,0);
        ToneFreq        : array ['@'..'H'] of int = (233,465,493,277,310,348,391,414,522);
                          { all tones are Octave 3. F is F#. @ is A from O2 }
        LemmiThemeLen   = 120;
        LemmiTheme      : array [1..LemmiThemeLen] of char =
{       'F.,F.GA,,F.,F,GAGAG,,C.,G.,G.AH,,,,AH.,G.AF,,C.,F.,F.GA,,F.,F,GAGAG.,,,,H.,HAHI,.A.AG.,G.GF,.,,,';}
        'D.,F,@D.,@.,D.,F,DE.,A.,'+
        'E.,F,GA,,.,GF.,E,DE.,@.,'+
        'D.,F.@D.,@.,D.,FEDE.,,,,'+
        'H.,G.EF.,A.AE.,F.FD,.,,,'+
        'H.,GFEF.,A.AE.,F.FD,.,,,';

        bclr    : array [LRType] of byte = (_Green,_Yellow);
        barX    : array [LRType] of int = (100,420);
        bshY    = 306;
        bdaY    = 322;
        bcrY    = 338;
        bamY    = 354;

const   RLen    = 5537; { 105x93 + palette + zero fill }
        RSize   = 5330; { 105x93 + palette }
        POffs   = 5300;

var     rbuf    : pointer;
        buf     : ^ImArr;
        x,y     : array [LRtype] of int;
        szx,szy : array [LRtype] of int;
        las     : array [LRtype,1..20,1..2] of byte; {ship lasers}
        nlas    : array [LRType] of byte;
        ftr     : array [LRtype,1..20,1..2] of byte; {fighter targets}
        fy      : array [1..20] of int;
        s       : string[79];
        x01,y01,x02,y02 : word;

const   Rand  : array [1..119] of int =
            ( $19B,$165,$216,$183,$E3, $C5, $196,$1C1,$2D8,$27,
              $1D3,$85, $2C4,$37D,$7,  $2B5,$2F8,$33A,$2B, $9A,
              $1EF,$278,$308,$362,$20B,$1D4,$294,$147,$28, $16F,
              $271,$25F,$36F,$118,$268,$244,$FC, $25C,$120,$299,
              $98, $C,  $3D8,$30E,$329,$39, $169,$1CB,$372,$8A,
              $3D9,$2FC,$331,$2F0,$EF, $3BE,$315,$2AA,$2B, $2C8,
              $21B,$F3, $1AB,$363,$2EF,$A6, $7A, $23C,$30B,$3BB,
              $232,$366,$201,$26E,$27E,$165,$80, $2B, $2DA,$DF,
              $23F,$118,$1D7,$106,$1AA,$2FD,$3DD,$3B1,$36E,{ $232,
              $1B7,$246,$2C3,$2DA,$10D,$10D,$15E,$345,$384,}$348,
              $226,$9,  $8B, $236,$143,$260,$2F8,$D0, $132,$25C,
              $64, $79, $12F,$2BB,$1C0,$396,$261,$67, $323,$2C2,
              $84, $264,$1B7,$2B8,$21, $18B,$138,$A7, $2E5  );

var     aa      : array [LRtype,1..20] of int;
                { aa    0..2    0-no fighter, 1-flying forward, 2-returning }
        dd      : array [LRtype,1..20] of int;
                { dd            fighter X coordinate }
        bb      : array [LRtype,1..20] of int;
                { bb    0..100  beam charge status }
                { VCR BUG: Only 10 beams are recharged if shld2=100 }
        cc      : array [LRtype,1..20] of int;  {* 20! DIFFERENCE WITH VCR - 10 *}
                { cc    0..100  launcher ready status }
        shpw,dam,crew,race,pic,wl,
        weaps,bays,tl,tfn,tf,launs,shld : array [LRtype] of int;
        name    : array [LRType] of str20;
        planet  : int;
        SX      : array [LRtype] of int;
        Dist    : int;
        r       : word;
        i,n     : int;
        rr      : int;
        lr      : LRType;
        Show,Beep,KeyStop       : boolean;
        SingleStep              : boolean;

procedure convertImage(var sr; var dst:array of byte);
type
        BArr = Array [0..12000] of byte;
        _BArr = ^BArr;
var
        src: _BArr;
        width,height,length,i,j,period,k,kk:word;
begin
        src:=_BArr(@sr);
        move(sr,dst,4);
        width := src^[0]+1+src^[1]*256;
        height := src^[2]+1+src^[3]*256;
        length := width*height;
        period := width div 8;
        if (width mod 8) > 0 then inc(period);
        i:=4;
        j:=4;
        while j<width*height+4 do
        begin
        k:=0;
                 for kk:=1 to width do
                 begin
                   if k<8 then inc(k)
                   else
                        begin
                                k:=1;
                                inc(i);
                        end;
                   if j+pred(kk) > length-1+4 then break;
                   dst[j+pred(kk)] :=
                        src^[i] and (256 shr k) shr (8-k)*8 +
                        src^[i+period] and (256 shr k) shr (8-k)*4 +
                        src^[i+period*2] and (256 shr k) shr (8-k)*2 +
                        src^[i+period*3] and (256 shr k) shr (8-k);
                 end;
                 inc(j,width);
                 inc(i,period*3+1);
        end;
end;

procedure GetStep;
  var   ch      : word;
  begin
    if SingleStep then
    begin
      ch:=ReadKey;
      if (ch=13) or (ch=27) then SingleStep:=Off;
    end;
  end;

function RND (k1,k2:int) : int;
  begin
    {Writeln('RND:  r=',r,' k1=',k1,' k2=',k2);}
    inc(r);
    if r>119 then r:=1;
    rr:=Trunc(((longint(Rand[r])*(k2-k1))/1000+0.5)+k1);
    {Writeln(rr);}
    RND:=rr;
  end;

procedure Lemmings (lr:LRType);
  var   x1,x2,y1,y2     : int;
        xl,yl,dxl,ddy,n : int;
        dyl             : single;
        i               : byte;
        xs,ys,yy,dy     : array [LRType] of int;
        l,nl            : LRType;
        gc,bc,theme     : byte;
        tone            : char;
  begin
    for l:=Left to Right do
    begin
      n:=1; ys[l]:=ftr[l,1,2];
      for i:=1 to 20 do
        if ftr[l,i,2]<ys[l] then
          begin ys[l]:=ftr[l,i,2]; n:=i end;
      xs[l]:=x[l]+ftr[l,n,1];
      inc(ys[l],y[l]-1);
    end;
    yy[Left]:=30; yy[Right]:=30; dy[Left]:=2; dy[Right]:=2; ddy:=-7;
    SetWriteMode(XORPut);
    SetColor(White);
{$IFDEF GR_DEBUG}
    Line(xs[Left],ys[Left],xs[Right],ys[Right]);
{$ENDIF}
    repeat
      Line(xs[Left],yy[Left],xs[Right],yy[Right]);
      Delay(13);
      if KeyPressed then begin SetWriteMode(NormalPut); Exit end;
      Line(xs[Left],yy[Left],xs[Right],yy[Right]);
      for l:=Left to Right do
      begin
        nl:=LRType(byte(l) xor 1);
        if (yy[l]>=ys[l]) and (dy[nl]>0) then
          begin dy[l]:=ddy; inc(ddy); inc(yy[nl],2) end;
        if dy[l]<2 then inc(dy[l]);
        if (yy[l]<ys[l]) or (dy[l]<0) then inc(yy[l],dy[l]);
      end;
    until (yy[Left]>=ys[Left]) and (yy[Right]>=ys[Right]);
    Line(xs[Left],ys[Left],xs[Right],ys[Right]);
    SetWriteMode(NormalPut);
    x1:=xs[LRType(byte(lr) xor 1)];
    x2:=xs[lr];
    y1:=ys[LRType(byte(lr) xor 1)];
    y2:=ys[lr];
    dxl:=IIF(x2>x1,1,-1);
    dyl:=(y2-y1)/Abs(x2-x1);
    xl:=x1; n:=0;
    gc:=1; bc:=1; theme:=0;
    repeat
      dec(gc);
      if gc=0 then
      begin
        yl:=y1+Round(dyl*n);
        if useSVGA then
        if lr=Left then
        begin
            convertImage(Lemming[7-xl and 7,Right],img256);
            PortPutPic(xl-4,yl-11,img256,NormalPut);
        end
        else
        begin
            convertImage(Lemming[xl and 7,Left],img256);
            PortPutPic(xl-4,yl-11,img256,NormalPut);
        end
        else
        if lr=Left then PortPutPic(xl-4,yl-11,Lemming[7-xl and 7,Right],NormalPut)
               else PortPutPic(xl-4,yl-11,Lemming[xl and 7,Left],NormalPut);
        Line(xs[Left],ys[Left],xs[Right],ys[Right]);
        inc(xl,dxl);
        inc(n);
        gc:=2;
      end;
      if Beep then
      begin
        dec(bc);
        if bc=0 then
        begin
          bc:=3;
          inc(theme);
          if theme>LemmiThemeLen then theme:=1;
          tone:=LemmiTheme[theme];
          if tone<>',' then
            if tone='.' then NoSound
                        else Sound(ToneFreq[tone]);
        end;
      end;
      Delay(50);
    until KeyPressed or (xl=x2+dxl);
    if Beep then NoSound;
    if KeyPressed then Exit;
    if useSVGA then
    begin
        convertImage(Lemming[xl and 7,Left],img256);
        PortPutPic(xl-4,yl-11,img256,NormalPut);
        end
        else
        PortPutPic(xl-4,yl-11,Lemming[xl and 7,Left],NormalPut);
    SetFillStyle(1,Black);
    Bar(xl-dxl-4,yl-11,xl-dxl+3,yl-1);
    if useSVGA then
    begin
        convertImage(Lemming[0,lr],img256);
        PortPutPic(xl-5*dxl-4,yl-11,img256,NormalPut);
    end
    else
            PortPutPic(xl-5*dxl-4,yl-11,Lemming[0,lr],NormalPut);
    Line(xs[Left],ys[Left],xs[Right],ys[Right]);
    Line(xs[lr],ys[lr],xs[lr],ys[lr]-15);
    SetFillStyle(1,White);
    Bar(xs[lr],ys[lr]-25,xs[lr]+15,ys[lr]-16);
  end;

{ 4.1.84: the explosion of ship lr or the boarding party on ship lr, with the pictures as they
  stand on the screen (xl,yl and xr,yr = boxes of 104 x 104); the screen is as before afterwards
  - the caller loads the picture of a destroyed ship again.  A key ends it. }
procedure Blast (x,y:int); forward;

procedure EndShow (lr:LRtype; destroyed,snd:boolean; xl,yl,xr,yr:int);
  var bg   : pointer;
      size : longint;
      i,xx,yy : int;
      sb   : boolean;
  procedure Rest (ms:int);
    var n : int;
    begin
      for n:=1 to ms div 20 do if not KeyPressed then PreciseDelay(20);
    end;
  begin
    while KeyPressed do if ReadKey=0 then ;
    sb:=Beep; Beep:=snd;
    size:=ImageSize(0,0,479,479);
    GetMem(bg,size);
    GetImage(0,0,479,479,bg^);
    x[Left]:=xl+(104-img[Left]^[1]) div 2;    y[Left]:=yl+(104-img[Left]^[2]) div 2;
    x[Right]:=xr+(104-img[Right]^[1]) div 2;  y[Right]:=yr+(104-img[Right]^[2]) div 2;
    if destroyed then
    begin
      if lr=Left then begin xx:=xl; yy:=yl end else begin xx:=xr; yy:=yr end;
      for i:=1 to 14 do                                  { hits all over the ship }
      begin
        if KeyPressed then Break;
        if Beep then Sound(100+Random(500));
        Blast(xx+20+Random(64),yy+25+Random(54));
        PreciseDelay(25);
      end;
      SetFillStyle(SolidFill,Black);
      Bar(xx,yy,xx+103,yy+103);
      LoadPic(lr,ExplPic,No,No,Yes,Yes);
      SetPal;
      if useSVGA then
      begin
        convertImage(img[lr]^,img256);
        PortPutPic(xx+(104-img[lr]^[1]) div 2,yy+(104-img[lr]^[2]) div 2,img256,NormalPut);
      end
      else PortPutPic(xx+(104-img[lr]^[1]) div 2,yy+(104-img[lr]^[2]) div 2,img[lr]^,NormalPut);
      if Beep then
        for i:=1 to 60 do begin if KeyPressed then Break; Sound(100+Random(500)); PreciseDelay(5) end;
      if Beep then NoSound;
      Rest(1200);
    end
    else begin
      Lemmings(lr);
      Rest(900);
    end;
    NoSound;
    SetWriteMode(NormalPut);
    PutImage(0,0,bg^,NormalPut);
    FreeMem(bg,size);
    Beep:=sb;
  end;

procedure Gauge (bX,bY:int; c:byte; x1,x2:int);
  begin
    x1:=bX-Min(Max(x1,0),100);
    x2:=bX-Min(Max(x2,0),100);
    if x1=x2 then Exit;
    if x1<x2 then
    begin
      SetFillStyle(1,Black);
      Bar(x1,bY,x2-1,by+9);
    end
    else begin
      SetFillStyle(1,c);
      Bar(x2,bY,x1-1,by+9);
    end;
  end;

procedure DrawShield (lr:LRType; draw:boolean);
  var   ry      : int;
        a1,a2   : int;
  begin
    if shld[lr]<=0 then Exit;
    ry:=szy[lr] div 2+10;
    if lr=Left then begin a1:=270; a2:=90 end
               else begin a1:=90; a2:=270 end;
    SetColor(IIF(draw,IIF(shld[lr]>60,_Green,IIF(shld[lr]>25,_Yellow,_Red)),Black));
    Ellipse(x[lr]+IIF(lr=Left,szx[lr],-1),y[lr]+ry-10,a1,a2,9,ry);
  end;

procedure Hit (lr:LRtype; damg,kill:int);
  var   j,k     : int;
        xs      : byte;
        s0,d0,c0: int;
  begin
    if Show then
      begin s0:=shld[lr]; d0:=dam[lr]; c0:=crew[lr] end;
    xs:=23+byte(lr)*40;
    j:=VRound(shld[lr]-(damg/(shpw[lr]+1))*80-1);
    if Show and (s0>0) and (j<=0) then DrawShield(lr,Off);
    if j<0 then
    begin
      shld[lr]:=0;
      j:=-j;
      dam[lr]:=VRound(dam[lr]+(j/(shpw[lr]+1))*80+1);
      if (lr=Right) and (planet=1) and (wl[Right]>0) and (damg>1) then
      begin
        k:=10-dam[Right] div 10;
        if k<wl[Right] then
        begin
          wl[Right]:=k;
          if Show and (weaps[Right]>0) and (k in [1..10]) then
          begin
            Clear(TX[Right]*8,25*16,639,25*16+15);
            s:=Beams[wl[lr]].name; Trim(s);
            WriteXY(TX[Right],25,Proper(weaps[Right],s)+' ('+NStr0(weaps[Right])+')');
          end;
        end;
      end;
      j:=0;
    end;
    if shld[lr]=0 then
    begin
      if (NuCrewDef[lr]>0) and ((lr=Left) or (planet=0)) then       {4.1.15}
        kill:=VRound(kill*(1-Min(NuCrewDef[lr],100)/100));
      if (lr=Left) or (planet=0) then crew[lr]:=VRound(crew[lr]-(kill/(shpw[lr]+1))*80);
      if crew[lr]<0 then crew[lr]:=0;
      if Show and ((lr=Left) or (planet=0)) then
      begin
        Str(crew[lr]:4,s);
        WriteXY(xs,21,s);
        Gauge(barX[lr],bcrY,_Yellow,c0,crew[lr]);
      end;
    end;
    shld[lr]:=j;
    if Show then
    begin
      DrawShield(lr,On);
      Str(shld[lr]:3,s);
      WriteXY(xs,19,s);
      Str(dam[lr]:3,s);
      WriteXY(xs,20,s);
      Gauge(barX[lr],bshY,_Green,s0,shld[lr]);
      Gauge(barX[lr],bdaY,_Red,d0,dam[lr]);
    end;
  end;

procedure Blast (x,y:int);
  procedure DrawBlast;
    begin
      Line(x-ER,y-ER,x+ER,y+ER);
      Line(x-ER,y+ER,x+ER,y-ER);
      Line(x,y-ER,x,y+ER);
      Line(x-ER,y,x+ER,y);
    end;
  begin
    SetWriteMode(XORPut);
    SetColor(_Red);
    DrawBlast;
    Delay(WAIT);
    DrawBlast;
    SetWriteMode(NormalPut);
  end;

procedure Beam (x1,y1,x2,y2,c,sn:int);
  var   i,dx,dy,bs,bsi  : int;
  procedure DrawBeam;
    begin
      Line(x1+(i-1)*dx,y1+(i-1)*dy,x1+i*dx,y1+i*dy);
    end;
  begin
    if not Show then Exit;
    bs:=BeamSound[sn]+BeamSoundBase;
    bsi:=bs div 20;
    SetWriteMode(XORPut);
    SetColor(c);
    dx:=(x2-x1) div LN;
    dy:=(y2-y1) div LN;
    for i:=1 to LN do
    begin
      if Beep then Sound(bs-i*bsi);
      DrawBeam;
      Delay(WAIT);
      DrawBeam;
    end;
    if Beep then NoSound;
    SetWriteMode(NormalPut);
    Blast(x2,y2);
  end;

procedure Fighter (i,x,h,c:int);
  { i - index, x - coord, h - heading (1-right, 2-left), c - color }
  var   y       : int absolute i;
  begin
    if not Show then Exit;
    SetColor(c);
    y:=fy[i];
    h:=h*2-3;
    Line(x+h,y-2,x+h,y+2);
    Line(x+h,y-2,x-h,y);
    Line(x+h,y+2,x-h,y);
  end;

procedure Laser (lr:LRtype; i:int);
  var   y,xs    : int;
  begin
    if not Show then Exit;
    xs:=104+320*byte(lr);
    y:=LY+i*3;
    SetLineStyle(0,0,2);
    SetColor(_Red);
    Line(xs,y,xs+100,y);
    SetColor(_Green);
    Line(xs,y,xs+bb[lr,i],y);
    SetLineStyle(0,0,1);
  end;

procedure Launcher (lr:LRtype; i:int);
  var   k,c     : byte;
        xs      : int;
  begin
    if not Show then Exit;
    xs:=104+320*byte(lr);
    c:=0;
    if cc[lr,i]=1 then c:=_Red;
    if cc[lr,i]=15 then c:=_Yellow;
    if byte(cc[lr,i]) in [29,30] then c:=_Green;
    if c=0 then Exit;
    SetColor(c);
    for k:=1 to TR-1 do Circle(xs-TR+i*TR*2,TY,k);
  end;

procedure Torpedo (x1,y1,x2,y2,c,sn:int);
  var   i,xx,yy,ts,tsi  : int;
  procedure DrawTorp;
    begin
      SetColor(_Red);
      Line(xx-TR,yy,xx+TR,yy);
      SetColor(c);
      Line(xx-TR+2,yy-1,xx+TR-2,yy-1);
      Line(xx-TR+2,yy+1,xx+TR-2,yy+1);
    end;
  begin
    if not Show then Exit;
    ts:=TorpSound[sn]+TorpSoundBase;
    tsi:=ts div 50;
    SetWriteMode(XORPut);
    for i:=1 to TN do
    begin
      if Beep then Sound(ts-i*tsi);
      xx:=x1+(((x2-x1)*10 div TN)*i+5) div 10;
      yy:=y1+(((y2-y1)*10 div TN)*i+5) div 10;
      DrawTorp;
      Delay(WAIT);
      DrawTorp;
    end;
    SetWriteMode(NormalPut);
    Blast(x2,y2);
{    for i:=1 to 3 do}
    if (x2>0) and (x2<639) then
      for i:=1 to WAIT*5 div 10 do
      begin
        if Beep then Sound(100+Random(500));
        Delay(5);
      end;
    if Beep then NoSound;
  end;

var     bexpl0,bkill0   : int;

procedure FireBeam (lr:LRtype; n:int);
  var   damg,kill,i     : int;
        nlr             : LRtype;
  begin
    nlr:=LRtype(byte(lr) xor 1);
    if wl[lr] in [1..10] then
    begin
      bexpl0:=Beams[wl[lr]].expl;
      bkill0:=Beams[wl[lr]].kill;
    end;
    damg:=VRound((bexpl0*bb[lr,n])/100);
    kill:=VRound((bkill0*bb[lr,n])/100);
    if NuBeamKill[lr]>0 then kill:=kill*NuBeamKill[lr]      {4.1.15}
    else if race[lr]=5 then kill:=kill*3;
    if Show then
    begin
      i:=Random(nlas[nlr])+1;
      Beam(x[lr]+las[lr,n,1],   y[lr]+las[lr,n,2],
           x[nlr]+las[nlr,i,1], y[nlr]+las[nlr,i,2], bclr[lr], wl[lr]);
      Laser(lr,n);
    end;
    Hit(nlr,damg,kill);
    bb[lr,n]:=0;
    if Show then GetStep;
  end;

procedure FireAFB (lr:LRtype; n:int);
  var   i,j,k,l : int;
        nlr     : LRtype;
  begin
    nlr:=LRtype(byte(lr) xor 1);
    j:=0;
    k:=600;                   { find closest fighter -> j }
    for i:=1 to 20 do
      if aa[nlr,i]>0 then
      begin
        l:=Abs(SX[lr]-dd[nlr,i]);
        if l<k then begin j:=i; k:=l end;
      end;
    if (j>0) and (aa[nlr,j]>0) then
    begin
      Beam(x[lr]+las[lr,n,1],y[lr]+las[lr,n,2],dd[nlr,j],fy[j],bclr[lr],wl[lr]);
      Fighter(j,dd[nlr,j],aa[nlr,j] xor 3*byte(nlr),Black);
      Laser(lr,n);
      bb[lr,n]:=0;
      aa[nlr,j]:=0;
      if Show then
      begin
        dec(tf[nlr]);
        Str(tf[nlr]:4,s);
        WriteXY(23+byte(nlr)*40,22,s);
        Gauge(barX[nlr],bamY,White,tf[nlr]+1,tf[nlr]);
        GetStep;
      end;
    end;
  end;

var     texpl0,tkill0   : int;

procedure NuCombatDefaults;
  begin
    NuTorpMiss[Left]:=35;  NuTorpMiss[Right]:=35;
    NuTorpDist[Left]:=300; NuTorpDist[Right]:=300;
    NuFtrDef[Left]:=0;     NuFtrDef[Right]:=0;
    NuBeamRate[Left]:=1;   NuBeamRate[Right]:=1;
    NuTorpRate[Left]:=1;   NuTorpRate[Right]:=1;
    NuBeamKill[Left]:=0;   NuBeamKill[Right]:=0;
    NuCrewDef[Left]:=0;    NuCrewDef[Right]:=0;
    NuSquad[Left]:=No;     NuSquad[Right]:=No;
    NuShMax[Left]:=100;    NuShMax[Right]:=100;
  end;

procedure FireTorpedo (lr:LRtype; n:byte);
  var   damg,kill,xx,yy,y0      : int;
        nlr                     : LRtype;
        yeah                    : boolean;
        i,dy,mdy                : byte;
  begin
    nlr:=LRtype(byte(lr) xor 1);
    yeah:=RND(1,100)>=NuTorpMiss[lr]; {4.0.29: was 35}
    if Show then
    begin
      y0:=SY+(n-(launs[lr]+1) div 2)*TR;
      if yeah then
      begin
        mdy:=200;
        for i:=1 to nlas[nlr] do
        begin
          dy:=Abs(y0-(y[nlr]+las[nlr,i,2]));
          if dy<mdy then
          begin
            mdy:=dy;
            xx:=x[nlr]+las[nlr,i,1];
            yy:=y[nlr]+las[nlr,i,2];
          end;
        end;
      end
      else begin
        if lr=Left then xx:=639+TR else xx:=-TR;
        yy:=SY+((tfn[lr] and 1)*2-1)*SR*2;
      end;
      Torpedo(SX[lr],y0,xx,yy,_Green,tl[lr]);
    end;
    if yeah then           { hit! }
    begin
      if tl[lr] in [1..11] then {4.0.29: Quantum}
      begin
        texpl0:=Torps[tl[lr]].expl;
        tkill0:=Torps[tl[lr]].kill;
      end;
      damg:=texpl0*2;
      kill:=tkill0*2;
      Hit(nlr,damg,kill);
    end
  end;

procedure LaunchFighter (lr:LRtype);
  var   i,j     : int;
  begin
    i:=0; j:=0;
    while (i<20) and (j=0) do
    begin
      inc(i);
      if i=9 then i:=10;
      if aa[lr,i]=0 then
      begin
        dec(tfn[lr]);
        aa[lr,i]:=1;
        dd[lr,i]:=SX[lr];
        j:=1;
        Fighter(i,dd[lr,i],1+byte(lr),bclr[lr]);
        if Show then GetStep;
      end;
    end;
  end;

procedure MoveFighters;
  var   i,j     : int;
        lr,nlr  : LRtype;
  begin
    for i:=1 to 20 do
    begin
      if aa[Left,i]<>0 then Fighter(i,dd[Left,i],aa[Left,i],Black);
      if aa[Right,i]<>0 then Fighter(i,dd[Right,i],aa[Right,i] xor 3,Black);
      if (aa[Left,i]=1) and (dd[Left,i]>SX[Right]+10) then aa[Left,i]:=2;  { turn around }
      if (aa[Right,i]=1) and (dd[Right,i]<SX[Left]-10) then aa[Right,i]:=2;
      if (aa[Left,i]=2) and (dd[Left,i]<SX[Left]) then  { land }
      begin
        aa[Left,i]:=0;
        inc(tfn[Left]);
      end;
      if (aa[Right,i]=2) and (dd[Right,i]>SX[Right]) then
      begin
        aa[Right,i]:=0;
        inc(tfn[Right]);
      end;
      if aa[Left,i]=1 then dd[Left,i]:=dd[Left,i]+4;   { move }
      if aa[Left,i]=2 then dd[Left,i]:=dd[Left,i]-4;
      if aa[Right,i]=1 then dd[Right,i]:=dd[Right,i]-4;
      if aa[Right,i]=2 then dd[Right,i]:=dd[Right,i]+4;
      if aa[Left,i]<>0 then Fighter(i,dd[Left,i],aa[Left,i],_Green);
      if aa[Right,i]<>0 then Fighter(i,dd[Right,i],aa[Right,i] xor 3,_Yellow);
    end;
    for i:=1 to 20 do           { fire at enemy ship }
    for lr:=Left to Right do
    begin
      nlr:=LRtype(byte(lr) xor 1);
      if (aa[lr,i]=1) and (Abs(dd[lr,i]-SX[nlr])<20) then
      begin
        Beam(dd[lr,i],fy[i],x[nlr]+ftr[nlr,i,1],y[nlr]+ftr[nlr,i,2],_Red,0);
        {4.0.29: elusive ships, Fed frigates: part of the fighter shots miss}
        if (NuFtrDef[nlr]<=0) or (RND(1,100)>NuFtrDef[nlr]) then Hit(nlr,2,2);
        if Show then GetStep;
      end;
    end;
    for i:=1 to 20 do                   { inter-fighter combats }
      if aa[Left,i]>0 then
        for j:=1 to 20 do
          if (aa[Right,j]>0) and (dd[Left,i]=dd[Right,j]) then
            if RND(1,200)<100 then
              begin
                Beam(dd[Right,j],fy[j],dd[Left,i],fy[i],_Red,0);
                Fighter(i,dd[Left,i],aa[Left,i],Black);
                aa[Left,i]:=0;
                if Show then
                begin
                  dec(tf[Left]);
                  Str(tf[Left]:4,s);
                  WriteXY(23,22,s);
                  Gauge(barX[Left],bamY,White,tf[Left]+1,tf[Left]);
                  GetStep;
                end;
              end
            else
              begin
                Beam(dd[Left,i],fy[i],dd[Right,j],fy[j],_Red,0);
                Fighter(j,dd[Right,j],aa[Right,j] xor 3,Black);
                aa[Right,j]:=0;
                if Show then
                begin
                  dec(tf[Right]);
                  Str(tf[Right]:4,s);
                  WriteXY(63,22,s);
                  Gauge(barX[Right],bamY,White,tf[Right]+1,tf[Right]);
                  GetStep;
                end;
              end;
  end;

procedure RechargeLasers (lr:LRtype);
  var   i       : int;
  begin
    if weaps[lr]>0 then
      for i:=1 to weaps[lr] do
      begin
        if NuBeamRate[lr]<=1 then inc(bb[lr,i],RND(0,1))
        else if bb[lr,i]<100 then inc(bb[lr,i],RND(0,1)*NuBeamRate[lr])    {4.1.15: as the planets.nu player, 101 is possible}
        else if RND(0,1)=0 then ;                                          { the random number is used all the same }
        if (bb[lr,i]>100) and (NuBeamRate[lr]<=1) then bb[lr,i]:=100 else Laser(lr,i);
      end;
  end;

procedure Battle;
  var   i,time          : int;
        d               : array [LRtype] of int;
        xx,x1,yy1,yy2   : int;
        lr              : LRtype;
        ch              : word;
        sq,sq2          : LRtype;                       {4.1.19}
        s0i,c0i         : array [LRtype] of int;
        again           : boolean;
  begin
    if Show then
    begin
      SingleStep:=Off;
{$IFDEF TIMEBAR}
      SetFillStyle(1,_Gray);
      Bar(0,475,499,479);
{$ENDIF}
      szx[Left]:=img[Left]^[1]+1;
      szx[Right]:=img[Right]^[1]+1;
      szy[Left]:=img[Left]^[2]+1;
      szy[Right]:=img[Right]^[2]+1;
      x[Left]:=SX[Left]-szx[Left] div 2;
      x[Right]:=SX[Right]-szx[Right] div 2;
      yy1:=img[Left]^[2]+1;
      yy2:=img[Right]^[2]+1;
      y[Left]:=SY-yy1 div 2;
      y[Right]:=SY-yy2 div 2;
      if yy1>yy2 then begin yy2:=y[Left]+yy1; yy1:=y[Left] end
                 else begin yy1:=y[Right]; yy2:=y[Right]+yy2 end;
      for i:=1 to 10 do
      begin
        fy[i]:=yy1-FR*i;
        fy[i+10]:=yy2+FR*i;
      end;
    end;
    time:=0;
    FillChar(aa,SizeOf(aa),0);  { don't gather them together - stack!!! }
    FillChar(bb,SizeOf(bb),0);
    FillChar(cc,SizeOf(cc),0);
    FillChar(dd,SizeOf(dd),0);
    for lr:=Left to Right do
    if shld[lr]>=100 then       { if full shield then lasers & launs are ready } {4.1.19: >=}
      for i:=1 to 20 do         {* 20! DIFFERENCE WITH VCR - 10 *}
      begin
        cc[lr,i]:=30;
        bb[lr,i]:=100;
      end;
    for lr:=Left to Right do
    for i:=1 to 10 do
    begin
      if i<=weaps[lr] then Laser(lr,i);
      if i<=launs[lr] then Launcher(lr,i);
    end;
    for lr:=Left to Right do
      if race[lr]=2 then d[lr]:=151 else d[lr]:=100;

    for lr:=Left to Right do begin s0i[lr]:=shld[lr]; c0i[lr]:=crew[lr] end;
    repeat                              {4.1.19: until no squadron can fight on}
    { finish the battle if one side is destroyed, killed, or time is out }
    while (dam[Left]<d[Left]) and (dam[Right]<d[Right]) and
          ((crew[Left]>0) and (crew[Right]>0) or (planet<>0)) and (time<2000) do
    begin
      inc(time);
      if Show then
      begin
{$IFDEF TIMEBAR}
        if time and 3=0 then
        begin
          xx:=500-time div 4;
          SetColor(Black);
          Line(xx,475,xx,479);
        end;
{$ENDIF}
        if (Show and KeyPressed) or (not Show and FastKeyPressed) then
        begin
          ch:=ReadKey;
          case ch of
            27                  : Show:=No;
            ord('1')..ord('9')  : WAIT:=(10-(ch-ord('0')))*DDelay;
            ord('-')            : if WAIT<9*DDelay then inc(WAIT,DDelay);
            ord('+')            : if WAIT>1*DDelay then dec(WAIT,DDelay);
            32                  : SingleStep:=On;
            ord('o')            : Beep:=not Beep;
          end;
        end;
      end
      else if KeyStop and FastKeyPressed then Exit;
      if Dist>30 then         { move them towards each other }
      begin
        inc(SX[Left]);
        if planet=0 then dec(SX[Right]);
      end;
      Dist:=SX[Right]-SX[Left];
      if Show then
      begin
        Str(Dist:3,s);
        WriteXY(42,17,s);
{$IFDEF GR_DEBUG}
  SetColor(_Green);
  Line(SX[Left],16*16-4,SX[Left],16*16-1);
  Line(SX[Right],16*16-4,SX[Right],16*16-1);
{$ENDIF}
        if planet=0 then xx:=(SX[Left]+SX[Right]) div 2
                    else xx:=x[Right]-10;
        x1:=Min( Max(SX[Left]-szx[Left] div 2,0) , xx-10-szx[Left] );
        if x1<>x[Left] then
        begin
          DrawShield(Left,Off);
          x[Left]:=x1;
        end;
        DrawShield(Left,On);
        if useSVGA then
        begin
          convertImage(img[Left]^,img256);
          PortPutPic(x[Left],y[Left],img256,NormalPut)
        end
    else
        PortPutPic(x[Left],y[Left],img[Left]^,NormalPut);
        if planet=0 then
        begin
          x1:=Max( Min(SX[Right]-szx[Right] div 2,640-szx[Right]) ,  xx+10 );
          if x1<>x[Right] then
          begin
            DrawShield(Right,Off);
            x[Right]:=x1;
          end;
        end;
        DrawShield(Right,On);
        if useSVGA then
        begin
          convertImage(img[Right]^,img256);
          PortPutPic(x[Right],y[Right],img256,NormalPut);
        end
    else
        PortPutPic(x[Right],y[Right],img[Right]^,NormalPut);
        Delay(WAIT);
        GetStep;
      end;

      if (weaps[Left]>0) and (Dist<200) then   { fire beams 1 at enemy }
        for i:=1 to weaps[Left] do
          if (RND(1,20)<7) and (bb[Left,i]>50) then FireBeam(Left,i);

      if weaps[Left]>0 then                { fire beams 1 at enemy fighters }
        for i:=1 to weaps[Left] do
          if (RND(1,20)<5) and (bb[Left,i]>40) then FireAFB(Left,i);

      if weaps[Right]>0 then                { fire beams 2 at enemy fighters }
        for i:=1 to weaps[Right] do
          if (RND(1,20)<5) and (bb[Right,i]>40) then FireAFB(Right,i);

      if (weaps[Right]>0) and (Dist<200) then   { fire beams 2 at enemy }
        for i:=1 to weaps[Right] do
          if (RND(1,20)<7) and (bb[Right,i]>50) then FireBeam(Right,i);

      for lr:=Left to Right do
      if (Dist<NuTorpDist[lr]) and (launs[lr]>0) and (tfn[lr]>0) then {4.0.29: was 300}    { fire torpedoes }
        for i:=1 to launs[lr] do
          if tfn[lr]>0 then
          begin
            if ((RND(1,17)<tl[lr]) and (cc[lr,i]>30)) or (cc[lr,i]>40) then
            begin
              dec(tfn[lr]);
              dec(tf[lr]);
              cc[lr,i]:=0;
              FireTorpedo(lr,i);
              if Show then
              begin
                Str(tf[lr]:4,s);
                WriteXY(23+byte(lr)*40,22,s);
                Gauge(barX[lr],bamY,White,tf[lr]+1,tf[lr]);
                GetStep;
              end;
            end;
            inc(cc[lr,i],NuTorpRate[lr]);          { recharge } {4.1.15}
            Launcher(lr,i);
          end;

      for lr:=Left to Right do
        if (bays[lr]>0) and (RND(1,20)<=bays[lr]) and (tfn[lr]>0) then LaunchFighter(lr);
      if (bays[Left]>0) or (bays[Right]>0) then MoveFighters;   {move fighters and fight}

      RechargeLasers(Left);
      RechargeLasers(Right);
    end;  { main while }
    { 4.1.19: a squadron that lost a ship goes on with the next one: one beam
      less, no damage, shield and crew as at the start, both sides back at
      their starting distance, the fighters in space return first }
    again:=No;
    if time<2000 then
    for sq:=Left to Right do
      if (not again) and NuSquad[sq] and ((sq=Left) or (planet=0)) and (weaps[sq]>1) and
         ((dam[sq]>=d[sq]) or (crew[sq]<=0)) then
      begin
        again:=Yes;
        for sq2:=Left to Right do
          for i:=1 to 20 do
            if aa[sq2,i]<>0 then
            begin
              Fighter(i,dd[sq2,i],IIF(sq2=Left,aa[sq2,i],aa[sq2,i] xor 3),Black);
              aa[sq2,i]:=0;
              inc(tfn[sq2]);
            end;
        if Show then
        begin
          Gauge(barX[sq],bshY,_Green,shld[sq],s0i[sq]);
          Gauge(barX[sq],bdaY,_Red,dam[sq],0);
          Gauge(barX[sq],bcrY,_Yellow,crew[sq],c0i[sq]);
        end;
        dec(weaps[sq]);
        dam[sq]:=0; shld[sq]:=s0i[sq]; crew[sq]:=c0i[sq];
        for i:=1 to 20 do
        begin
          if i<=weaps[sq] then bb[sq,i]:=100 else bb[sq,i]:=0;
          if i<=launs[sq] then cc[sq,i]:=30 else cc[sq,i]:=0;
        end;
        SX[Left]:=30;
        SX[Right]:=IIF(planet=0,$262,$23A);
        Dist:=SX[Right]-SX[Left];
        if Show then
        begin
          SetFillStyle(1,Black);
          Bar(0,16,639,16*17-1);
          x[Left]:=SX[Left]-szx[Left] div 2;
          x[Right]:=SX[Right]-szx[Right] div 2;
          Str(shld[sq]:3,s); WriteXY(23+byte(sq)*40,19,s);
          Str(dam[sq]:3,s);  WriteXY(23+byte(sq)*40,20,s);
          Str(crew[sq]:4,s); WriteXY(23+byte(sq)*40,21,s);
          SetLineStyle(0,0,2);
          SetColor(Black);
          Line(104+320*byte(sq),LY+(weaps[sq]+1)*3,204+320*byte(sq),LY+(weaps[sq]+1)*3);
          SetLineStyle(0,0,1);
          Clear((13+byte(sq)*40)*8,25*16,(13+byte(sq)*40)*8+26*8-1,25*16+15);
          s:=Beams[wl[sq]].name; Trim(s);
          WriteXY(13+byte(sq)*40,25,Proper(weaps[sq],s)+' ('+NStr0(weaps[sq])+')');
          for i:=1 to weaps[sq] do Laser(sq,i);
          for i:=1 to Min(launs[sq],10) do Launcher(sq,i);
        end;
      end;
    until not again;

    for lr:=Left to Right do
    begin
      for i:=1 to 20 do          { gather all remaining fighters }
        if (bays[lr]>0) and (aa[lr,i]>0) then inc(tfn[lr]);
      if (((lr=Left) or (planet=0)) and (dam[lr]>=d[lr])) or
         ((lr=Left) and (planet<>0) and (crew[Left]<=0)) then
      begin
        pic[lr]:=ExplPic;
        if Show then
        begin
          inc(x[lr],img[lr]^[1] div 2);
          LoadPic(lr,ExplPic,No,No,Yes,Yes);
          x[lr]:=x[lr]-img[lr]^[1] div 2;
          y[lr]:=SY-img[lr]^[2] div 2;
          SetPal;
        end;
      end;
      if Show then
      begin
        DrawShield(lr,Off);
        if useSVGA then
        begin
        convertImage(img[lr]^,img256);
        PortPutPic(x[lr],y[lr],img256,OrPut);
    end
    else
        PortPutPic(x[lr],y[lr],img[lr]^,OrPut);
        if Beep and (pic[lr]=ExplPic) then
        begin
          for i:=1 to 150 do
          begin
            Sound(100+Random(500));
            Delay(5);
          end;
          NoSound;
        end;
      end;
      if (time<2000) and (pic[lr]<>ExplPic) and
         ( ((crew[lr]<=0) and (dam[lr]<d[lr])) or
           ((lr=Right) and (planet<>0) and (dam[Right]>=100)) ) then
      begin                                           { not d[Right] here! }
        pic[lr]:=SurrPic;
        if Show then Lemmings(lr);
      end;
    end;
    if Show and (time>=2000) and (pic[Left]<>ExplPic) and (pic[Right]<>ExplPic) then
      WriteXY(30,17,'...to be continued...');
    if Show then ReadKey;

  end;

procedure LoadPic (lr:LRtype; pic:byte; rot,fli,truncpal,process:boolean);
  var   x,y,x1,x2,y1,y2 : word;
        i,k             : int;
        f               : file;
        buf_ofs         : word;
        rb,fb,ob,tmp    : PByte;        {PORT}
        si,di,li,base,o : longint;
        m,bt            : byte;
        c1,c2,ya,yb,bpl,nl,xx,yy,kk : longint;
  function FB0 (idx:longint) : byte;    { work buffer, 0 outside }
    begin
      if (idx<0) or (idx>=104*104) then FB0:=0 else FB0:=fb[idx];
    end;
  begin
    if (pic<=0) or (pic>151) then begin pic:=111; rot:=No end;
    if OpenFile(f,ResName,0,No) then
    begin
      Seek(f,longint(pic-1)*RLen);
      BlockRead(f,rbuf^,RSize);
      CloseData(f);
    end;
    buf_ofs := Ofs(buf^);
    {PORT: translated from assembler}
    rb:=PByte(rbuf);
    { palette: 5 colours of the picture -> colours 1..5 (left) or 6..10 (right) }
    kk:=3; if lr<>Left then kk:=3+3*5;
    for i:=0 to 3*5-1 do PByte(@pal)[kk+i]:=rb[POffs+2*i];
    ob:=PByte(img[lr]);
    if process then
    begin
      fb:=PByte(buf);
      FillChar(fb^,104*104,0);
      { 93 lines, 4 bit planes of 13 bytes (+1 unused) each, plane 0 first }
      si:=4;
      for yy:=0 to 92 do
      begin
        m:=1;
        while m<16 do
        begin
          di:=yy*104;
          for i:=0 to 12 do
          begin
            bt:=rb[si]; Inc(si);
            for kk:=7 downto 0 do
            begin
              if bt and (1 shl kk)<>0 then fb[di]:=fb[di] or m;
              Inc(di);
            end;
          end;
          Inc(si);
          m:=m shl 1;
        end;
      end;
      if truncpal then                  { colours 6..10 -> black; right ship: 1..5 -> 6..10 }
        for li:=0 to 104*104-1 do
        begin
          bt:=fb[li];
          if (bt>=6) and (bt<=10) then fb[li]:=0
          else if (lr<>Left) and (bt>=1) and (bt<=5) then fb[li]:=bt+5;
        end;
      if rot then                       { quarter turn clockwise }
      begin
        GetMem(tmp,104*104);
        Move(fb^,tmp^,104*104);
        for yy:=0 to 103 do
          for xx:=0 to 103 do fb[xx*104+(103-yy)]:=tmp[yy*104+xx];
        FreeMem(tmp,104*104);
      end;
      if fli then                       { mirror left-right }
        for yy:=0 to 103 do
          for xx:=0 to 51 do
          begin
            bt:=fb[yy*104+xx];
            fb[yy*104+xx]:=fb[yy*104+103-xx];
            fb[yy*104+103-xx]:=bt;
          end;
      if lr=Left then kk:=0 else kk:=103;       { black out the outer column }
      for yy:=0 to 103 do fb[yy*104+kk]:=0;
      { real picture edges }
      li:=0;
      while (li<104*104) and (fb[li]=0) do Inc(li);
      if li>=104*104 then li:=104*104-1;
      ya:=li div 104;
      li:=104*104-1;
      while (li>=0) and (fb[li]=0) do Dec(li);
      if li<0 then li:=0;
      yb:=li div 104;
      if ya>yb then begin kk:=ya; ya:=yb; yb:=kk end;
      c1:=104;
      for xx:=103 downto 0 do
        for yy:=0 to 103 do if fb[yy*104+xx]<>0 then c1:=xx;
      if lr=Left then Dec(c1);
      c2:=0;
      for xx:=0 to 103 do
        for yy:=0 to 103 do if fb[yy*104+xx]<>0 then c2:=xx+1;
      if lr<>Left then Inc(c2);
      c1:=c1 and 255; c2:=c2 and 255;
      if c1>c2 then begin kk:=c1; c1:=c2; c2:=kk end;
      x1:=c1; x2:=c2; y1:=ya; y2:=yb;
      { work buffer -> bitmap: per line 4 planes, plane 3 first }
      o:=4;
      base:=longint(y1)*104+x1;
      nl:=(y2-y1+1) and 255;
      bpl:=(x2-x1) shr 3+1;
      if bpl>14 then bpl:=14;
      for yy:=1 to nl do
      begin
        m:=8;
        while m>0 do
        begin
          li:=base;
          for i:=1 to bpl do
          begin
            bt:=0;
            for kk:=1 to 8 do
            begin
              bt:=bt shl 1;
              if FB0(li) and m<>0 then bt:=bt or 1;
              Inc(li);
            end;
            ob[o]:=bt; Inc(o);
          end;
          m:=m shr 1;
        end;
        Inc(base,104);
      end;
      PWord(ob)^:=x2-x1;
      PWord(ob+2)^:=y2-y1;
    end
    else begin                          { whole picture 104x93, unchanged }
      x1:=0; y1:=0; x2:=103; y2:=92;
      PWord(ob)^:=103;
      PWord(ob+2)^:=92;
      o:=4; si:=4;
      for yy:=0 to 92 do
      begin
        for kk:=3 downto 0 do
        begin
          Move(rb[si+kk*14],ob[o],13);
          Inc(o,13);
        end;
        Inc(si,4*14);
      end;
    end;
    x01:=x1; y01:=y1; x02:=x2; y02:=y2;
  end;

procedure AnalysePic (lr:LRtype; pic:byte);
  var   x,y     : longint;  {4.1.71: was word - y below 0 wrapped to 65535 (access violation)}
        i,k     : int;
        nlr     : LRType;
  begin

{$IFDEF GR_DEBUG}
    for x:=0 to 103 do
    for y:=0 to 103 do
      putpixel(x,y,buf^[y,x]);
    setcolor(white);
    rectangle(x01,y01,x02,y02);
{$ENDIF}

    nlr:=LRtype(byte(lr) xor 1);
    nlas[lr]:=Min(Max(weaps[lr],Max(weaps[nlr],launs[nlr])),20);
    if nlas[lr]>0 then
    begin
      k:=(y02-y01+1-4) div nlas[lr];
      for i:=1 to nlas[lr] do
      begin
        y:=2+i*k-k div 2;
        las[lr,i,2]:=y;
        inc(y,y01);
        if lr=Left then
        begin
          x:=x02;
          while (x>x01) and (buf^[y,x]=0) do
            begin dec(x); {$IFDEF GR_DEBUG} PutPixel(x,y,Yellow); {$ENDIF} end;
        end
        else begin
          x:=x01;
          while (x<x02) and (buf^[y,x]=0) do
            begin inc(x); {$IFDEF GR_DEBUG} PutPixel(x,y,Yellow); {$ENDIF} end;
        end;
        las[lr,i,1]:=x-x01;
      end;
    end
    else begin
      las[lr,1,1]:=(x02+x01) div 2-x01;
      las[lr,1,2]:=(y02+y01) div 2-y01;
    end;

    k:=(x02-x01-1) div 10;
    for i:=1 to 10 do
    begin
      if lr=Left then x:=x02-2-k*(i-1)
                 else x:=x01+2+k*(i-1);
      ftr[lr,i,1]:=x-x01;
      ftr[lr,i+10,1]:=x-x01;
      y:=y01;
      while (y<=y02) and (buf^[y,x]=0) do
        begin inc(y); {$IFDEF GR_DEBUG} PutPixel(x,y,LightRed); {$ENDIF} end;
      ftr[lr,i,2]:=IIF(y<=y02,y-y01,(y02-y01) div 2);
      y:=y02;
      while (y>=y01) and (buf^[y,x]=0) do
        begin dec(y); {$IFDEF GR_DEBUG} PutPixel(x,y,LightRed); {$ENDIF} end;
      ftr[lr,i+10,2]:=IIF(y>=y01,y-y01,(y02-y01) div 2);
    end;
{$IFDEF GR_DEBUG} readkey; {$ENDIF}
  end;

procedure SetPal;
  var   rgb     : array [0..255,1..3] of byte;
        pal17   : array [0..16] of byte;
        i       : int;
  begin
   {$IFDEF VPAMM}
    for i:=1 to 15 do SetRGBPalette(i, 4*pal[i,1], 4*pal[i,3], 4*pal[i,2]);
   {$ELSE}
    {PORT: the DOS code wrote the 16 colours into the VGA colour registers.
     pal holds red, blue, green with 6 bits each.}
    for i:=0 to 15 do SetRGBPalette(i, 4*pal[i,1], 4*pal[i,3], 4*pal[i,2]);
   {$ENDIF}
  end;

procedure Combat (var vcr:VCRData; Animate:boolean; speed:byte; Sounds,KeyIntr:boolean);
var     lr      : LRType;
        x       : int;
        ttt     : text;
begin
  Show:=Animate;
  Beep:=Sounds;
  KeyStop:=KeyIntr;
  WAIT:=(10-speed)*DDelay;

  planet:=vcr.planet;
  r:=vcr.K0;
  for lr:=Left to Right do
  begin
    shpw[lr]:=vcr.shpw[lr];
    dam[lr]:=vcr.dd[lr].dam;
    crew[lr]:=vcr.dd[lr].crew;
    race[lr]:=vcr.dd[lr].race;
    pic[lr]:=vcr.dd[lr].pic;
    wl[lr]:=vcr.dd[lr].wl;
    weaps[lr]:=Min(vcr.dd[lr].weaps,20);
    bays[lr]:=vcr.dd[lr].bays;
    tl[lr]:=vcr.dd[lr].tl;
    tfn[lr]:=vcr.dd[lr].tfn;
    tf[lr]:=vcr.dd[lr].tfn;
    launs[lr]:=Min(vcr.dd[lr].launs,20);
    shld[lr]:=Max(vcr.shld[lr],0);
    name[lr]:=vcr.dd[lr].name;
  end;
  if pic[Right]=0 then pic[Right]:=vcr.plnpic;
  Trim(name[Left]); LPad(name[Left],20);
  SX[Left]:=30;
  SX[Right]:=IIF(planet=0,$262,$23A);

  Dist:=SX[Right]-SX[Left];
  for lr:=Left to Right do
  begin
    i:=Max(100-dam[lr],0);
    if (NuShMax[lr]>100) and (dam[lr]<=0) then i:=NuShMax[lr];   {4.1.19}
    if i<shld[lr] then shld[lr]:=i;
  end;
  if (weaps[Left]=0) and (launs[Left]=0) and (bays[Left]=0) then shld[Left]:=0;
  if (planet=0) and (weaps[Right]=0) and (launs[Right]=0) and (bays[Right]=0) then shld[Right]:=0;
  if (planet=1) and (crew[Right]<1) then shld[Right]:=0;

  if Show then
  begin
    LoadPic(Left,pic[Left],pic[Left] in RotPic,pic[Left] in FliPic,Yes,Yes);
    AnalysePic(Left,pic[Left]);
    LoadPic(Right,pic[Right],pic[Right] in RotPic,not(pic[Right] in FliPic),Yes,Yes);
    AnalysePic(Right,pic[Right]);
    ClearDevice;
    SetPal;
    TextAttr:=White;
    WriteXY(10,0,name[Left]+'       versus       '+name[Right]);
    WriteXY(32,17,'Distance:    00');
    for lr:=Left to Right do
    begin
      x:=TX[lr];
      Str(shld[lr]:3,s);
      WriteXY(x,19,'Shield:   '+s+'% ('+NStr0(shpw[lr])+'tw)');
      Str(dam[lr]:3,s);
      WriteXY(x,20,'Damage:   '+s+'%');
      if (lr=Left) or (planet=0) then
      begin
        Str(crew[lr]:4,s);
        WriteXY(x,21,'Crew  :   '+s);
      end;
      if (tl[lr]>0) and (launs[lr] or tf[lr]>0) then
      begin
        Str(tf[lr]:4,s);
        WriteXY(x,22,'Torps :   '+s);
        s:=Torps[tl[lr]].name; Trim(s);
        WriteXY(x,23,s+Proper(launs[lr],' tube')+' ('+NStr00(launs[lr],'NTP')+')');
      end else
      if bays[lr] or tf[lr]>0 then
      begin
        Str(tf[lr]:4,s);
        WriteXY(x,22,'Fgtrs :   '+s);
        WriteXY(x,23,Proper(bays[lr],'Fighter bay')+' ('+NStr00(bays[lr],'NTP')+')');
      end;
      if weaps[lr]>0 then
      begin
        s:=Beams[wl[lr]].name; Trim(s);
        WriteXY(x,25,Proper(weaps[lr],s)+' ('+NStr0(weaps[lr])+')');
      end;
      x:=barX[lr];
      Gauge(x,bshY,_Green,0,shld[lr]);
      Gauge(x,bdaY,_Red,0,dam[lr]);
      if ((lr=Left) or (planet=0)) then Gauge(x,bcrY,_Yellow,0,crew[lr]);
      Gauge(x,bamY,White,0,tf[lr]);
    end;
  end;

  bexpl0:=0; bkill0:=0;
  texpl0:=0; tkill0:=0;
  Battle;
  if Animate then ClearDevice;

  for lr:=Left to Right do
  begin
    vcr.shld[lr]:=shld[lr];
    vcr.dd[lr].dam:=dam[lr];
    vcr.dd[lr].crew:=crew[lr];
    vcr.dd[lr].tfn:=tfn[lr];
    if NuSquad[lr] then vcr.dd[lr].weaps:=weaps[lr];      {4.1.19: ships left in the squadron}
    vcr.dd[lr].pic:=pic[lr];
  end;
end;

{ ===========================================================================
  4.1.71: native PHost combat viewer.  Taken from VPA-Linux a2c358a
  (TCOMBAT.PAS, CombatPHost and the pv* visualizer callbacks, (c) 2026 Pablo
  Romano Gomez; the parts derived from PCC2ng (c) Stefan Reuther &
  contributors, PCC II License Terms).  PVCRALG does the arithmetic, these
  callbacks only draw its state.  VPA64 changes: PortPutPic and the image
  header of VPA64, fighter rows as in the THost viewer (fy[]), beams from the
  laser points of the picture, the planet drawn as in the THost viewer (no
  planet disc), Lemmings on a capture, torpedo/fighter count of the record,
  options of the simulator (race, player, capabilities).
  Screen x = 320 + metres/100.
  =========================================================================== }

const pvMaxFtr = 50;   { = VCR_MAX_FTRS of PVCRALG }
      pvMaxWpn = 20;   { = VCR_MAX_BEAMS = VCR_MAX_TORPS of PVCRALG (and size of bb[]/cc[]) }

var   pvFX : array [TVcrSide, 0..pvMaxFtr-1] of int;  { last screen x, -1 = none }
      pvFH : array [TVcrSide, 0..pvMaxFtr-1] of int;  { heading it was drawn with }
      pvDead : array [LRtype] of boolean;             { destroyed: explosion at the end }

function pvSX (m:longint) : int;
  begin pvSX := 320 + m div 100; end;

function pvLR (side:TVcrSide) : LRtype;
  begin if side=vsLeft then pvLR:=Left else pvLR:=Right; end;

function pvFY (side:TVcrSide; track:int) : int;   { y of a fighter: the rows of the THost viewer }
  begin
    if side=vsLeft then pvFY := fy[1+(track mod 10)]
                   else pvFY := fy[11+(track mod 10)];
  end;

function pvFmt1 (t:longint; w:byte) : string;      { tenths -> 'nn.n', right aligned }
  var r : string; neg : boolean;
  begin
    neg := t<0; if neg then t:=-t;
    Str(t div 10,r); r:=r+'.'+chr(48+t mod 10);
    if neg then r:='-'+r;
    while Length(r)<w do r:=' '+r;
    pvFmt1:=r;
  end;

procedure pvDrawFighter (x,y,h,c:int);
  begin
    if not Show then Exit;
    SetColor(c); h:=h*2-3;
    Line(x+h,y-2,x+h,y+2); Line(x+h,y-2,x-h,y); Line(x+h,y+2,x-h,y);
  end;

procedure pvPutShip (lr:LRtype);
  begin
    if useSVGA then
    begin
      convertImage(img[lr]^,img256);
      PortPutPic(x[lr],y[lr],img256,NormalPut);
    end
    else PortPutPic(x[lr],y[lr],img[lr]^,NormalPut);
  end;

procedure pvRefreshAmmo (side:TVcrSide);
  var lr:LRtype; nf:int; oi:TVcrObject;
  begin
    lr:=pvLR(side); oi:=VcrObjInfo(side);
    { as PVCR: only the fighters in the bays, not those in flight }
    if oi.numBays>0 then nf:=oi.numFighters
                    else nf:=oi.numTorps;
    if Show and ((oi.numBays>0) or (oi.numLaunchers>0)) then
    begin
      Gauge(barX[lr],bamY,White,tf[lr],nf);
      Str(nf:4,s); WriteXY(23+byte(lr)*40,22,s);
    end;
    tf[lr]:=nf;
  end;

procedure pvRefreshGauges (side:TVcrSide);
  var lr:LRtype; ns,nd,nc:int;
  begin
    lr:=pvLR(side);
    ns:=VcrCurShield(side); nd:=VcrCurDamage(side); nc:=VcrCurCrew(side);
    if Show then
    begin
      DrawShield(lr,Off);
      Gauge(barX[lr],bshY,_Green,shld[lr],ns);
      Gauge(barX[lr],bdaY,_Red,dam[lr],nd);
      if (lr=Left) or (planet=0) then Gauge(barX[lr],bcrY,_Yellow,crew[lr],nc);
      shld[lr]:=ns; DrawShield(lr,On);
      WriteXY(TX[lr]+8,19, pvFmt1(VcrCurShieldT(side),5));
      WriteXY(TX[lr]+8,20, pvFmt1(VcrCurDamageT(side),5));
      if (lr=Left) or (planet=0) then WriteXY(TX[lr]+8,21, pvFmt1(VcrCurCrewT(side),6));
    end;
    shld[lr]:=ns; dam[lr]:=nd; crew[lr]:=nc;
  end;

procedure pvShipPoint (lr:LRtype; var px,py:int);   { a laser point of the picture }
  var i:int;
  begin
    if nlas[lr]>0 then
    begin
      i:=Random(nlas[lr])+1;
      px:=x[lr]+las[lr,i,1]; py:=y[lr]+las[lr,i,2];
    end
    else begin px:=pvSX(VcrObjectX(TVcrSide(byte(lr)))); py:=SY end;
  end;

{ --- the 8 events of the visualizer (TVcrVisualizer of PVCRALG) --- }

procedure pvStartFighter (side:TVcrSide; track:int);
  begin
    pvFX[side,track]:=-1;
    pvRefreshAmmo(side);
  end;

procedure pvLandFighter (side:TVcrSide; track:int);
  begin
    if pvFX[side,track]>=0 then pvDrawFighter(pvFX[side,track],pvFY(side,track),pvFH[side,track],Black);
    pvFX[side,track]:=-1;
    pvRefreshAmmo(side);
  end;

procedure pvKillFighter (side:TVcrSide; track:int);
  begin
    if pvFX[side,track]>=0 then
    begin
      pvDrawFighter(pvFX[side,track],pvFY(side,track),pvFH[side,track],Black);
      if Show then Blast(pvFX[side,track],pvFY(side,track));
    end;
    pvFX[side,track]:=-1;
    pvRefreshAmmo(side);
  end;

procedure pvFireBeam (side:TVcrSide; track,target,hit,damage,kill:int);
  var opp:TVcrSide; x1,y1,x2,y2,c:int;
  begin
    if side=vsLeft then opp:=vsRight else opp:=vsLeft;
    if Show then
    begin
      if track<0 then pvShipPoint(pvLR(side),x1,y1)
                 else begin x1:=pvSX(VcrFighterX(side,track)); y1:=pvFY(side,track); end;
      if target<0 then pvShipPoint(pvLR(opp),x2,y2)
                  else begin x2:=pvSX(VcrFighterX(opp,target)); y2:=pvFY(opp,target); end;
      if track>=0 then c:=_Red else if hit>0 then c:=bclr[pvLR(side)] else c:=_Gray;
      if track<0 then Beam(x1,y1,x2,y2,c,wl[pvLR(side)]) else Beam(x1,y1,x2,y2,c,0);
    end;
    if (hit>0) and (target<0) then pvRefreshGauges(opp);
  end;

procedure pvFireTorpedo (side:TVcrSide; hit,launcher:int);
  var opp:TVcrSide; lr:LRtype; x1,y1,x2,y2:int;
  begin
    if side=vsLeft then opp:=vsRight else opp:=vsLeft;
    lr:=pvLR(side);
    if Show then
    begin
      x1:=pvSX(VcrObjectX(side)); y1:=SY+(launcher+1-(launs[lr]+1) div 2)*TR;
      if hit>=0 then pvShipPoint(pvLR(opp),x2,y2)
      else begin
        if lr=Left then x2:=639+TR else x2:=-TR;
        y2:=SY+((launcher and 1)*2-1)*SR*2;
      end;
      Torpedo(x1,y1,x2,y2,_Green,Min(Max(tl[lr],0),10));
    end;
    if hit>=0 then pvRefreshGauges(opp);
    pvRefreshAmmo(side);
  end;

procedure pvKillObject (side:TVcrSide);
  var i:int;
  begin
    pvDead[pvLR(side)]:=true;
    if Show and Beep then
    begin
      for i:=1 to 150 do begin Sound(100+Random(500)); Delay(5); end;
      NoSound;
    end;
  end;

procedure pvUpdateBeam (side:TVcrSide; id:int);
  var lr:LRtype;
  begin
    if (id<0) or (id>=pvMaxWpn) then Exit;
    lr:=pvLR(side);
    bb[lr,id+1]:=Min(VcrBeamStatus(side,id) div 10,100);
    Laser(lr,id+1);
  end;

procedure pvUpdateLauncher (side:TVcrSide; id:int);
  var lr:LRtype; step:int;
  begin
    if (id<0) or (id>=pvMaxWpn) then Exit;
    lr:=pvLR(side);
    case VcrLauncherStatus(side,id) of
      0..499   : step:=1;
      500..999 : step:=15;
      else       step:=30;
    end;
    if cc[lr,id+1]=step then Exit;
    cc[lr,id+1]:=step;
    Launcher(lr,id+1);
  end;

procedure pvDrawWeapons;
  var side:TVcrSide; oi:TVcrObject; i:int;
  begin
    FillChar(bb,SizeOf(bb),0);
    FillChar(cc,SizeOf(cc),0);
    for side:=vsLeft to vsRight do
    begin
      oi:=VcrObjInfo(side);
      for i:=0 to Min(oi.numBeams,10)-1     do pvUpdateBeam(side,i);
      for i:=0 to Min(oi.numLaunchers,10)-1 do pvUpdateLauncher(side,i);
    end;
  end;

procedure pvUpdateShips;
  var nx:int;
  begin
    if not Show then Exit;
    SX[Left]:=pvSX(VcrObjectX(vsLeft));
    SX[Right]:=pvSX(VcrObjectX(vsRight));
    Dist:=VcrDistance div 100;
    Str(Dist:3,s); WriteXY(42,17,s);
    nx:=SX[Left]-szx[Left] div 2;
    if planet<>0 then
      if nx > x[Right]-10-szx[Left] then nx := x[Right]-10-szx[Left];
    if nx<0 then nx:=0;
    if nx<>x[Left] then begin DrawShield(Left,Off); x[Left]:=nx; end;
    DrawShield(Left,On);
    pvPutShip(Left);
    if planet=0 then
    begin
      nx:=SX[Right]-szx[Right] div 2; if nx>640-szx[Right] then nx:=640-szx[Right];
      if nx<>x[Right] then begin DrawShield(Right,Off); x[Right]:=nx; end;
    end;
    DrawShield(Right,On);
    pvPutShip(Right);
  end;

procedure pvUpdateFighters;
  var side:TVcrSide; track,nx,h,c,st:int;
  begin
    if not Show then Exit;
    for side:=vsLeft to vsRight do
      for track:=0 to pvMaxFtr-1 do
      begin
        st:=VcrFighterStatus(side,track);
        if st<>0 then
        begin
          if pvFX[side,track]>=0 then pvDrawFighter(pvFX[side,track],pvFY(side,track),pvFH[side,track],Black);
          nx:=pvSX(VcrFighterX(side,track));
          if st=1 then h:=IIF(side=vsLeft,1,2) else h:=IIF(side=vsLeft,2,1);
          if side=vsLeft then c:=_Green else c:=_Yellow;
          pvDrawFighter(nx,pvFY(side,track),h,c);
          pvFX[side,track]:=nx; pvFH[side,track]:=h;
        end
        else if pvFX[side,track]>=0 then
        begin
          pvDrawFighter(pvFX[side,track],pvFY(side,track),pvFH[side,track],Black);
          pvFX[side,track]:=-1;
        end;
      end;
  end;

procedure CombatPHost (var vcr:VCRData; Animate:boolean; speed:byte; Sounds,KeyIntr:boolean;
                       caps:word; phost3,simul:boolean);
  var lobj,robj : TVcrObject;
      seed,sig,flags,btype : word;
      vis : TVcrVisualizer;
      lr  : LRtype; xx,yy1,yy2,p : int; side:TVcrSide; track:int; ch:word;
      ex  : int;
      res : TVcrResult;
      aborted : boolean;
  function RClass (p:int) : int;                 { race class of the simulator: 1,2,5 or 3 = other }
    begin
      if VPAData.Race[p] in [1,2,5] then RClass:=VPAData.Race[p] else RClass:=3;   { tcombat has its own race[] }
    end;
  function SimOwner (lr:LRtype; rc:int) : int;   { the player whose PHost options apply }
    var p:int;
    begin
      SimOwner:=1;
      if (PvcrSimPlayer[lr] in [1..11]) and (RClass(PvcrSimPlayer[lr])=rc) then
        begin SimOwner:=PvcrSimPlayer[lr]; Exit end;
      for p:=11 downto 1 do if RClass(p)=rc then SimOwner:=p;
    end;
  begin
    Show:=Animate; Beep:=Sounds; KeyStop:=KeyIntr; WAIT:=(10-speed)*DDelay;
    planet:=vcr.planet; r:=vcr.K0;
    MapVCR(vcr,lobj,robj,seed,sig,flags,btype);
    if simul then
    begin
      lobj.race:=vcr.dd[Left].race;  lobj.owner:=SimOwner(Left,lobj.race);
      robj.race:=vcr.dd[Right].race; robj.owner:=SimOwner(Right,robj.race);
    end;
    for lr:=Left to Right do
    begin
      shpw[lr]:=vcr.shpw[lr]; dam[lr]:=vcr.dd[lr].dam; crew[lr]:=vcr.dd[lr].crew;
      race[lr]:=vcr.dd[lr].race; pic[lr]:=vcr.dd[lr].pic; wl[lr]:=vcr.dd[lr].wl;
      bays[lr]:=vcr.dd[lr].bays; tl[lr]:=vcr.dd[lr].tl;
      shld[lr]:=Max(vcr.shld[lr],0); name[lr]:=vcr.dd[lr].name;
    end;
    { counts as PVCRALG sees them (weaps has the experience level in its high byte,
      launs of a planet with tubes the torpedoes) }
    weaps[Left]:=Min(lobj.numBeams,20);      weaps[Right]:=Min(robj.numBeams,20);
    launs[Left]:=Min(lobj.numLaunchers,20);  launs[Right]:=Min(robj.numLaunchers,20);
    if lobj.numBays>0 then tfn[Left]:=lobj.numFighters else tfn[Left]:=lobj.numTorps;
    if robj.numBays>0 then tfn[Right]:=robj.numFighters else tfn[Right]:=robj.numTorps;
    tf[Left]:=tfn[Left]; tf[Right]:=tfn[Right];
    if pic[Right]=0 then pic[Right]:=vcr.plnpic;
    Trim(name[Left]); LPad(name[Left],20);
    SX[Left]:=pvSX(-29000); SX[Right]:=pvSX(29000); Dist:=SX[Right]-SX[Left];
    for lr:=Left to Right do begin i:=Max(100-dam[lr],0); if i<shld[lr] then shld[lr]:=i; end;

    if Show then
    begin
      LoadPic(Left,pic[Left],pic[Left] in RotPic,pic[Left] in FliPic,Yes,Yes); AnalysePic(Left,pic[Left]);
      LoadPic(Right,pic[Right],pic[Right] in RotPic,not(pic[Right] in FliPic),Yes,Yes); AnalysePic(Right,pic[Right]);
      ClearDevice; SetPal; TextAttr:=White;
      WriteXY(10,0,name[Left]+'       versus       '+name[Right]);
      WriteXY(32,17,'Distance:    00');
      WriteXY(36,1,'PHost combat');
      for lr:=Left to Right do
      begin
        xx:=TX[lr];
        if ((caps and 2) <> 0) and ((not simul) or (((word(vcr.dd[lr].weaps) shr 8) and $FF)>0)) then   {4.1.73: the simulator has levels}
        begin
          ex := (word(vcr.dd[lr].weaps) shr 8) and $FF;
          if ex > NumExperienceLevels then ex := 0;
          WriteXY(xx,18,'Rank  : '+ExpLevelName(ex));
        end;
        WriteXY(xx,19,'Shield: '+pvFmt1(longint(shld[lr])*10,5)+'% ('+NStr0(shpw[lr])+'tw)');
        WriteXY(xx,20,'Damage: '+pvFmt1(longint(dam[lr])*10,5)+'%');
        if (lr=Left) or (planet=0) then WriteXY(xx,21,'Crew  : '+pvFmt1(longint(crew[lr])*10,6));
        if (tl[lr]>0) and (launs[lr] or tf[lr]>0) and (tl[lr]<=10) then
        begin
          Str(tf[lr]:4,s); WriteXY(xx,22,'Torps :   '+s);
          s:=Torps[tl[lr]].name; Trim(s);
          WriteXY(xx,23,s+Proper(launs[lr],' tube')+' ('+NStr00(launs[lr],'NTP')+')');
        end else
        if bays[lr] or tf[lr]>0 then
        begin
          Str(tf[lr]:4,s); WriteXY(xx,22,'Fgtrs :   '+s);
          WriteXY(xx,23,Proper(bays[lr],'Fighter bay')+' ('+NStr00(bays[lr],'NTP')+')');
        end;
        if (weaps[lr]>0) and (wl[lr] in [1..10]) then
        begin s:=Beams[wl[lr]].name; Trim(s); WriteXY(xx,25,Proper(weaps[lr],s)+' ('+NStr0(weaps[lr])+')'); end;
        xx:=barX[lr];
        Gauge(xx,bshY,_Green,0,shld[lr]);
        Gauge(xx,bdaY,_Red,0,dam[lr]);
        if (lr=Left) or (planet=0) then Gauge(xx,bcrY,_Yellow,0,crew[lr]);
        Gauge(xx,bamY,White,0,tf[lr]);
      end;
      szx[Left]:=img[Left]^[1]+1;  szx[Right]:=img[Right]^[1]+1;
      szy[Left]:=img[Left]^[2]+1;  szy[Right]:=img[Right]^[2]+1;
      x[Left]:=Max(SX[Left]-szx[Left] div 2,0);
      if planet=0 then x[Right]:=Min(SX[Right]-szx[Right] div 2,640-szx[Right])
                  else x[Right]:=$23A-szx[Right] div 2;     { the planet stands where the THost viewer has it }
      y[Left]:=SY-szy[Left] div 2; y[Right]:=SY-szy[Right] div 2;
      yy1:=szy[Left]; yy2:=szy[Right];                    { fighter rows as in Battle }
      if yy1>yy2 then begin yy2:=y[Left]+yy1; yy1:=y[Left] end
                 else begin yy1:=y[Right]; yy2:=y[Right]+yy2 end;
      for p:=1 to 10 do begin fy[p]:=yy1-FR*p; fy[p+10]:=yy2+FR*p; end;
    end;

    for side:=vsLeft to vsRight do for track:=0 to pvMaxFtr-1 do begin pvFX[side,track]:=-1; pvFH[side,track]:=1; end;
    pvDead[Left]:=false; pvDead[Right]:=false;
    vis.startFighter:=pvStartFighter; vis.landFighter:=pvLandFighter; vis.killFighter:=pvKillFighter;
    vis.fireBeam:=pvFireBeam; vis.fireTorpedo:=pvFireTorpedo;
    vis.updateBeam:=pvUpdateBeam; vis.updateLauncher:=pvUpdateLauncher; vis.killObject:=pvKillObject;
    SetCapabilities(caps);
    SetPhost3(phost3);
    InitBattle(lobj,robj,seed,vis);
    pvDrawWeapons;

    aborted:=No;
    while PlayCycle do
      if Show then
      begin
        pvUpdateShips;
        pvUpdateFighters;
        Delay(WAIT);
        if KeyPressed then
        begin
          ch:=ReadKey;
          case ch of
            27                 : Show:=No;
            ord('1')..ord('9') : WAIT:=(10-(ch-ord('0')))*DDelay;
            ord('-')           : if WAIT<9*DDelay then inc(WAIT,DDelay);
            ord('+')           : if WAIT>1*DDelay then dec(WAIT,DDelay);
            ord('o')           : Beep:=not Beep;
          end;
        end;
      end
      else if KeyStop and FastKeyPressed then begin aborted:=Yes; Break end;
    if aborted then Exit;               { message list: the next key comes, no result needed }

    DoneBattle(lobj,robj);
    pvRefreshGauges(vsLeft); pvRefreshGauges(vsRight);
    pvRefreshAmmo(vsLeft); pvRefreshAmmo(vsRight);

    if Show then
      for lr:=Left to Right do
        if pvDead[lr] then
        begin
          DrawShield(lr,Off);
          xx:=x[lr]+szx[lr] div 2;
          LoadPic(lr,ExplPic,No,No,Yes,Yes);
          szx[lr]:=img[lr]^[1]+1; szy[lr]:=img[lr]^[2]+1;
          x[lr]:=xx-szx[lr] div 2; y[lr]:=SY-szy[lr] div 2;
          SetPal;
          if useSVGA then
          begin
            convertImage(img[lr]^,img256);
            PortPutPic(x[lr],y[lr],img256,OrPut);
          end
          else PortPutPic(x[lr],y[lr],img[lr]^,OrPut);
        end;

    vcr.shld[Left]:=VcrCurShield(vsLeft);   vcr.shld[Right]:=VcrCurShield(vsRight);
    vcr.dd[Left].dam:=VcrCurDamage(vsLeft); vcr.dd[Right].dam:=VcrCurDamage(vsRight);
    vcr.dd[Left].crew:=VcrCurCrew(vsLeft);  vcr.dd[Right].crew:=VcrCurCrew(vsRight);
    vcr.dd[Left].tfn:=tf[Left];             vcr.dd[Right].tfn:=tf[Right];   { fighters or torpedoes left }
    res:=BattleResult;
    if res.leftDestroyed  then vcr.dd[Left].pic :=ExplPic else if res.leftCaptured  then vcr.dd[Left].pic :=SurrPic;
    if res.rightDestroyed then vcr.dd[Right].pic:=ExplPic else if res.rightCaptured then vcr.dd[Right].pic:=SurrPic;

    if Show and (res.leftCaptured or res.rightCaptured) then
    begin
      if res.leftCaptured then Lemmings(Left) else Lemmings(Right);
      TextAttr:=_Yellow;
      WriteXY(28,2,'SHIP HAS BEEN CAPTURED!');
    end;
    if Show then ReadKey;               { pause at the end, as the THost viewer }
    if Animate then ClearDevice;
  end;

procedure TCombatInit (VCRPalette:boolean);
  begin
    CheckMem(RSize);
    GetMem(rbuf,RSize);
    CheckMem(104*104);          { 104!! the rightmost col is omitted }
    GetMem(buf,104*104);
    CheckMem(ImgSize);
    GetMem(img[Left],ImgSize);
    CheckMem(ImgSize);
    GetMem(img[Right],ImgSize);
    if VCRPalette then Move(VCRpal,pal,3*16)
                  else Move(PLpal,pal,3*16);
  end;

procedure TCombatFinish;
  begin
    FreeMem(rbuf,RSize);
    FreeMem(buf,104*104);
    FreeMem(img[Left],ImgSize);
    FreeMem(img[Right],ImgSize);
        if useSVGA then
                PortSetGraphMode(3);
  end;

End.