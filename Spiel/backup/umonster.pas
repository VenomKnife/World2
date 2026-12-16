unit uMonster;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, uSkills;

type
  TMonster = class
  public
    Name: string;
    Level: integer;
    Leben: integer;
    MaxLeben: integer;
    Staerke: integer;
    Zauber: integer;
    Mana: integer;
    MaxMana: integer;
    Deff: integer;
    BildPfad: string;
    IstBoss: boolean;
    IstElite: boolean;
    Skills: TSkillSet;

    constructor Create(aName: string; aLevel, aLeben, aStaerke, aZauber, aMana, aDeff: integer;
      aBildPfad: string; aIstBoss: boolean = False; aIstElite: boolean = False);
    destructor Destroy; override;
    function SchadenNehmen(schaden: integer): integer;
    function IstAmLeben: boolean;

    class function ErstelleLevelMonster(zielLevel: integer; aIstBoss: boolean; erzwingeElite: boolean = False): TMonster;
    class function ErstelleLevelGroundMonster(pLevel, pLeben, pStaerke, pZauber, pMana, pDeff: integer; aIstBoss: boolean): TMonster;
    class function ErstelleEinfachesMonster(zielLevel: integer): TMonster;
  end;

implementation

constructor TMonster.Create(aName: string; aLevel, aLeben, aStaerke, aZauber, aMana, aDeff: integer;
  aBildPfad: string; aIstBoss: boolean = False; aIstElite: boolean = False);
begin
  Name := aName;
  Level := aLevel;
  Leben := aLeben;
  MaxLeben := aLeben;
  Staerke := aStaerke;
  Zauber := aZauber;
  Mana := aMana;
  MaxMana := aMana;
  Deff := aDeff;
  BildPfad := aBildPfad;
  IstBoss := aIstBoss;
  IstElite := aIstElite;
  Skills := TSkillSet.CreateMonsterSkills(aIstBoss or aIstElite);
end;

destructor TMonster.Destroy;
begin
  if Skills <> nil then
    Skills.Free;
  inherited Destroy;
end;

function TMonster.SchadenNehmen(schaden: integer): integer;
var
  echterSchaden: integer;
begin
  echterSchaden := schaden - (Deff div 4);
  if echterSchaden < Round(schaden * 0.45) then
    echterSchaden := Round(schaden * 0.45);
  if echterSchaden < 3 then
    echterSchaden := 3;

  Leben := Leben - echterSchaden;
  if Leben < 0 then
    Leben := 0;

  Result := echterSchaden;
end;

function TMonster.IstAmLeben: boolean;
begin
  Result := (Leben > 0);
end;

class function TMonster.ErstelleLevelMonster(zielLevel: integer; aIstBoss: boolean; erzwingeElite: boolean = False): TMonster;
var
  typ, roll: integer;
  mName, mBild: string;
  mLeben, mStaerke, mZauber, mMana, mDeff: integer;
  eliteAktiv: boolean;
  statFaktor: double;
begin
  if zielLevel < 1 then zielLevel := 1;

  mLeben   := 40 + (zielLevel * 22);
  mStaerke := 3 + Round(zielLevel * 1.5);
  mZauber  := 2 + Round(zielLevel * 1.3);
  mMana    := 25 + (zielLevel * 8);
  mDeff    := 1 + Round(zielLevel * 0.8);

  if aIstBoss then
  begin
    mLeben   := Round(mLeben * 1.85);
    mStaerke := Round(mStaerke * 1.18);
    mZauber  := Round(mZauber * 1.18);
    mMana    := Round(mMana * 1.30);
    mDeff    := Round(mDeff * 1.10);

    Result := TMonster.Create(
      'BOSS: Schattenlord (Lv.' + IntToStr(zielLevel) + ')',
      zielLevel, mLeben, mStaerke, mZauber, mMana, mDeff,
      'bilder/boss.png', True, False
    );
    Exit;
  end;

  roll := Random(100);
  eliteAktiv := erzwingeElite or (roll < 22);

  if eliteAktiv then
    statFaktor := 1.18 + (Random(12) / 100.0)
  else
    statFaktor := 0.88 + (Random(18) / 100.0);

  mLeben   := Round(mLeben * statFaktor);
  mStaerke := Round(mStaerke * statFaktor);
  mZauber  := Round(mZauber * statFaktor);
  mDeff    := Round(mDeff * statFaktor);

  typ := Random(4);
  case typ of
    0: begin
         mName := 'Goblin-Späher';
         Inc(mStaerke, 1);
         mBild := 'bilder/goblin.png';
       end;
    1: begin
         mName := 'Skelett-Magier';
         Inc(mZauber, 1);
         Inc(mMana, 12);
         mBild := 'bilder/skelett.png';
       end;
    2: begin
         mName := 'Ork-Wächter';
         Inc(mLeben, 12 + zielLevel * 2);
         mBild := 'bilder/ork.png';
       end;
  else
    begin
      mName := 'Schattenwolf';
      Inc(mStaerke, 1);
      mBild := 'bilder/wolf.png';
    end;
  end;

  if eliteAktiv then
    mName := 'ELITE: ' + mName + ' (Lv.' + IntToStr(zielLevel) + ')'
  else
    mName := mName + ' (Lv.' + IntToStr(zielLevel) + ')';

  Result := TMonster.Create(mName, zielLevel, mLeben, mStaerke, mZauber, mMana, mDeff, mBild, False, eliteAktiv);
end;

class function TMonster.ErstelleLevelGroundMonster(pLevel, pLeben, pStaerke, pZauber, pMana, pDeff: integer; aIstBoss: boolean): TMonster;
var
  typ: integer;
  mName, mBild: string;
  mLeben, mStaerke, mZauber, mMana, mDeff: integer;
  eliteAktiv: boolean;
  faktor: double;
begin
  if aIstBoss then
  begin
    mLeben   := Round(pLeben * 1.35);
    mStaerke := Round(pStaerke * 0.92);
    mZauber  := Round(pZauber * 0.92);
    mMana    := Round(pMana * 1.15);
    mDeff    := Round(pDeff * 0.88);
    if mLeben < 80 then mLeben := 80;
    if mStaerke < 5 then mStaerke := 5;

    Result := TMonster.Create(
      'LG-BOSS: Uralter Wächter (Lv.' + IntToStr(pLevel) + ')',
      pLevel, mLeben, mStaerke, mZauber, mMana, mDeff,
      'bilder/boss.png', True, False
    );
    Exit;
  end;

  eliteAktiv := (Random(100) < 20);
  if eliteAktiv then
    faktor := 0.85 + (Random(12) / 100.0)
  else
    faktor := 0.65 + (Random(18) / 100.0);

  mLeben   := Round(pLeben * faktor);
  mStaerke := Round(pStaerke * faktor);
  mZauber  := Round(pZauber * faktor);
  mMana    := Round(pMana * faktor);
  mDeff    := Round(pDeff * (faktor * 0.85));

  if mLeben < 30 then mLeben := 30;
  if mStaerke < 3 then mStaerke := 3;
  if mZauber < 1 then mZauber := 1;

  typ := Random(4);
  case typ of
    0: begin mName := 'Wilder Goblin'; mBild := 'bilder/goblin.png'; end;
    1: begin mName := 'Knochenmagier'; mBild := 'bilder/skelett.png'; end;
    2: begin mName := 'Eisen-Ork'; mBild := 'bilder/ork.png'; end;
  else
    begin mName := 'Mondwolf'; mBild := 'bilder/wolf.png'; end;
  end;

  if eliteAktiv then
    mName := 'ELITE: ' + mName + ' (Lv.' + IntToStr(pLevel) + ')'
  else
    mName := mName + ' (Lv.' + IntToStr(pLevel) + ')';

  Result := TMonster.Create(mName, pLevel, mLeben, mStaerke, mZauber, mMana, mDeff, mBild, False, eliteAktiv);
end;

class function TMonster.ErstelleEinfachesMonster(zielLevel: integer): TMonster;
var
  mLeben, mStaerke, mZauber, mMana, mDeff: integer;
begin
  if zielLevel < 1 then zielLevel := 1;
  mLeben   := 30 + (zielLevel * 15);
  mStaerke := 2 + Round(zielLevel * 1.1);
  mZauber  := 1 + Round(zielLevel * 1.0);
  mMana    := 20 + (zielLevel * 6);
  mDeff    := Round(zielLevel * 0.6);

  Result := TMonster.Create(
    'Schwacher Goblin (Lv.' + IntToStr(zielLevel) + ')',
    zielLevel, mLeben, mStaerke, mZauber, mMana, mDeff,
    'bilder/goblin.png', False, False
  );
end;

end.

