unit uStatistik;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TStatistik = class
  public
    MonsterLevelGrounds: integer;
    MonsterInstanzen: integer;
    Tode: integer;
    BosseBesiegt: integer;

    GenutztHeilKlein: integer;
    GenutztHeilMittel: integer;
    GenutztHeilGross: integer;
    GenutztMana: integer;
    GenutztStaerke: integer;
    GenutztZauber: integer;

    InstanzenAbgeschlossen: integer;
    GesamtExp: integer;
    StaersterNormalAngriff: integer;
    StaersterZauberSchaden: integer;

    constructor Create;
    procedure RegistriereNormalSchaden(dmg: integer);
    procedure RegistriereZauberSchaden(dmg: integer);
    procedure FuelleListe(ziel: TStrings);
  end;

implementation

constructor TStatistik.Create;
begin
  MonsterLevelGrounds := 0;
  MonsterInstanzen := 0;
  Tode := 0;
  BosseBesiegt := 0;

  GenutztHeilKlein := 0;
  GenutztHeilMittel := 0;
  GenutztHeilGross := 0;
  GenutztMana := 0;
  GenutztStaerke := 0;
  GenutztZauber := 0;

  InstanzenAbgeschlossen := 0;
  GesamtExp := 0;
  StaersterNormalAngriff := 0;
  StaersterZauberSchaden := 0;
end;

procedure TStatistik.RegistriereNormalSchaden(dmg: integer);
begin
  if dmg > StaersterNormalAngriff then
    StaersterNormalAngriff := dmg;
end;

procedure TStatistik.RegistriereZauberSchaden(dmg: integer);
begin
  if dmg > StaersterZauberSchaden then
    StaersterZauberSchaden := dmg;
end;

procedure TStatistik.FuelleListe(ziel: TStrings);
begin
  if ziel = nil then Exit;
  ziel.Clear;
  ziel.Add('=== KAMPF-STATISTIKEN ===');
  ziel.Add('Monster besiegt (Level-Grounds): ' + IntToStr(MonsterLevelGrounds));
  ziel.Add('Monster besiegt (Instanzen): ' + IntToStr(MonsterInstanzen));
  ziel.Add('Bosse insgesamt besiegt: ' + IntToStr(BosseBesiegt));
  ziel.Add('Instanzen erfolgreich beendet: ' + IntToStr(InstanzenAbgeschlossen));
  ziel.Add('Eigene Tode: ' + IntToStr(Tode));
  ziel.Add('');
  ziel.Add('=== REKORDE & FORTSCHRITT ===');
  ziel.Add('Gesamt-EXP gesammelt: ' + IntToStr(GesamtExp));
  ziel.Add('Stärkster Normal-Angriff: ' + IntToStr(StaersterNormalAngriff) + ' DMG');
  ziel.Add('Stärkster Zauber / Skill: ' + IntToStr(StaersterZauberSchaden) + ' DMG');
  ziel.Add('');
  ziel.Add('=== BENUTZTE TRÄNKE ===');
  ziel.Add('Kleiner Heiltrank (15%): ' + IntToStr(GenutztHeilKlein));
  ziel.Add('Mittlerer Heiltrank (30%): ' + IntToStr(GenutztHeilMittel));
  ziel.Add('Großer Heiltrank (55%): ' + IntToStr(GenutztHeilGross));
  ziel.Add('Manatrank (60%): ' + IntToStr(GenutztMana));
  ziel.Add('Stärketrank (3 Runden): ' + IntToStr(GenutztStaerke));
  ziel.Add('Zaubertrank (3 Runden): ' + IntToStr(GenutztZauber));
end;

end.

