unit uSpieler;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TSpieler = class
  public
    Level: integer;
    Punkte: integer;
    Exp: integer;
    MaxExp: integer;

    Str: integer;
    BasisLeben: integer;
    Leben: integer;
    Zaub: integer;
    Mana: integer;
    MaxMana: integer;
    Deff: integer;

    constructor Create;
    function BerechneMaxLeben(bonusLeben, bonusDeff: integer): integer;
    function BerechneMaxMana(bonusMana: integer): integer;
    function BerechneGesamtDeff(bonusDeff: integer): integer;
    function BerechneAktiveStaerke(bonusStr: integer; hatStaerkeBuff: boolean): integer;
    function BerechneAktivenZauber(bonusZaub: integer; hatZauberBuff: boolean): integer;
    function BerechneNormalSchaden(bonusStr: integer; hatStaerkeBuff: boolean): integer;

    function GebeExp(menge, bonusLeben, bonusMana, bonusDeff: integer): boolean;
    procedure StelleKomplettWiederHer(bonusLeben, bonusMana, bonusDeff: integer);
    function SkilleAttribut(zeile: integer): boolean;
  end;

implementation

constructor TSpieler.Create;
begin
  Level := 1;
  Punkte := 0;
  Exp := 0;
  MaxExp := 100;

  Str := 8;
  BasisLeben := 120;
  Zaub := 3;
  Mana := 60;
  MaxMana := 60;
  Deff := 2;

  Leben := BerechneMaxLeben(0, 0);
end;

function TSpieler.BerechneGesamtDeff(bonusDeff: integer): integer;
begin
  Result := Deff + bonusDeff;
end;

function TSpieler.BerechneMaxLeben(bonusLeben, bonusDeff: integer): integer;
begin
  Result := BasisLeben + bonusLeben + (BerechneGesamtDeff(bonusDeff) * 20);
end;

function TSpieler.BerechneMaxMana(bonusMana: integer): integer;
begin
  Result := MaxMana + bonusMana;
end;

function TSpieler.BerechneAktiveStaerke(bonusStr: integer; hatStaerkeBuff: boolean): integer;
var
  gesamtStr: integer;
begin
  gesamtStr := Str + bonusStr;
  if hatStaerkeBuff then
    Result := Round(gesamtStr * 1.35) + 2
  else
    Result := gesamtStr;
end;

function TSpieler.BerechneAktivenZauber(bonusZaub: integer; hatZauberBuff: boolean): integer;
var
  gesamtZaub: integer;
begin
  gesamtZaub := Zaub + bonusZaub;
  if hatZauberBuff then
    Result := Round(gesamtZaub * 1.40) + 3
  else
    Result := gesamtZaub;
end;

function TSpieler.BerechneNormalSchaden(bonusStr: integer; hatStaerkeBuff: boolean): integer;
begin
  Result := BerechneAktiveStaerke(bonusStr, hatStaerkeBuff) * 2;
end;

procedure TSpieler.StelleKomplettWiederHer(bonusLeben, bonusMana, bonusDeff: integer);
begin
  Leben := BerechneMaxLeben(bonusLeben, bonusDeff);
  Mana := BerechneMaxMana(bonusMana);
end;

function TSpieler.GebeExp(menge, bonusLeben, bonusMana, bonusDeff: integer): boolean;
begin
  Result := False;
  Exp := Exp + menge;

  while Exp >= MaxExp do
  begin
    Level := Level + 1;
    Punkte := Punkte + 2;
    Exp := Exp - MaxExp;
    MaxExp := MaxExp + 15;
    StelleKomplettWiederHer(bonusLeben, bonusMana, bonusDeff);
    Result := True;
  end;
end;

function TSpieler.SkilleAttribut(zeile: integer): boolean;
begin
  Result := False;
  if Punkte <= 0 then Exit;

  case zeile of
    1: begin
         BasisLeben := BasisLeben + 15;
         Leben := Leben + 15;
       end;
    2: Str := Str + 2;
    3: Zaub := Zaub + 2;
    4: begin
         MaxMana := MaxMana + 15;
         Mana := Mana + 15;
       end;
    5: begin
         Deff := Deff + 1;
         Leben := Leben + 20;
       end;
  else
    Exit;
  end;

  Punkte := Punkte - 1;
  Result := True;
end;

end.

