unit uSkills;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TSkill = class
  public
    Name: string;
    BasisManaKosten: integer;
    ManaProLevel: double;
    MaxCooldown: integer;
    AktuellerCooldown: integer;
    GrundSchaden: integer;
    StaerkeFaktor: double;
    ZauberFaktor: double;
    ManaFaktor: double;
    HeilAnteil: double;
    IstUltimativ: boolean;

    constructor Create(aName: string; aMana: integer; aManaProLv: double; aCooldown, aGrundSchaden: integer;
      aStrFaktor, aZaubFaktor, aManaFaktor, aHeilAnteil: double; aUlt: boolean = False);
    function GetManaKosten(level: integer): integer;
    function IstBereit(aktuellesMana, level: integer): boolean;
    function BerechneWert(staerke, zauber, maxMana: integer): integer;
    procedure SetzeCooldown;
    procedure RundeVorbei;
    procedure Reset;
  end;

  TSkillSet = class
  public
    Skills: array[1..4] of TSkill;
    constructor CreateSpielerSkills;
    constructor CreateMonsterSkills(istBoss: boolean);
    destructor Destroy; override;
    procedure RundenTick;
    procedure ResetAlle;
  end;

implementation

constructor TSkill.Create(aName: string; aMana: integer; aManaProLv: double; aCooldown, aGrundSchaden: integer;
  aStrFaktor, aZaubFaktor, aManaFaktor, aHeilAnteil: double; aUlt: boolean = False);
begin
  Name := aName;
  BasisManaKosten := aMana;
  ManaProLevel := aManaProLv;
  MaxCooldown := aCooldown;
  AktuellerCooldown := 0;
  GrundSchaden := aGrundSchaden;
  StaerkeFaktor := aStrFaktor;
  ZauberFaktor := aZaubFaktor;
  ManaFaktor := aManaFaktor;
  HeilAnteil := aHeilAnteil;
  IstUltimativ := aUlt;
end;

function TSkill.GetManaKosten(level: integer): integer;
begin
  Result := BasisManaKosten + Round((level - 1) * ManaProLevel);
  if Result < 1 then
    Result := 1;
end;

function TSkill.IstBereit(aktuellesMana, level: integer): boolean;
begin
  Result := (AktuellerCooldown = 0) and (aktuellesMana >= GetManaKosten(level));
end;

function TSkill.BerechneWert(staerke, zauber, maxMana: integer): integer;
begin
  Result := GrundSchaden + Round((staerke * StaerkeFaktor) + (zauber * ZauberFaktor) + (maxMana * ManaFaktor));
  if Result < 1 then
    Result := 1;
end;

procedure TSkill.SetzeCooldown;
begin
  AktuellerCooldown := MaxCooldown;
end;

procedure TSkill.RundeVorbei;
begin
  if AktuellerCooldown > 0 then
    Dec(AktuellerCooldown);
end;

procedure TSkill.Reset;
begin
  AktuellerCooldown := 0;
end;

constructor TSkillSet.CreateSpielerSkills;
begin
  Skills[1] := TSkill.Create('Wuchtschlag', 20, 2.2, 3, 8, 2.2, 0.4, 0.05, 0.0, False);
  Skills[2] := TSkill.Create('Arkanblitz', 28, 3.0, 4, 12, 1.5, 1.8, 0.09, 0.0, False);
  Skills[3] := TSkill.Create('Lichtsegen', 26, 2.8, 4, 2, 0.2, 0.8, 0.04, 0.25, False);
  Skills[4] := TSkill.Create('ULT: Götterzorn', 50, 4.5, 6, 22, 3.1, 2.3, 0.14, 0.0, True);
end;

constructor TSkillSet.CreateMonsterSkills(istBoss: boolean);
begin
  Skills[1] := TSkill.Create('Klauenhieb', 12, 1.0, 2, 4, 1.4, 0.4, 0.03, 0.0, False);
  Skills[2] := TSkill.Create('Dunkler Stoß', 18, 1.5, 3, 6, 1.2, 1.3, 0.05, 0.0, False);
  Skills[3] := TSkill.Create('Regeneration', 18, 1.5, 4, 5, 0.4, 0.9, 0.03, 0.18, False);
  if istBoss then
    Skills[4] := TSkill.Create('ULT: Schattensturm', 32, 2.0, 5, 16, 2.0, 1.7, 0.08, 0.0, True)
  else
    Skills[4] := nil;
end;

destructor TSkillSet.Destroy;
var
  i: integer;
begin
  for i := 1 to 4 do
    if Skills[i] <> nil then
      Skills[i].Free;
  inherited Destroy;
end;

procedure TSkillSet.RundenTick;
var
  i: integer;
begin
  for i := 1 to 4 do
    if Skills[i] <> nil then
      Skills[i].RundeVorbei;
end;

procedure TSkillSet.ResetAlle;
var
  i: integer;
begin
  for i := 1 to 4 do
    if Skills[i] <> nil then
      Skills[i].Reset;
end;

end.

