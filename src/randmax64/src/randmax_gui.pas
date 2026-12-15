unit randmax_gui;

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, Dialogs,
  StdCtrls, ExtCtrls, randmax, rnd_util, rnd_type, Buttons, ImgList;

type
  TGameInfo = class;
  
  TfrmRandmax = class(TForm)
    grpLog: TGroupBox;
    pnlTop: TPanel;
    Panel2: TPanel;
    GroupBox2: TGroupBox;
    GroupBox3: TGroupBox;
    Splitter1: TSplitter;
    memoBefore: TMemo;
    memoLog: TMemo;
    Splitter2: TSplitter;
    memoAfter: TMemo;
    btnAdd: TBitBtn;
    imlImages: TImageList;
    procedure Button1Click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure btnAddClick(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure FormCanResize(Sender: TObject; var NewWidth,
      NewHeight: Integer; var Resize: Boolean);
  private
    { Private-Deklarationen }
    mGameList: TList;
    procedure AlignRandmaxControls;
    procedure Randmax(pGameInfo: TGameInfo);
    function  FindPath(pRoot: String; var pNewPath: String): Boolean;
  public
    { Public-Deklarationen }
    procedure Log(pMessage: String; pLogType: RM_LOG_TYPE);
  end;


  TGameInfo = class
  public
    mBtnRandmax, mBtnPath: TButton;
    mBtnDelete: TBitBtn;
    mEdtPath, mEdtOptions, mEdtName: TEdit;
    lblPath, lblOptions, lblName: TLabel;
    constructor Create(pParent: TfrmRandmax; pButtonPressEvent: TNotifyEvent);

    procedure ClearControls;
  end;

var
  frmRandmax: TfrmRandmax;

implementation

{$R *.DFM}

uses registry, DirSelector;

const
  cRegPath = 'Software\VGA Planets\Randmax';


procedure TfrmRandmax.Button1Click(Sender: TObject);
var
  i: Integer;
  lStr: String;
begin
  for i:=0 to mGameList.Count-1 do begin
    if (Sender = TGameInfo(mGameList[i]).mBtnRandmax)
    then Randmax(TGameInfo(mGameList[i]));

    if (Sender = TGameInfo(mGameList[i]).mBtnPath) then begin
      if (FindPath(TGameInfo(mGameList[i]).mEdtPath.Text, lStr))
      then TGameInfo(mGameList[i]).mEdtPath.Text := lStr;
    end;

    if ((Sender = TGameInfo(mGameList[i]).mBtnDelete) and (mrOK = MessageDlg('Remove game from randmax game list?', mtConfirmation, [mbOK, mbCancel], 0))) then begin
      TGameInfo(mGameList[i]).ClearControls;  
      TGameInfo(mGameList[i]).Free;  
      mGameList.Delete(i);
      AlignRandmaxControls;
      exit;
    end;
  end;
end;

procedure TfrmRandmax.Randmax(pGameInfo: TGameInfo);
begin
  memoBefore.Lines.Clear;
  memoAfter.Lines.Clear;
  memoLog.Lines.Clear;
  rm_Main('"' + pGameInfo.mEdtPath.Text + '" ' + pGameInfo.mEdtOptions.Text);
end;

procedure TfrmRandmax.Log(pMessage: String; pLogType: RM_LOG_TYPE);
begin
  case pLogType of
    RM_LOG: memoLog.Lines.Add(pMessage);
    RM_BEFORE: memoBefore.Lines.Add(pMessage);
    RM_AFTER: memoAfter.Lines.Add(pMessage);
    RM_PROCESS: memoLog.Lines.Add(pMessage);
  end;
  Application.ProcessMessages;
end;

procedure TfrmRandmax.FormCreate(Sender: TObject);
var
  lReg, lSubReg: TRegistry;
  lNumGames, i : Integer;
  lGameInfo: TGameInfo;
begin
  mGameList := TList.Create;
  lReg := TRegistry.Create;
  if (lReg.OpenKey(cRegPath, False)) then begin
    if (lReg.ValueExists('NumGames'))
    then lNumGames := lReg.ReadInteger('NumGames')
    else lNumGames := 0;
    for i:=0 to lNumGames-1 do begin
      lSubReg := TRegistry.Create;
      if (lSubReg.OpenKey(cRegPath + '\' + IntToStr(i), false)) then begin
        lGameInfo := TGameInfo.Create(frmRandmax, frmRandmax.Button1Click);
        lGameInfo.mEdtPath.Text := lSubReg.ReadString('Path');
        lGameInfo.mEdtOptions.Text := lSubReg.ReadString('Options');
        lGameInfo.mEdtName.Text := lSubReg.ReadString('Name');
        mGameList.Add(lGameInfo);
        lSubReg.Free;
      end;
    end;
  end;
  AlignRandmaxControls;
end;

procedure TfrmRandmax.AlignRandmaxControls;
var
  i, lYPos: Integer;
  lGameInfo: TGameInfo;
  lEditWidth: Integer;
begin
  lYPos := 18;
  for i:=0 to mGameList.Count-1 do begin
    lGameInfo := TGameInfo(mGameList[i]);

    lEditWidth := Round((Width - 360)/6);

    with lGameInfo do begin
      mEdtPath.Width := lEditWidth*3;
      mEdtOptions.Width := lEditWidth*2;
      mEdtName.Width := lEditWidth;

      lblPath.Left := mEdtName.Left + mEdtName.Width + 10;
      mEdtPath.Left := lblPath.Left + lblPath.Width + 10;
      mBtnDelete.Left := pnlTop.Width - 35;
      mBtnPath.Left := mEdtPath.Left + mEdtPath.Width + 10;
      lblOptions.Left := mBtnPath.Left + 35;
      mEdtOptions.Left := lblOptions.Left + lblOptions.Width + 8;

      // center on y value
      mBtnRandmax.Top := lYPos - Round(mBtnRandmax.Height/2);
      mBtnPath.Top    := lYPos - Round(mBtnPath.Height/2);
      mBtnDelete.Top  := lYPos - Round(mBtnDelete.Height/2);
      mEdtPath.Top    := lYPos - Round(mEdtPath.Height/2);
      mEdtName.Top    := lYPos - Round(mEdtPath.Height/2);
      mEdtOptions.Top := lYPos - Round(mEdtOptions.Height/2);
      lblPath.Top     := lYPos - Round(lblPath.Height/2);
      lblOptions.Top  := lYPos - Round(lblOptions.Height/2);
      lblName.Top     := lYPos - Round(lblOptions.Height/2);
      lYPos := lYPos + 30;
    end;
  end;
  pnlTop.Height := max(lYPos, 40);
  GroupBox2.Width := Round(Width/2);
  Panel2.Height := Round((Height - pnlTop.Height)/2);
    
end;



constructor TGameInfo.Create(pParent: TfrmRandmax; pButtonPressEvent: TNotifyEvent);
var
  lControlList: TList;
  i: Integer;
  lBitmap: TBitmap;
begin
  lControlList := TList.Create;
  
  mBtnRandmax := TButton.Create(pParent);
  mBtnRandmax.OnClick := pButtonPressEvent;
  mBtnRandmax.Parent := pParent.pnlTop;
  mBtnRandmax.Caption := 'Randmax!';

  mBtnPath := TButton.Create(pParent);
  mBtnPath.OnClick := pButtonPressEvent;
  mBtnPath.Parent := pParent.pnlTop;
  mBtnPath.Caption := '...';

  mBtnDelete := TBitBtn.Create(pParent);
  mBtnDelete.OnClick := pButtonPressEvent;
  mBtnDelete.Hint := 'remove game from randmax game list';
  mBtnDelete.ShowHint := true;
  mBtnDelete.Parent := pParent.pnlTop;
  lBitmap := TBitmap.Create;
  pParent.imlImages.GetBitmap(0, lBitmap);
  mBtnDelete.Glyph.Assign(lBitmap);

  mEdtPath := TEdit.Create(pParent);
  mEdtPath.Parent := pParent.pnlTop;

  mEdtName := TEdit.Create(pParent);
  mEdtName.Parent := pParent.pnlTop;

  mEdtOptions := TEdit.Create(pParent);
  mEdtOptions.Parent := pParent.pnlTop;

  lblPath := TLabel.Create(pParent);
  lblPath.Caption := 'Path:';
  lblPath.Parent := pParent.pnlTop;

  lblOptions := TLabel.Create(pParent);
  lblOptions.Caption := 'Options:';
  lblOptions.Parent := pParent.pnlTop;

  lblName := TLabel.Create(pParent);
  lblName.Caption := 'Name:';
  lblName.Parent := pParent.pnlTop;


  // fixed-width controls
  mBtnRandmax.Width := 75;
  mBtnDelete.Width := 25;
  mBtnPath.Width := 20;
  mBtnPath.Height := 20;

  // fixed-position controls
  mBtnRandmax.Left := 45;
  lblName.Left := 130;
  mEdtName.Left := 173;
end;

procedure TGameInfo.ClearControls;
begin
  mBtnRandmax.Free;
  mBtnPath.Free;
  lblPath.Free;
  lblOptions.Free;
  mEdtOptions.Free;
  mEdtPath.Free;
  mBtnDelete.Visible := False;
end;

procedure TfrmRandmax.FormDestroy(Sender: TObject);
var
  lReg, lSubReg: TRegistry;
  i : Integer;
  lNumGames: Integer;
begin
  lNumGames := 0;
  lReg := TRegistry.Create;
  lReg.OpenKey(cRegPath, true);
  for i:=0 to mGameList.Count-1 do begin
    if (TGameInfo(mGameList[i]).mEdtPath.Text <> '') then begin
      lSubReg := TRegistry.Create;
      lSubReg.OpenKey(cRegPath + '\' + IntToStr(lNumGames), true);
      inc(lNumGames);
      lSubReg.WriteString('Path', TGameInfo(mGameList[i]).mEdtPath.Text);
      lSubReg.WriteString('Options', TGameInfo(mGameList[i]).mEdtOptions.Text);
      lSubReg.WriteString('Name', TGameInfo(mGameList[i]).mEdtName.Text);
      lSubReg.Free;
    end;
  end;
  lReg.WriteInteger('NumGames', lNumGames);
end;

procedure TfrmRandmax.btnAddClick(Sender: TObject);
var
  lPath: String;
  lGameInfo: TGameInfo;
begin
  if (FindPath('', lPath)) then begin
    lGameInfo := TGameInfo.Create(frmRandmax, frmRandmax.Button1Click);
    lGameInfo.mEdtPath.Text := lPath;
    mGameList.Add(lGameInfo);
    AlignRandmaxControls;
  end;
end;


function  TfrmRandmax.FindPath(pRoot: String; var pNewPath: String): Boolean;
begin
  result := TfrmChooseDir.Execute(pRoot, pNewPath);
end;

procedure TfrmRandmax.FormResize(Sender: TObject);
begin
  AlignRandmaxControls;
end;

procedure TfrmRandmax.FormCanResize(Sender: TObject; var NewWidth,
  NewHeight: Integer; var Resize: Boolean);
begin
  NewWidth := max(NewWidth, 500);
  Resize := True;
end;

end.
