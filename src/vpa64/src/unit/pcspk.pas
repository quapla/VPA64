{ VPA64 - 64-bit rewrite 2026: (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
{$MODE OBJFPC}{$H+}
unit PcSpk;
{ 4.0a13: the PC speaker of the DOS version (Sound(hz) ... NoSound) through the
  Windows sound output.  A small thread keeps writing short pieces of a square
  wave of the current frequency; frequency 0 is silence.  After two seconds of
  silence the sound device is closed again.  If there is no sound device,
  nothing happens. }

interface

procedure SpkSound (hz:longint);
procedure SpkNoSound;

implementation

uses Windows, MMSystem;

const Rate    = 22050;
      BufLen  = 220;            { 10 ms }
      NBuf    = 4;
      Volume  = 28;             { of 127 }

var   Freq    : longint = 0;    { current frequency, 0 = silent }
      Active  : longint = 0;    { 1 while the thread runs }
      Failed  : boolean = False;

function SpkThread (p:pointer) : ptrint;
  var wo      : HWAVEOUT;
      fmt     : TWAVEFORMATEX;
      hdr     : array [0..NBuf-1] of TWAVEHDR;
      data    : array [0..NBuf-1,0..BufLen-1] of byte;
      i,k     : longint;
      phase   : double;
      f,idle  : longint;
      queued  : longint;
  begin
    SpkThread:=0;
    FillChar(fmt,SizeOf(fmt),0);
    fmt.wFormatTag:=WAVE_FORMAT_PCM;
    fmt.nChannels:=1;
    fmt.nSamplesPerSec:=Rate;
    fmt.wBitsPerSample:=8;
    fmt.nBlockAlign:=1;
    fmt.nAvgBytesPerSec:=Rate;
    if waveOutOpen(@wo,WAVE_MAPPER,@fmt,0,0,CALLBACK_NULL)<>MMSYSERR_NOERROR then
    begin
      Failed:=True;
      InterlockedExchange(Active,0);
      Exit;
    end;
    FillChar(hdr,SizeOf(hdr),0);
    for i:=0 to NBuf-1 do
    begin
      hdr[i].lpData:=@data[i,0];
      hdr[i].dwBufferLength:=BufLen;
      waveOutPrepareHeader(wo,@hdr[i],SizeOf(TWAVEHDR));
    end;
    phase:=0; idle:=0;
    repeat
      queued:=0;
      for i:=0 to NBuf-1 do
        if hdr[i].dwFlags and WHDR_INQUEUE<>0 then Inc(queued);
      for i:=0 to NBuf-1 do
        if (hdr[i].dwFlags and WHDR_INQUEUE=0) and (queued<3) then
        begin
          f:=Freq;
          if (f<20) or (f>10000) then
          begin
            FillChar(data[i,0],BufLen,128);
            if f=0 then Inc(idle);
          end
          else begin
            idle:=0;
            for k:=0 to BufLen-1 do
            begin
              if phase<0.5 then data[i,k]:=128+Volume else data[i,k]:=128-Volume;
              phase:=phase+f/Rate;
              if phase>=1 then phase:=phase-1;
            end;
          end;
          waveOutWrite(wo,@hdr[i],SizeOf(TWAVEHDR));
          Inc(queued);
        end;
      Sleep(2);
    until idle>200;             { about two seconds of silence }
    waveOutReset(wo);
    for i:=0 to NBuf-1 do waveOutUnprepareHeader(wo,@hdr[i],SizeOf(TWAVEHDR));
    waveOutClose(wo);
    InterlockedExchange(Active,0);
  end;

procedure SpkSound (hz:longint);
  var tid : TThreadID;
  begin
    Freq:=hz;
    if Failed or (hz<=0) then Exit;
    if InterlockedExchange(Active,1)=0 then
      if BeginThread(@SpkThread,nil,tid)=0 then InterlockedExchange(Active,0);
  end;

procedure SpkNoSound;
  begin
    Freq:=0;
  end;

end.
