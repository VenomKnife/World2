unit main;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ComCtrls, StdCtrls,
  Grids, Types, ExtCtrls;

type
  TForm1 = class(TForm)
    Button1: TButton;
    Label1: TLabel;
    Label2: TLabel;
    ProgressBar1: TProgressBar;
    StringGrid1: TStringGrid;
    Timer1: TTimer;
    procedure Button1Click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure StringGrid1ButtonClick(Sender: TObject; aCol, aRow: Integer);
    procedure Timer1Timer(Sender: TObject);
  private

  public

  end;

var
  Form1: TForm1;
  level: integer = 1;
  Punkte: integer = 0;

  str: integer = 1;
  leben: integer = 100;
  zaub: integer = 1;
  mana: integer = 50;
  deff: integer = 1;

  blauWert: integer = 100;
  hellerWerden: boolean = True;

implementation

{$R *.lfm}

procedure TForm1.Button1Click(Sender: TObject);
begin
  ProgressBar1.Position := ProgressBar1.Position + 25;

  if ProgressBar1.Position >= ProgressBar1.Max then
  begin
    level := level + 1;
    Punkte := Punkte + 3;
    ProgressBar1.Position := 0;
    ProgressBar1.Max := ProgressBar1.Max + 15;
    Label1.Caption := 'Level ' + IntToStr(level);
    Label2.Caption := 'Punkte: ' + IntToStr(Punkte);
    StringGrid1.Columns[1].Visible := True;

    Label2.Font.Style := [fsBold];
    Timer1.Enabled := True;

    ShowMessage('Level Up! Level ' + IntToStr(level));
  end;
end;

procedure TForm1.FormCreate(Sender: TObject);
begin
  Label1.Caption := 'Level ' + IntToStr(level);
  Label2.Caption := 'Punkte: ' + IntToStr(Punkte);

  StringGrid1.Cells[0, 1] := 'Leben';
  StringGrid1.Cells[0, 2] := 'Stärke';
  StringGrid1.Cells[0, 3] := 'Zauber';
  StringGrid1.Cells[0, 4] := 'Mana';
  StringGrid1.Cells[0, 5] := 'Deff';

  StringGrid1.Cells[1, 1] := IntToStr(leben);
  StringGrid1.Cells[1, 2] := IntToStr(str);
  StringGrid1.Cells[1, 3] := IntToStr(zaub);
  StringGrid1.Cells[1, 4] := IntToStr(mana);
  StringGrid1.Cells[1, 5] := IntToStr(deff);

  StringGrid1.Columns[1].Visible := False;
end;

procedure TForm1.StringGrid1ButtonClick(Sender: TObject; aCol, aRow: Integer);
begin
  if Punkte > 0 then
  begin
    case aRow of
      1: begin
           leben := leben + 10;
           StringGrid1.Cells[1, 1] := IntToStr(leben);
         end;
      2: begin
           str := str + 1;
           StringGrid1.Cells[1, 2] := IntToStr(str);
         end;
      3: begin
           zaub := zaub + 1;
           StringGrid1.Cells[1, 3] := IntToStr(zaub);
         end;
      4: begin
           mana := mana + 10;
           StringGrid1.Cells[1, 4] := IntToStr(mana);
         end;
      5: begin
           deff := deff + 1;
           StringGrid1.Cells[1, 5] := IntToStr(deff);
         end;
    end;

    Punkte := Punkte - 1;
    Label2.Caption := 'Punkte: ' + IntToStr(Punkte);

    if Punkte <= 0 then
    begin
      StringGrid1.Columns[1].Visible := False;
      Timer1.Enabled := False;
      Label2.Font.Color := clDefault;
      Label2.Font.Style := [];
    end;
  end;
end;

procedure TForm1.Timer1Timer(Sender: TObject);
begin
  if hellerWerden then
  begin
    blauWert := blauWert + 35;
    if blauWert >= 255 then
    begin
      blauWert := 255;
      hellerWerden := False;
    end;
  end
  else
  begin
    blauWert := blauWert - 35;
    if blauWert <= 0 then
    begin
      blauWert := 0;
      hellerWerden := True;
    end;
  end;

  Label2.Font.Color := RGBToColor(0, blauWert div 2, blauWert);
  StringGrid1.Columns[1].Color := RGBToColor(255 - (blauWert div 2), 255 - (blauWert div 3), 255);
end;


end.

