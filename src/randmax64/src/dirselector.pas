unit DirSelector;

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, Dialogs,
  StdCtrls, Buttons, ExtCtrls, Grids, Outline, DirOutln;

type
  TfrmChooseDir = class(TForm)
    Panel1: TPanel;
    BitBtn1: TBitBtn;
    BitBtn2: TBitBtn;
    Panel2: TPanel;
    DirectoryOutline1: TDirectoryOutline;
  private
    { Private-Deklarationen }
  public
    { Public-Deklarationen }
    class function Execute(pRoot: String; var pNewPath: String): Boolean;
  end;

var
  frmChooseDir: TfrmChooseDir;

implementation

{$R *.DFM}

class function TfrmChooseDir.Execute(pRoot: String; var pNewPath: String): Boolean;
begin
  frmChooseDir := TfrmChooseDir.Create(Application);
  try
    if (pRoot <> '')
    then frmChooseDir.DirectoryOutline1.Directory := pRoot;
  except
    ShowMessage('Path not found.');    
  end;
  result := (frmChooseDir.ShowModal = mrOK);
  if (result)
  then pNewPath := frmChooseDir.DirectoryOutline1.Directory;

  frmChooseDir.free;
end;

end.
