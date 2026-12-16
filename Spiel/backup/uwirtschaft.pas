unit uWirtschaft;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TSegenTyp = (stSelten, stUltra, stLegendaer);
  TMaterialTyp = (mtBaerengalle, mtWeisserStein, mtRoterStein);

  TWirtschaftManager = class
  public
    Gold: integer;
    SegenSelten: integer;
    SegenUltra: integer;
    SegenLegendaer: integer;

    Materialien: array[TMaterialTyp] of integer;
    LetzterDropBildPfad: string;

    constructor Create;
    procedure AddGold(menge: integer);
    function BezahleGold(menge: integer): boolean;
    function BerechneMonsterGold(monsterLevel, spielerLevel: integer; istElite, istBoss, istInstanz: boolean): integer;

    function VersucheSegenDrop(istBoss, istElite: boolean): string;
    function VersucheMaterialDrop(gebietIndex: integer; ueberlevelt: boolean): string;

    function GetMaterialName(mat: TMaterialTyp): string;
    function GetUebersichtText: string;
  end;

implementation

constructor TWirtschaftManager.Create;
var
  m: TMaterialTyp;
begin
  Gold := 50;
  SegenSelten := 1;
  SegenUltra := 0;
  SegenLegendaer := 0;

  for m := Low(TMaterialTyp) to High(TMaterialTyp) do
    Materialien[m] := 0;

  LetzterDropBildPfad := '';
end;

procedure TWirtschaftManager.AddGold(menge: integer);
begin
  if menge > 0 then
    Inc(Gold, menge);
end;

function TWirtschaftManager.BezahleGold(menge: integer): boolean;
begin
  Result := False;
  if Gold >= menge then
  begin
    Dec(Gold, menge);
    Result := True;
  end;
end;

function TWirtschaftManager.BerechneMonsterGold(monsterLevel, spielerLevel: integer;
  istElite, istBoss, istInstanz: boolean): integer;
var
  basis: integer;
begin
  if monsterLevel < 1 then monsterLevel := 1;

  basis := 6 + (monsterLevel * 4) + Random(monsterLevel * 2 + 4);

  if istElite then
    basis := Round(basis * 1.45);

  if istInstanz then
    basis := Round(basis * 1.30);

  if istBoss then
    basis := Round(basis * 2.20) + (monsterLevel * 8);

  if (spielerLevel - monsterLevel) >= 6 then
  begin
    basis := Round(basis * 0.12);
    if basis < 1 then
      basis := 1;
  end;

  Result := basis;
end;

function TWirtschaftManager.VersucheSegenDrop(istBoss, istElite: boolean): string;
var
  chance, wurf: integer;
begin
  Result := '';
  chance := 4;
  if istElite then Inc(chance, 4);
  if istBoss then Inc(chance, 10);

  if Random(100) < chance then
  begin
    wurf := Random(100);
    if wurf < 65 then
    begin
      Inc(SegenSelten);
      LetzterDropBildPfad := 'bilder/segen_s.png';
      Result := ' | DROP: Schriftrolle des Segens (S)!';
    end
    else if wurf < 90 then
    begin
      Inc(SegenUltra);
      LetzterDropBildPfad := 'bilder/segen_u.png';
      Result := ' | DROP: Schriftrolle des Segens (U)!';
    end
    else
    begin
      Inc(SegenLegendaer);
      LetzterDropBildPfad := 'bilder/segen_l.png';
      Result := ' | DROP: Schriftrolle des Segens (L)!';
    end;
  end;
end;

function TWirtschaftManager.VersucheMaterialDrop(gebietIndex: integer; ueberlevelt: boolean): string;
var
  chance, wurf: integer;
begin
  Result := '';

  if ueberlevelt then
    chance := 2
  else
    chance := 22;

  if Random(100) >= chance then Exit;

  if gebietIndex = 0 then
  begin
    wurf := Random(100);
    if wurf < 55 then
    begin
      Inc(Materialien[mtBaerengalle]);
      if LetzterDropBildPfad = '' then
        LetzterDropBildPfad := 'bilder/mat_baerengalle.png';
      Result := ' | Material: +1 Bärengalle';
    end
    else if wurf < 85 then
    begin
      Inc(Materialien[mtWeisserStein]);
      if LetzterDropBildPfad = '' then
        LetzterDropBildPfad := 'bilder/mat_weisser_stein.png';
      Result := ' | Material: +1 Weißer Stein';
    end
    else
    begin
      Inc(Materialien[mtRoterStein]);
      if LetzterDropBildPfad = '' then
        LetzterDropBildPfad := 'bilder/mat_roter_stein.png';
      Result := ' | Material: +1 Roter Stein';
    end;
  end;
end;

function TWirtschaftManager.GetMaterialName(mat: TMaterialTyp): string;
begin
  case mat of
    mtBaerengalle: Result := 'Bärengalle';
    mtWeisserStein: Result := 'Weißer Stein';
    mtRoterStein: Result := 'Roter Stein';
  else
    Result := 'Material';
  end;
end;

function TWirtschaftManager.GetUebersichtText: string;
begin
  Result := 'Gold: ' + IntToStr(Gold) +
            '  |  Bärengalle: ' + IntToStr(Materialien[mtBaerengalle]) +
            ' | Weißer Stein: ' + IntToStr(Materialien[mtWeisserStein]) +
            ' | Roter Stein: ' + IntToStr(Materialien[mtRoterStein]);
end;

end.

