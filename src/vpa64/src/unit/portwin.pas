{ VPA64 - 64-bit rewrite 2026: (C) 2026 by Steffen Frey.
  This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/. }
{$MODE OBJFPC}{$H+}
unit PortWin;
{ 4.0a7: size of the VPA64 window.
  The picture stays 640x480; the window shows it enlarged.  By default the
  window gets the largest whole-number enlargement that fits on the screen
  (2x on 1920x1080, 4x on 3840x2160); if not even 2x fits, the largest 4:3
  size that fits.  The maximize button stretches it over the whole screen.
  With the switch /W the plain 640x480 window of the earlier versions is used. }

interface

const BigWindow  : boolean = True;
      { 4.0a13: full screen.  0 = off, 1 = largest 4:3 picture (switch /FS),
        2 = largest whole-number enlargement (switch /FI); the rest of the
        screen is black.  3 = whole screen, picture stretched (switch /FF, 4.0a18).  The picture itself is still the 640x480 window. }
      FullScreen : byte = 0;

procedure PortBeforeInitGraph;
procedure PortAfterInitGraph;
procedure PortToggleFullScreen;   { 4.0a15: Alt+Enter }
procedure PortBeforeCloseGraph;   { 4.1.62: stops the refresh thread }

implementation

uses TPCompat, Windows, ptcgraph, ptc, ptcwrapper;   {4.1.73: TPCompat for EarlyLog}

procedure PortBeforeInitGraph;
  begin
    { 4.0a15: always the stretching window, so that Alt+Enter also works with /W }
    try
      PTCWrapperObject.Option('GDI');               { the GDI console stretches the picture }
      PTCWrapperObject.Option('resizable window');
    except
    end;
  end;

{ ---------------------------------------------------------------- full screen }
var   VpaWnd, BackWnd : HWND;
      WasActive       : boolean = False;

procedure KeepOnTop;
  { while VPA64 is in front, picture and black background lie above everything
    (also above the task bar); as soon as another program is in front they
    give way }
  var fg  : HWND;
      act : boolean;
  begin
    fg:=GetForegroundWindow;
    act:=(fg=VpaWnd) or (fg=BackWnd);
    if act=WasActive then Exit;
    WasActive:=act;
    if act then
    begin
      SetWindowPos(BackWnd,HWND_TOPMOST,0,0,0,0,SWP_NOMOVE or SWP_NOSIZE or SWP_NOACTIVATE);
      SetWindowPos(VpaWnd,HWND_TOPMOST,0,0,0,0,SWP_NOMOVE or SWP_NOSIZE or SWP_NOACTIVATE);
    end
    else begin
      SetWindowPos(VpaWnd,HWND_NOTOPMOST,0,0,0,0,SWP_NOMOVE or SWP_NOSIZE or SWP_NOACTIVATE);
      SetWindowPos(BackWnd,HWND_NOTOPMOST,0,0,0,0,SWP_NOMOVE or SWP_NOSIZE or SWP_NOACTIVATE);
    end;
  end;

function BackProc (wnd:HWND; msg:UINT; wp:WPARAM; lp:LPARAM) : LRESULT; stdcall;
  begin
    case msg of
      WM_LBUTTONDOWN, WM_RBUTTONDOWN, WM_SETFOCUS :
        begin                           { a click beside the picture: back to VPA64 }
          if IsWindow(VpaWnd) then SetForegroundWindow(VpaWnd);
          BackProc:=0; Exit;
        end;
      WM_TIMER :
        begin
          if not IsWindow(VpaWnd) then DestroyWindow(wnd)
          else if wnd=BackWnd then KeepOnTop;
          BackProc:=0; Exit;
        end;
      WM_DESTROY :
        begin
          PostQuitMessage(0);
          BackProc:=0; Exit;
        end;
    end;
    BackProc:=DefWindowProcA(wnd,msg,wp,lp);
  end;

function BackThread (p:pointer) : ptrint;
  var wc  : WNDCLASSA;
      m   : MSG;
      sw,sh : longint;
      mywnd : HWND;
  begin
    BackThread:=0;
    FillChar(wc,SizeOf(wc),0);
    wc.lpfnWndProc:=@BackProc;
    wc.hInstance:=GetModuleHandleA(nil);
    wc.hbrBackground:=HBRUSH(GetStockObject(BLACK_BRUSH));
    wc.hCursor:=LoadCursorA(0,PChar(IDC_ARROW));
    wc.lpszClassName:='VPA64_BACKDROP';
    RegisterClassA(wc);
    sw:=GetSystemMetrics(SM_CXSCREEN); sh:=GetSystemMetrics(SM_CYSCREEN);
    mywnd:=CreateWindowExA(WS_EX_TOOLWINDOW,'VPA64_BACKDROP','',WS_POPUP or WS_VISIBLE,
                           0,0,sw,sh,0,0,wc.hInstance,nil);
    if mywnd=0 then Exit;
    BackWnd:=mywnd;
    SetWindowPos(mywnd,HWND_TOPMOST,0,0,0,0,SWP_NOMOVE or SWP_NOSIZE or SWP_NOACTIVATE);
    SetWindowPos(VpaWnd,HWND_TOPMOST,0,0,0,0,SWP_NOMOVE or SWP_NOSIZE);
    WasActive:=True;
    SetForegroundWindow(VpaWnd);
    SetTimer(mywnd,1,200,nil);
    while GetMessageA(m,0,0,0) do
    begin
      TranslateMessage(m);
      DispatchMessageA(m);
    end;
  end;

procedure GoFullScreen (h:HWND);
  var sw,sh,cw,ch,f : longint;
      tid : TThreadID;
  begin
    sw:=GetSystemMetrics(SM_CXSCREEN); sh:=GetSystemMetrics(SM_CYSCREEN);
    if (sw<640) or (sh<480) then Exit;
    f:=sw div 640;
    if sh div 480<f then f:=sh div 480;
    if FullScreen=3 then begin cw:=sw; ch:=sh end   {4.0a18: /FF}
    else if (FullScreen=2) and (f>=1) then begin cw:=640*f; ch:=480*f end
    else begin
      ch:=sh; cw:=ch*4 div 3;
      if cw>sw then begin cw:=sw; ch:=cw*3 div 4 end;
    end;
    VpaWnd:=h;
    SetWindowLongA(h,GWL_STYLE,longint(WS_POPUP or WS_VISIBLE));
    SetWindowPos(h,HWND_TOP,(sw-cw) div 2,(sh-ch) div 2,cw,ch,SWP_FRAMECHANGED or SWP_SHOWWINDOW);
    if (cw<sw) or (ch<sh) then BeginThread(@BackThread,nil,tid)
    else SetWindowPos(h,HWND_TOPMOST,0,0,0,0,SWP_NOMOVE or SWP_NOSIZE);
  end;

var   IsFull     : boolean = False;
      SavedStyle : longint;
      SavedRect  : TRect;

procedure SizeWindow (h:HWND); forward;

procedure EnterFull (h:HWND);
  begin
    SavedStyle:=GetWindowLongA(h,GWL_STYLE);
    GetWindowRect(h,SavedRect);
    if FullScreen=0 then FullScreen:=1;
    GoFullScreen(h);
    IsFull:=True;
  end;

procedure LeaveFull (h:HWND);
  begin
    if BackWnd<>0 then PostMessageA(BackWnd,WM_CLOSE,0,0);
    BackWnd:=0; WasActive:=False;
    SetWindowLongA(h,GWL_STYLE,SavedStyle);
    SetWindowPos(h,HWND_NOTOPMOST,SavedRect.Left,SavedRect.Top,
                 SavedRect.Right-SavedRect.Left,SavedRect.Bottom-SavedRect.Top,
                 SWP_FRAMECHANGED or SWP_SHOWWINDOW);
    IsFull:=False;
  end;

procedure PortToggleFullScreen;
  begin
    if (VpaWnd=0) or not IsWindow(VpaWnd) then Exit;
    if IsFull then LeaveFull(VpaWnd) else EnterFull(VpaWnd);
    SetForegroundWindow(VpaWnd);
  end;

{ 4.1.62: the picture is shown again four times a second from a thread of its
  own.  The keyboard did this only while VPA64 waited for a key; while it
  computes (start, simulation check) a window that Windows wants repainted -
  e.g. because work goes on on the other screen - stayed black. }
var RefreshRun : boolean = False;
    RefreshDone : boolean = True;

function RefreshThread (p:pointer) : ptrint;
  begin
    RefreshThread:=0;
    repeat
      Sleep(250);
      if not RefreshRun then Break;
      if (VpaWnd=0) or not IsWindow(VpaWnd) then Break;
      if not IsIconic(VpaWnd) and (PTCWrapperObject<>nil) and PTCWrapperObject.IsOpen then
      begin
        PTCWrapperObject.Lock(0);
        PTCWrapperObject.Unlock;
      end;
    until False;
    RefreshDone:=True;
  end;

procedure PortBeforeCloseGraph;
  var t : longint;
  begin
    RefreshRun:=False;
    t:=0;
    while not RefreshDone and (t<100) do begin Sleep(10); inc(t) end;
  end;

procedure PortAfterInitGraph;
  var h : HWND;
      ic : HICON;
      rtid : TThreadID;
  begin
    h:=FindWindowA('PTC_GDI_WINDOWED_RESIZABLE',nil);
    if h=0 then Exit;
    VpaWnd:=h;
    if RefreshDone then
    begin
      RefreshRun:=True; RefreshDone:=False;
      BeginThread(@RefreshThread,nil,rtid);        {4.1.62}
    end;
    { 4.0a22: the window shows the icon of the program (resource MAINICON) }
    ic:=LoadIconA(HInstance,'MAINICON');
    if ic<>0 then
    begin
      SendMessageA(h,WM_SETICON,ICON_BIG,LPARAM(ic));
      SendMessageA(h,WM_SETICON,ICON_SMALL,LPARAM(ic));
    end;
    if BigWindow then SizeWindow(h);
    if FullScreen<>0 then EnterFull(h);
  end;

procedure SizeWindow (h:HWND);
  var wa, r : TRect;
      availW, availH, cw, ch, f, ww, wh : longint;
      style, exstyle : DWORD;
  begin
    if not SystemParametersInfoA(SPI_GETWORKAREA,0,@wa,0) then Exit;
    style:=DWORD(GetWindowLongA(h,GWL_STYLE));
    exstyle:=DWORD(GetWindowLongA(h,GWL_EXSTYLE));
    r.Left:=0; r.Top:=0; r.Right:=640; r.Bottom:=480;
    AdjustWindowRectEx(r,style,False,exstyle);
    availW:=(wa.Right-wa.Left)-((r.Right-r.Left)-640);
    availH:=(wa.Bottom-wa.Top)-((r.Bottom-r.Top)-480);
    f:=availW div 640;
    if availH div 480<f then f:=availH div 480;
    if f>=2 then begin cw:=640*f; ch:=480*f end
    else begin
      ch:=availH; cw:=ch*4 div 3;
      if cw>availW then begin cw:=availW; ch:=cw*3 div 4 end;
      if (cw<640) or (ch<480) then begin cw:=640; ch:=480 end;
    end;
    ww:=cw+((r.Right-r.Left)-640);
    wh:=ch+((r.Bottom-r.Top)-480);
    SetWindowPos(h,0,wa.Left+((wa.Right-wa.Left)-ww) div 2,wa.Top+((wa.Bottom-wa.Top)-wh) div 2,ww,wh,SWP_NOZORDER);
  end;


{ 4.1.66: everything VPA64 writes into its console window also goes into
  VPA64CON.LOG in the folder it runs in (the folder of vpa64.exe); the
  window suite reads it along and shows the lines in its report }
type  TTextIO = function (var t:TextRec) : longint;
var   TeeOrig  : TTextIO;
      TeeFlush : TTextIO;
      TeeH     : THandle = INVALID_HANDLE_VALUE;

procedure TeeWrite (var t:TextRec);
  var w : DWORD;
  begin
    if (TeeH<>INVALID_HANDLE_VALUE) and (t.BufPos>0) then
      WriteFile(TeeH,t.BufPtr^,t.BufPos,w,nil);
  end;

function TeeInOut (var t:TextRec) : longint;
  begin
    TeeWrite(t);
    TeeInOut:=TeeOrig(t);
  end;

function TeeFl (var t:TextRec) : longint;
  begin
    TeeWrite(t);
    TeeFl:=TeeFlush(t);
  end;

procedure TeeStart;
  begin
    TeeH:=CreateFileA('VPA64CON.LOG',GENERIC_WRITE,FILE_SHARE_READ or FILE_SHARE_WRITE,nil,
                      CREATE_ALWAYS,FILE_ATTRIBUTE_NORMAL,0);
    if TeeH=INVALID_HANDLE_VALUE then Exit;
    with TextRec(Output) do
    begin
      if (InOutFunc=nil) then Exit;
      TeeOrig:=TTextIO(InOutFunc);
      InOutFunc:=@TeeInOut;
      if FlushFunc<>nil then
      begin
        TeeFlush:=TTextIO(FlushFunc);
        FlushFunc:=@TeeFl;
      end;
    end;
  end;

initialization
  EarlyLog('graphics unit ready (display mode list), PortWin');   {4.1.73: also back to the working directory}
  TeeStart;
finalization
  if TeeH<>INVALID_HANDLE_VALUE then CloseHandle(TeeH);
end.
