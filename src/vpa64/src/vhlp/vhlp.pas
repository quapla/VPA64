{ VPA64 - 64-bit rewrite 2026: changes and additions (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
{$V-}{$I-}{$PACKRECORDS 1}{$CODEALIGN VARMIN=1}{$CODEALIGN VARMAX=1}{$CODEALIGN CONSTMIN=1}{$CODEALIGN CONSTMAX=1}Unit	VHLP;
{$I-}

Interface

uses TPCompat,	AuxF;

const	VHLPid	: array [1..4] of char = 'VHLP';
	VHLPver	: byte = 1;
	VHDoffs	= 5;			{ offset of the 1st dir entry }

type	VHRec	= record		{ item header }
		    t	: char;		{ T,C }
		    c	: byte;
		    x,y	: int;
		  end;
	VDRec	= record		{ dir entry }
		    id	: int;
		    ofs	: long;
		    len	: int;
		  end;

{
	VHLP file format:
	"VHLP"<byte_ver>
	<int_pageid><long_offset><int_length>
	...
	<int_-1>
	"T"<byte_color><int_x><int_y><lstring>			text
	"C"<byte_color><int_x><int_y><int_radius>		circle
	"L"<byte_color><int_x1><int_y1><int_x2><int_y2>		line
	"F"<byte_color><int_x1><int_y1><int_x2><int_y2>		fill
	"R"<byte_color><int_x1><int_y1><int_x2><int_y2>		rectangle
	"$$"<int_key><int_pageid>				hotkey
	...
}

procedure ShowHelp (var f:file; pageid:int);

Implementation

uses	ptcgraph,Keyboard;

{4.1.71: CP866 Cyrillic for codes 128-255 of the help text (Russian help).
 Glyphs taken from VPA-Linux a2c358a (VENDOR/fontdata.inc, (c) 2026 Pablo Romano Gomez),
 there from Cyr_a8x8.psf of the Linux kbd/console-setup fonts (public domain).}
const	CyrFont8 : array [128..255,0..7] of byte = (

    ($0E,$1E,$36,$66,$FE,$C6,$C6,$00),
    ($FC,$C0,$C0,$FC,$C6,$C6,$FC,$00),
    ($F8,$CC,$CC,$FC,$C6,$C6,$FC,$00),
    ($FC,$C0,$C0,$C0,$C0,$C0,$C0,$00),
    ($7E,$66,$66,$66,$66,$66,$FF,$C3),
    ($FC,$C0,$C0,$F8,$C0,$C0,$FE,$00),
    ($DB,$DB,$7E,$18,$7E,$DB,$DB,$00),
    ($3C,$66,$06,$3C,$06,$C6,$7C,$00),
    ($C6,$C6,$CE,$DE,$F6,$E6,$C6,$00),
    ($D6,$C6,$CE,$DE,$F6,$E6,$C6,$00),
    ($C6,$CC,$D8,$F8,$CC,$C6,$C6,$00),
    ($06,$0E,$1E,$36,$66,$C6,$C6,$00),
    ($C6,$EE,$FE,$D6,$C6,$C6,$C6,$00),
    ($C6,$C6,$C6,$FE,$C6,$C6,$C6,$00),
    ($7C,$C6,$C6,$C6,$C6,$C6,$7C,$00),
    ($FE,$C6,$C6,$C6,$C6,$C6,$C6,$00),
    ($FC,$C6,$C6,$FC,$C0,$C0,$C0,$00),
    ($7C,$C6,$C0,$C0,$C0,$C6,$7C,$00),
    ($FC,$30,$30,$30,$30,$30,$30,$00),
    ($C6,$C6,$C6,$7E,$06,$C6,$7C,$00),
    ($18,$7E,$DB,$DB,$DB,$7E,$18,$00),
    ($C3,$66,$3C,$18,$3C,$66,$C3,$00),
    ($CC,$CC,$CC,$CC,$CC,$CC,$FE,$06),
    ($C6,$C6,$C6,$7E,$06,$06,$06,$00),
    ($D6,$D6,$D6,$D6,$D6,$D6,$FE,$00),
    ($D6,$D6,$D6,$D6,$D6,$D6,$FF,$03),
    ($F0,$30,$30,$3E,$33,$33,$3E,$00),
    ($C2,$C2,$C2,$F2,$DA,$DA,$F2,$00),
    ($C0,$C0,$C0,$FC,$C6,$C6,$FC,$00),
    ($7C,$C6,$06,$1E,$06,$C6,$7C,$00),
    ($CE,$DB,$DB,$FB,$DB,$DB,$CE,$00),
    ($7E,$C6,$C6,$7E,$36,$66,$C6,$00),
    ($00,$00,$78,$0C,$7C,$CC,$7E,$00),
    ($04,$78,$C0,$F8,$CC,$CC,$78,$00),
    ($00,$00,$F8,$CC,$F8,$C6,$FC,$00),
    ($00,$00,$FC,$C0,$C0,$C0,$C0,$00),
    ($00,$00,$7E,$66,$66,$66,$FF,$C3),
    ($00,$00,$78,$CC,$FC,$C0,$7C,$00),
    ($00,$00,$DB,$7E,$18,$7E,$DB,$00),
    ($00,$00,$78,$CC,$18,$CC,$78,$00),
    ($00,$00,$CC,$CC,$DC,$EC,$CC,$00),
    ($30,$00,$CC,$CC,$DC,$EC,$CC,$00),
    ($00,$00,$CC,$D8,$F0,$CC,$CC,$00),
    ($00,$00,$0E,$1E,$36,$66,$C6,$00),
    ($00,$00,$C6,$EE,$D6,$C6,$C6,$00),
    ($00,$00,$CC,$CC,$FC,$CC,$CC,$00),
    ($00,$00,$78,$CC,$CC,$CC,$78,$00),
    ($00,$00,$FC,$CC,$CC,$CC,$CC,$00),
    ($22,$88,$22,$88,$22,$88,$22,$88),
    ($55,$AA,$55,$AA,$55,$AA,$55,$AA),
    ($DB,$77,$DB,$EE,$DB,$77,$DB,$EE),
    ($10,$10,$10,$10,$10,$10,$10,$10),
    ($10,$10,$10,$10,$F0,$10,$10,$10),
    ($10,$10,$F0,$10,$F0,$10,$10,$10),
    ($14,$14,$14,$14,$F4,$14,$14,$14),
    ($00,$00,$00,$00,$FC,$14,$14,$14),
    ($00,$00,$F0,$10,$F0,$10,$10,$10),
    ($14,$14,$F4,$04,$F4,$14,$14,$14),
    ($14,$14,$14,$14,$14,$14,$14,$14),
    ($00,$00,$FC,$04,$F4,$14,$14,$14),
    ($14,$14,$F4,$04,$FC,$00,$00,$00),
    ($14,$14,$14,$14,$FC,$00,$00,$00),
    ($10,$10,$F0,$10,$F0,$00,$00,$00),
    ($00,$00,$00,$00,$F0,$10,$10,$10),
    ($10,$10,$10,$10,$1F,$00,$00,$00),
    ($10,$10,$10,$10,$FF,$00,$00,$00),
    ($00,$00,$00,$00,$FF,$10,$10,$10),
    ($10,$10,$10,$10,$1F,$10,$10,$10),
    ($00,$00,$00,$00,$FF,$00,$00,$00),
    ($10,$10,$10,$10,$FF,$10,$10,$10),
    ($10,$10,$1F,$10,$1F,$10,$10,$10),
    ($14,$14,$14,$14,$17,$14,$14,$14),
    ($14,$14,$17,$10,$1F,$00,$00,$00),
    ($00,$00,$1F,$10,$17,$14,$14,$14),
    ($14,$14,$F7,$00,$FF,$00,$00,$00),
    ($00,$00,$FF,$00,$F7,$14,$14,$14),
    ($14,$14,$17,$10,$17,$14,$14,$14),
    ($00,$00,$FF,$00,$FF,$00,$00,$00),
    ($14,$14,$F7,$00,$F7,$14,$14,$14),
    ($10,$10,$FF,$00,$FF,$00,$00,$00),
    ($14,$14,$14,$14,$FF,$00,$00,$00),
    ($00,$00,$FF,$00,$FF,$10,$10,$10),
    ($00,$00,$00,$00,$FF,$14,$14,$14),
    ($14,$14,$14,$14,$1F,$00,$00,$00),
    ($10,$10,$1F,$10,$1F,$00,$00,$00),
    ($00,$00,$1F,$10,$1F,$10,$10,$10),
    ($00,$00,$00,$00,$1F,$14,$14,$14),
    ($14,$14,$14,$14,$FF,$14,$14,$14),
    ($10,$10,$FF,$10,$FF,$10,$10,$10),
    ($10,$10,$10,$10,$F0,$00,$00,$00),
    ($00,$00,$00,$00,$1F,$10,$10,$10),
    ($FF,$FF,$FF,$FF,$FF,$FF,$FF,$FF),
    ($00,$00,$00,$00,$FF,$FF,$FF,$FF),
    ($F0,$F0,$F0,$F0,$F0,$F0,$F0,$F0),
    ($0F,$0F,$0F,$0F,$0F,$0F,$0F,$0F),
    ($FF,$FF,$FF,$FF,$00,$00,$00,$00),
    ($00,$00,$F8,$CC,$CC,$F8,$C0,$C0),
    ($00,$00,$78,$CC,$C0,$CC,$78,$00),
    ($00,$00,$FC,$30,$30,$30,$30,$00),
    ($00,$00,$CC,$CC,$7C,$0C,$CC,$78),
    ($00,$18,$7E,$DB,$DB,$7E,$18,$18),
    ($00,$00,$C6,$6C,$38,$6C,$C6,$00),
    ($00,$00,$CC,$CC,$CC,$CC,$FE,$06),
    ($00,$00,$CC,$CC,$7C,$0C,$0C,$00),
    ($00,$00,$D6,$D6,$D6,$D6,$FE,$00),
    ($00,$00,$D6,$D6,$D6,$D6,$FF,$03),
    ($00,$00,$F0,$30,$3E,$33,$3E,$00),
    ($00,$00,$C2,$C2,$F2,$DA,$F2,$00),
    ($00,$00,$C0,$C0,$F8,$CC,$F8,$00),
    ($00,$00,$7C,$C6,$1E,$C6,$7C,$00),
    ($00,$00,$CE,$DB,$FB,$DB,$CE,$00),
    ($00,$00,$7C,$CC,$7C,$6C,$CC,$00),
    ($6C,$FC,$C0,$C0,$F8,$C0,$C0,$FE),
    ($6C,$00,$78,$CC,$FC,$C0,$7C,$00),
    ($60,$30,$18,$30,$60,$00,$78,$00),
    ($18,$30,$60,$30,$18,$00,$78,$00),
    ($08,$14,$10,$10,$10,$10,$10,$10),
    ($10,$10,$10,$10,$10,$50,$20,$00),
    ($30,$30,$00,$FC,$00,$30,$30,$00),
    ($00,$00,$64,$98,$00,$64,$98,$00),
    ($60,$90,$90,$60,$00,$00,$00,$00),
    ($00,$00,$00,$30,$30,$00,$00,$00),
    ($00,$00,$00,$00,$30,$00,$00,$00),
    ($1F,$10,$10,$90,$50,$30,$10,$00),
    ($A0,$D0,$90,$90,$90,$00,$00,$00),
    ($60,$90,$20,$40,$F0,$00,$00,$00),
    ($00,$00,$3C,$3C,$3C,$3C,$00,$00),
    ($00,$00,$00,$00,$00,$00,$00,$00)
  );

{4.1.71: like OutTextXY, but codes 128-255 come from CyrFont8}
procedure HelpOutText (x,y:int; const s:string);
  var	i,j,r,b	: int;
	col	: word;
	row	: byte;
  begin
    col:=GetColor;
    i:=1;
    while i<=Length(s) do
      if s[i]<#128 then
      begin
	j:=i;
	while (j<=Length(s)) and (s[j]<#128) do inc(j);
	OutTextXY(x+(i-1)*8,y,Copy(s,i,j-i));
	i:=j;
      end
      else begin
	for r:=0 to 7 do
	begin
	  row:=CyrFont8[Ord(s[i]),r];
	  if row<>0 then
	    for b:=0 to 7 do
	      if row and ($80 shr b)<>0 then PutPixel(x+(i-1)*8+b,y+r,col);
	end;
	inc(i);
      end;
  end;

procedure ShowHelp (var f:file; pageid:int);
  var   vd	: VDRec;
	vh	: VHRec;
	s	: string;
	ls	: byte absolute s;
	r,x2,y2	: int;
	keys	: array [1..100,1..2] of int;	{ up to 100 hotkeys }
	nkeys,k	: byte;
	ch	: word;
  begin
    if pageid=-1 then Exit;
    repeat
      if pageid<>-1 then
      begin
	Seek(f,VHDoffs);
	repeat
	  BlockRead(f,vd,SizeOf(vd));
	until Eof(f) or (vd.id=-1) or (vd.id=pageid);
	if vd.id<>pageid then Exit;
	nkeys:=0;
	Seek(f,vd.ofs);
	while (not Eof(f)) and (FilePos(f)<vd.ofs+vd.len) do
	begin
	  BlockRead(f,vh,SizeOf(vh));
	  case vh.t of
	    '$'	: begin				{ hotkey }
		    inc(nkeys);
		    keys[nkeys,1]:=vh.x;
		    keys[nkeys,2]:=vh.y;
		  end;
	    'C'	: begin				{ C }
		    BlockRead(f,r,2);
		    SetColor(vh.c);
		    Circle(vh.x,vh.y,r);
		  end;
	    'L'	: begin				{ L }
		    BlockRead(f,x2,2);
		    BlockRead(f,y2,2);
		    SetLineStyle(SolidLn,0,NormWidth);
		    SetColor(vh.c);
		    Line(vh.x,vh.y,x2,y2);
		  end;
	    'F'	: begin				{ F }
		    BlockRead(f,x2,2);
		    BlockRead(f,y2,2);
		    SetFillStyle(SolidFill,vh.c);
		    Bar(vh.x,vh.y,x2,y2);
		  end;
	    'R'	: begin				{ R }
		    BlockRead(f,x2,2);
		    BlockRead(f,y2,2);
		    SetLineStyle(SolidLn,0,NormWidth);
		    SetColor(vh.c);
		    Rectangle(vh.x,vh.y,x2,y2);
		  end;
	    else  begin				{ T }
		    BlockRead(f,ls,1);
		    BlockRead(f,s[1],ls);
		    SetColor(vh.c);
		    HelpOutText(vh.x,vh.y,s);	{4.1.71: was OutTextXY - Cyrillic}
		  end;
	  end;
	end;
      end;
      ch:=ReadKey;
      pageid:=-1;
      for k:=1 to nkeys do
	if ch=word(keys[k,1]) then begin pageid:=keys[k,2]; Break end;   {4.1.30: Shift-F11 is $8700}
    until ch=27;
  end;

End.