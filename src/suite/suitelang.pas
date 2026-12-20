{ VPA64 Suite (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
{$MODE OBJFPC}{$H+}
unit SuiteLang;
{ 0.31: the suite speaks German or English.

  Every text the user sees is written as  T('deutsch','english').  Lang is
  set from VPA64SUITE.INI ([Global] Language=DE or EN); the first start asks
  for it.  German stays the language of the source remarks. }

interface

var
  Lang : string = 'DE';        { 'DE' or 'EN' }

function T (const de, en:string) : string;
function IsEN : boolean;

implementation

function T (const de, en:string) : string;
  begin
    if Lang='EN' then T:=en else T:=de;
  end;

function IsEN : boolean;
  begin
    IsEN:=Lang='EN';
  end;

end.
