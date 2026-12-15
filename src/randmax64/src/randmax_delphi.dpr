program randmax_delphi;

uses
  Forms,
  randmax_gui in 'randmax_gui.pas' {frmRandmax},
  RANDMAX in 'RANDMAX.PAS',
  rnd_util in 'rnd_util.pas',
  rand_IO in 'rand_IO.pas',
  rnd_type in 'rnd_type.pas',
  DirSelector in 'DirSelector.pas' {frmChooseDir};

{$R *.RES}

begin
  Application.Initialize;
  Application.Title := 'Randmax';
  Application.CreateForm(TfrmRandmax, frmRandmax);
  Application.CreateForm(TfrmChooseDir, frmChooseDir);
  Application.Run;
end.
