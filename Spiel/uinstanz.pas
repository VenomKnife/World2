unit uInstanz;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, uTypen, uMonster;

type
  TInstanzBereich = record
    MinLevel: integer;
    MaxLevel: integer;
    ZielLevel: integer;
  end;

  TInstanzManager = class
  public
    AktiveInstanzIndex: integer;
    Bereiche: array of TInstanzBereich;
    AbgeschlosseneInstanzen: array of integer;
    AktuelleWave: integer;
    MaxWaves: integer;
    IstInInstanz: boolean;

    constructor Create;
    procedure AktualisiereInstanzen(spielerLevel: integer);
    function GetAktiveInstanz: TInstanzBereich;
    function IstInstanzAbgeschlossen(index: integer): boolean;
    function KannInstanzStarten(spielerLevel, index: integer): boolean;
    function StarteInstanzByIndex(spielerLevel, index: integer): boolean;
    procedure SchliesseAktiveInstanzAb;
    procedure VerlasseInstanz;
    function ErstelleWaveMonster: TMonster;
    function BerechneExpMultiplikator: double;
  end;

implementation

constructor TInstanzManager.Create;
begin
  AktiveInstanzIndex := -1;
  SetLength(AbgeschlosseneInstanzen, 0);
  AktuelleWave := 0;
  MaxWaves := MAX_INSTANZ_WAVES;
  IstInInstanz := False;
  AktualisiereInstanzen(1);
end;

procedure TInstanzManager.AktualisiereInstanzen(spielerLevel: integer);
var
  anzahl, i: integer;
begin
  anzahl := (spielerLevel div 10) + 2;
  if anzahl < 3 then anzahl := 3;

  SetLength(Bereiche, anzahl);
  for i := 0 to anzahl - 1 do
  begin
    if i = 0 then
      Bereiche[i].MinLevel := 1
    else
      Bereiche[i].MinLevel := i * 10;

    Bereiche[i].MaxLevel := (i + 1) * 10;
    Bereiche[i].ZielLevel := Bereiche[i].MaxLevel - 2;
  end;
end;

function TInstanzManager.GetAktiveInstanz: TInstanzBereich;
begin
  if (AktiveInstanzIndex >= 0) and (AktiveInstanzIndex < Length(Bereiche)) then
    Result := Bereiche[AktiveInstanzIndex]
  else
  begin
    Result.MinLevel := 1;
    Result.MaxLevel := 10;
    Result.ZielLevel := 8;
  end;
end;

function TInstanzManager.IstInstanzAbgeschlossen(index: integer): boolean;
var
  i: integer;
begin
  Result := False;
  for i := 0 to High(AbgeschlosseneInstanzen) do
    if AbgeschlosseneInstanzen[i] = index then
    begin
      Result := True;
      Exit;
    end;
end;

function TInstanzManager.KannInstanzStarten(spielerLevel, index: integer): boolean;
begin
  Result := False;
  if IstInInstanz then Exit;
  if (index < 0) or (index >= Length(Bereiche)) then Exit;
  Result := (spielerLevel >= Bereiche[index].MinLevel);
end;

function TInstanzManager.StarteInstanzByIndex(spielerLevel, index: integer): boolean;
begin
  Result := False;
  AktualisiereInstanzen(spielerLevel);
  if KannInstanzStarten(spielerLevel, index) then
  begin
    IstInInstanz := True;
    AktiveInstanzIndex := index;
    AktuelleWave := 1;
    Result := True;
  end;
end;

procedure TInstanzManager.SchliesseAktiveInstanzAb;
begin
  if (AktiveInstanzIndex >= 0) and (not IstInstanzAbgeschlossen(AktiveInstanzIndex)) then
  begin
    SetLength(AbgeschlosseneInstanzen, Length(AbgeschlosseneInstanzen) + 1);
    AbgeschlosseneInstanzen[High(AbgeschlosseneInstanzen)] := AktiveInstanzIndex;
  end;
  VerlasseInstanz;
end;

procedure TInstanzManager.VerlasseInstanz;
begin
  IstInInstanz := False;
  AktiveInstanzIndex := -1;
  AktuelleWave := 0;
end;

function TInstanzManager.BerechneExpMultiplikator: double;
begin
  if not IstInInstanz then
    Result := 1.0
  else
    Result := 1.45 + (AktuelleWave * 0.02);
end;

function TInstanzManager.ErstelleWaveMonster: TMonster;
var
  b: TInstanzBereich;
  waveLevel, mLeben, mStaerke, mZauber, mMana, mDeff: integer;
  fortschritt: double;
begin
  b := GetAktiveInstanz;
  fortschritt := (AktuelleWave - 1) / (MaxWaves - 1);
  waveLevel := b.MinLevel + Round(fortschritt * (b.ZielLevel - b.MinLevel));
  if waveLevel < 1 then waveLevel := 1;

  if AktuelleWave = 10 then
  begin
    mLeben   := Round((40 + waveLevel * 22) * 1.25);
    mStaerke := Round((3 + waveLevel * 1.5) * 1.02);
    mZauber  := Round((2 + waveLevel * 1.3) * 1.02);
    mMana    := 35 + waveLevel * 10;
    mDeff    := Round((1 + waveLevel * 0.8) * 0.95);

    Result := TMonster.Create(
      'ZWISCHENBOSS: Wächter-Hauptmann (W10)',
      waveLevel, mLeben, mStaerke, mZauber, mMana, mDeff,
      'bilder/boss.png', True, False
    );
    Exit;
  end;

  if AktuelleWave = 20 then
  begin
    mLeben   := Round((40 + waveLevel * 22) * 1.40);
    mStaerke := Round((3 + waveLevel * 1.5) * 1.08);
    mZauber  := Round((2 + waveLevel * 1.3) * 1.08);
    mMana    := 45 + waveLevel * 12;
    mDeff    := Round((1 + waveLevel * 0.8) * 1.00);

    Result := TMonster.Create(
      'ZWISCHENBOSS: Dunkler General (W20)',
      waveLevel, mLeben, mStaerke, mZauber, mMana, mDeff,
      'bilder/boss.png', True, False
    );
    Exit;
  end;

  if AktuelleWave >= MaxWaves then
  begin
    mLeben   := Round((40 + b.ZielLevel * 22) * 1.55);
    mStaerke := Round((3 + b.ZielLevel * 1.5) * 1.12);
    mZauber  := Round((2 + b.ZielLevel * 1.3) * 1.12);
    mMana    := 50 + b.ZielLevel * 12;
    mDeff    := Round((1 + b.ZielLevel * 0.8) * 1.05);

    Result := TMonster.Create(
      'ENDBOSS: Schattenlord [Lv.' + IntToStr(b.MinLevel) + '-' + IntToStr(b.MaxLevel) + ']',
      b.ZielLevel, mLeben, mStaerke, mZauber, mMana, mDeff,
      'bilder/boss.png', True, False
    );
    Exit;
  end;

  Result := TMonster.ErstelleLevelMonster(waveLevel, False, False);
  Result.Name := '[W' + IntToStr(AktuelleWave) + '] ' + Result.Name;
end;

end.

