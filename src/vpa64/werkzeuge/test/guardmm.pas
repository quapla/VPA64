{$MODE OBJFPC}
unit guardmm;   { debug only: every heap block ends at an inaccessible page, so an overrun faults at once }
interface
implementation
uses Windows;
const Magic = $47554152444D4D31; PG = 4096;
type PHdr = ^THdr; THdr = record magic: QWord; size: PtrUInt; end;
var Old: TMemoryManager;
function Base(p: Pointer): PHdr;
var mbi: TMemoryBasicInformation;
begin
  VirtualQuery(p, mbi, SizeOf(mbi)); Base := PHdr(mbi.AllocationBase);
end;
function GGet(size: PtrUInt): Pointer;
var pages: PtrUInt; b: PByte;
begin
  pages := (size + SizeOf(THdr) + PG - 1) div PG;
  b := VirtualAlloc(nil, (pages + 1) * PG, MEM_RESERVE, PAGE_NOACCESS);
  VirtualAlloc(b, pages * PG, MEM_COMMIT, PAGE_READWRITE);
  PHdr(b)^.magic := Magic; PHdr(b)^.size := size;
  GGet := b + pages * PG - size;
end;
function Mine(p: Pointer; out h: PHdr): Boolean;
begin
  h := Base(p); Mine := (h <> nil) and (h^.magic = Magic);
end;
function GFree(p: Pointer): PtrUInt;
var h: PHdr;
begin
  GFree := 0; if p = nil then Exit;
  if Mine(p, h) then VirtualFree(h, 0, MEM_RELEASE) else GFree := Old.FreeMem(p);
end;
function GFreeSize(p: Pointer; size: PtrUInt): PtrUInt;
begin GFreeSize := GFree(p); end;
function GAlloc(size: PtrUInt): Pointer;
begin GAlloc := GGet(size); end;   { fresh pages are zero }
function GSize(p: Pointer): PtrUInt;
var h: PHdr;
begin if Mine(p, h) then GSize := h^.size else GSize := Old.MemSize(p); end;
function GRealloc(var p: Pointer; size: PtrUInt): Pointer;
var n: Pointer; o: PtrUInt;
begin
  if size = 0 then begin GFree(p); p := nil; GRealloc := nil; Exit; end;
  n := GGet(size);
  if p <> nil then begin o := GSize(p); if o > size then o := size; Move(p^, n^, o); GFree(p); end;
  p := n; GRealloc := n;
end;
var MM: TMemoryManager;
initialization
  GetMemoryManager(Old); MM := Old;
  MM.GetMem := @GGet; MM.FreeMem := @GFree; MM.FreeMemSize := @GFreeSize;
  MM.AllocMem := @GAlloc; MM.ReAllocMem := @GRealloc; MM.MemSize := @GSize;
  SetMemoryManager(MM);
end.
