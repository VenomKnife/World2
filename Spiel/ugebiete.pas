unit uGebiete;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, uMonster;

type
  TGebietInfo = record
    Name: string;
    MinLevel: integer;
    MaxLevel: integer;
    DropText: string;
  end;

  TGebietManager = class
  public
    AktuellesGebietIndex: integer;
    IstInFarmGebiet: boolean;
    Gebiete: array of TGebietInfo;

    constructor Create;
    procedure AktualisiereGebiete(spielerLevel: integer);
    function GetAktuellesGebiet: TGebietInfo;
    function KannGebietBetreten(spielerLevel, index: integer): boolean;
    function BetreteGebiet(index, spielerLevel: integer): boolean;
    procedure VerlasseGebiet;
    function BerechneMonsterLevel(spielerLevel: integer): integer;
    function ErstelleGebietMonster(spielerLevel: integer; istBoss: boolean): TMonster;
  end;

implementation

constructor TGebietManager.Create;
begin
  AktuellesGebietIndex := -1;
  IstInFarmGebiet := False;
  AktualisiereGebiete(1);
end;

procedure TGebietManager.AktualisiereGebiete(spielerLevel: integer);
var
  anzahl, i: integer;
  namen: array[0..7] of string = (
    'Grünwald-Pfad',
    'Verlassene Ruinen',
    'Düsterklamm',
    'Glutstein-Gipfel',
    'Frostnarben-Tal',
    'Sumpf der Verlorenen',
    'Drachenzahn-Grat',
    'Schattenreich'
  );
begin
  anzahl := (spielerLevel div 10) + 3;
  if anzahl < 6 then anzahl := 6;

  SetLength(Gebiete, anzahl);
  for i := 0 to anzahl - 1 do
  begin
    if i = 0 then
      Gebiete[i].MinLevel := 1
    else
      Gebiete[i].MinLevel := i * 10;

    Gebiete[i].MaxLevel := (i + 1) * 10;

    if i <= 7 then
      Gebiete[i].Name := namen[i] + ' [Lv.' + IntToStr(Gebiete[i].MinLevel) + '-' + IntToStr(Gebiete[i].MaxLevel) + ']'
    else
      Gebiete[i].Name := 'Abgrund-Ebene ' + IntToStr(i + 1) + ' [Lv.' + IntToStr(Gebiete[i].MinLevel) + '-' + IntToStr(Gebiete[i].MaxLevel) + ']';

    case i of
      0: Gebiete[i].DropText := 'Drops: Bärengalle (2,5%)';
      1: Gebiete[i].DropText := 'Drops: Bärengalle (4,5%), Weißer Stein (1%)';
      2: Gebiete[i].DropText := 'Drops: Bärengalle (5,5%), Weißer Stein (2,5%), Roter Stein (1%)';
      3: Gebiete[i].DropText := 'Drops: Bärengalle (6%), Weißer Stein (3,5%), Roter Stein (1,8%)';
    else
      Gebiete[i].DropText := 'Drops: Bärengalle (7%), Weißer Stein (4,5%), Roter Stein (2,5%)';
    end;
  end;
end;

function TGebietManager.GetAktuellesGebiet: TGebietInfo;
begin
  if (AktuellesGebietIndex >= 0) and (AktuellesGebietIndex < Length(Gebiete)) then
    Result := Gebiete[AktuellesGebietIndex]
  else
  begin
    Result.Name := 'Level-Grounds';
    Result.MinLevel := 1;
    Result.MaxLevel := 999;
    Result.DropText := '';
  end;
end;

function TGebietManager.KannGebietBetreten(spielerLevel, index: integer): boolean;
begin
  Result := False;
  if (index < 0) or (index >= Length(Gebiete)) then Exit;
  Result := (spielerLevel >= Gebiete[index].MinLevel);
end;

function TGebietManager.BetreteGebiet(index, spielerLevel: integer): boolean;
begin
  Result := False;
  AktualisiereGebiete(spielerLevel);
  if KannGebietBetreten(spielerLevel, index) then
  begin
    AktuellesGebietIndex := index;
    IstInFarmGebiet := True;
    Result := True;
  end;
end;

procedure TGebietManager.VerlasseGebiet;
begin
  IstInFarmGebiet := False;
  AktuellesGebietIndex := -1;
end;

function TGebietManager.BerechneMonsterLevel(spielerLevel: integer): integer;
var
  g: TGebietInfo;
  zielLv: integer;
begin
  g := GetAktuellesGebiet;
  zielLv := spielerLevel - 1 + Random(3);
  if zielLv < g.MinLevel then zielLv := g.MinLevel;
  if zielLv > g.MaxLevel then zielLv := g.MaxLevel;
  Result := zielLv;
end;

function TGebietManager.ErstelleGebietMonster(spielerLevel: integer; istBoss: boolean): TMonster;
var
  mLv: integer;
  g: TGebietInfo;
begin
  g := GetAktuellesGebiet;
  if istBoss then
    Result := TMonster.ErstelleLevelMonster(g.MaxLevel - 1, True, False)
  else
  begin
    mLv := BerechneMonsterLevel(spielerLevel);
    Result := TMonster.ErstelleLevelMonster(mLv, False, False);
  end;
end;

end.

