unit uItems;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TInventar = class
  public
    HeilKlein: integer;
    HeilMittel: integer;
    HeilGross: integer;
    ManaTraenke: integer;
    StaerkeTraenke: integer;
    ZauberTraenke: integer;

    StaerkeBuffRunden: integer;
    ZauberBuffRunden: integer;
    LetzterDropBildPfad: string;

    constructor Create;
    function ErhalteZufallsDrop(istBoss: boolean): string;
    function NutzeHeiltrank(groesse: integer; maxLeben: integer): integer;
    function NutzeManatrank(maxMana: integer): integer;
    function NutzeStaerketrank: boolean;
    function NutzeZaubertrank: boolean;
    procedure RundenTick;
    procedure ResetBuffs;
  end;

implementation

constructor TInventar.Create;
begin
  HeilKlein := 2;
  HeilMittel := 1;
  HeilGross := 0;
  ManaTraenke := 2;
  StaerkeTraenke := 1;
  ZauberTraenke := 1;

  StaerkeBuffRunden := 0;
  ZauberBuffRunden := 0;
  LetzterDropBildPfad := '';
end;

function TInventar.ErhalteZufallsDrop(istBoss: boolean): string;
var
  wurf: integer;
begin
  Result := '';
  LetzterDropBildPfad := '';
  if (not istBoss) and (Random(100) >= 16) then Exit;

  wurf := Random(100);
  if istBoss then
  begin
    if wurf < 30 then
    begin
      Inc(HeilGross);
      LetzterDropBildPfad := 'bilder/trank_heil_l.png';
      Result := ' | Beute: +1 Großer Heiltrank (55%)!';
    end
    else if wurf < 55 then
    begin
      Inc(HeilMittel);
      LetzterDropBildPfad := 'bilder/trank_heil_m.png';
      Result := ' | Beute: +1 Mittlerer Heiltrank (30%)!';
    end
    else if wurf < 75 then
    begin
      Inc(ManaTraenke);
      LetzterDropBildPfad := 'bilder/trank_mana.png';
      Result := ' | Beute: +1 Manatrank (60%)!';
    end
    else if wurf < 88 then
    begin
      Inc(StaerkeTraenke);
      LetzterDropBildPfad := 'bilder/trank_staerke.png';
      Result := ' | Beute: +1 Stärketrank (+35% STR / 3 R.)!';
    end
    else
    begin
      Inc(ZauberTraenke);
      LetzterDropBildPfad := 'bilder/trank_zauber.png';
      Result := ' | Beute: +1 Zaubertrank (+40% Skill / 3 R.)!';
    end;
  end
  else
  begin
    if wurf < 36 then
    begin
      Inc(HeilKlein);
      LetzterDropBildPfad := 'bilder/trank_heil_s.png';
      Result := ' | Beute: +1 Kleiner Heiltrank (15%)!';
    end
    else if wurf < 58 then
    begin
      Inc(HeilMittel);
      LetzterDropBildPfad := 'bilder/trank_heil_m.png';
      Result := ' | Beute: +1 Mittlerer Heiltrank (30%)!';
    end
    else if wurf < 66 then
    begin
      Inc(HeilGross);
      LetzterDropBildPfad := 'bilder/trank_heil_l.png';
      Result := ' | Beute: +1 Großer Heiltrank (55%)!';
    end
    else if wurf < 86 then
    begin
      Inc(ManaTraenke);
      LetzterDropBildPfad := 'bilder/trank_mana.png';
      Result := ' | Beute: +1 Manatrank (60%)!';
    end
    else if wurf < 93 then
    begin
      Inc(StaerkeTraenke);
      LetzterDropBildPfad := 'bilder/trank_staerke.png';
      Result := ' | Beute: +1 Stärketrank (+35% STR / 3 R.)!';
    end
    else
    begin
      Inc(ZauberTraenke);
      LetzterDropBildPfad := 'bilder/trank_zauber.png';
      Result := ' | Beute: +1 Zaubertrank (+40% Skill / 3 R.)!';
    end;
  end;
end;

function TInventar.NutzeHeiltrank(groesse: integer; maxLeben: integer): integer;
begin
  Result := 0;
  case groesse of
    1: if HeilKlein > 0 then begin Dec(HeilKlein); Result := Round(maxLeben * 0.15); end;
    2: if HeilMittel > 0 then begin Dec(HeilMittel); Result := Round(maxLeben * 0.30); end;
    3: if HeilGross > 0 then begin Dec(HeilGross); Result := Round(maxLeben * 0.55); end;
  end;
  if (groesse in [1..3]) and (Result < 1) then Result := 1;
end;

function TInventar.NutzeManatrank(maxMana: integer): integer;
begin
  Result := 0;
  if ManaTraenke > 0 then
  begin
    Dec(ManaTraenke);
    Result := Round(maxMana * 0.60);
    if Result < 1 then Result := 1;
  end;
end;

function TInventar.NutzeStaerketrank: boolean;
begin
  Result := False;
  if StaerkeTraenke > 0 then
  begin
    Dec(StaerkeTraenke);
    StaerkeBuffRunden := 3;
    Result := True;
  end;
end;

function TInventar.NutzeZaubertrank: boolean;
begin
  Result := False;
  if ZauberTraenke > 0 then
  begin
    Dec(ZauberTraenke);
    ZauberBuffRunden := 3;
    Result := True;
  end;
end;

procedure TInventar.RundenTick;
begin
  if StaerkeBuffRunden > 0 then Dec(StaerkeBuffRunden);
  if ZauberBuffRunden > 0 then Dec(ZauberBuffRunden);
end;

procedure TInventar.ResetBuffs;
begin
  StaerkeBuffRunden := 0;
  ZauberBuffRunden := 0;
end;

end.

