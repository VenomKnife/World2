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
  Skills[1] := TSkill.Create('Wuchtschlag', 18, 2.0, 2, 16, 3.2, 0.8, 0.06, 0.0, False);
  Skills[2] := TSkill.Create('Arkanblitz', 25, 2.6, 3, 24, 2.1, 3.0, 0.12, 0.0, False);
  Skills[3] := TSkill.Create('Lichtsegen', 24, 2.5, 4, 12, 0.4, 1.5, 0.06, 0.32, False);
  Skills[4] := TSkill.Create('ULT: Götterzorn', 45, 4.0, 5, 45, 4.8, 4.2, 0.20, 0.0, True);
end;

constructor TSkillSet.CreateMonsterSkills(istBoss: boolean);
begin
  Skills[1] := TSkill.Create('Klauenhieb', 14, 1.0, 3, 3, 1.15, 0.3, 0.02, 0.0, False);
  Skills[2] := TSkill.Create('Dunkler Stoß', 20, 1.4, 4, 5, 1.0, 1.1, 0.04, 0.0, False);
  Skills[3] := TSkill.Create('Regeneration', 22, 1.5, 5, 4, 0.3, 0.7, 0.02, 0.12, False);
  if istBoss then
    Skills[4] := TSkill.Create('ULT: Schattensturm', 35, 2.0, 6, 12, 1.45, 1.3, 0.06, 0.0, True)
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

