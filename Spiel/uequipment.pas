unit uEquipment;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, uTypen, uWirtschaft;

type
  TUpgradeStatus = (usUngueltig, usErfolg, usFehlgeschlagenMitSchutzOption);

  TEquipItem = class
  public
    Name: string;
    Slot: TEquipSlot;
    Rarity: TRarity;
    UpgradeStufe: integer;

    BasisLeben: integer;
    BasisStaerke: integer;
    BasisZauber: integer;
    BasisMana: integer;
    BasisDeff: integer;

    BonusLeben: integer;
    BonusStaerke: integer;
    BonusZauber: integer;
    BonusMana: integer;
    BonusDeff: integer;

    constructor Create(aName: string; aSlot: TEquipSlot; aRarity: TRarity;
      aLeben, aStr, aZaub, aMana, aDeff: integer);
    procedure BerechneUpgradeStats;
    function PasstSegen(segenTyp: TSegenTyp): boolean;
    function GetBenoetigterSegenName: string;
    function GetUpgradeChance: integer;
    function GetUpgradeGoldKosten: integer;
    function GetSchutzGoldKosten: integer;
    function GetUpgradeAnforderungText: string;

    function GetSlotName: string;
    function GetRarityName: string;
    function GetKurzeAnzeige: string;
    function GetDetailText: string;
    function GetBildPfad: string;

    class function GeneriereZufallsItem(pBasisLeben, pStr, pZaub,
      pMaxMana, pDeff: integer;
      istBoss: boolean = False; bonusQualitaet: integer = 0): TEquipItem;
    class function VergleicheItems(item1, item2: TEquipItem): string;
  end;

  TEquipmentManager = class
  public
    Angelegt: array[TEquipSlot] of TEquipItem;
    Inventar: TList;
    LetzterDropBildPfad: string;

    constructor Create;
    destructor Destroy; override;

    procedure SortiereInventar;
    function VersucheDrop(pBasisLeben, pStr, pZaub, pMaxMana, pDeff: integer;
      istBoss, istElite, istInstanz: boolean): TEquipItem;

    function PruefeCraftingAuswahl(auswahl: TList; out zielRarity: TRarity;
      out statusText: string): boolean;
    function CrafteSegenAusAuswahl(auswahl: TList; wirtschaft: TWirtschaftManager;
      out meldung: string): boolean;
    function VersucheUpgradeMitSegen(item: TEquipItem; segenTyp: TSegenTyp;
      wirtschaft: TWirtschaftManager; out meldung: string;
      out schutzPreis: integer): TUpgradeStatus;
    procedure StufeSenkenNachFehlschlag(item: TEquipItem);

    procedure AnlegenAusInventar(invIndex: integer);
    procedure AnlegenItemDirekt(item: TEquipItem);
    procedure AblegenInInventar(slot: TEquipSlot);
    procedure WegwerfenAusInventar(invIndex: integer);
    procedure WegwerfenItemDirekt(item: TEquipItem);
    function GetItemAusInventar(invIndex: integer): TEquipItem;
    function GetAngelegtesItem(slot: TEquipSlot): TEquipItem;

    function GesamtBonusLeben: integer;
    function GesamtBonusStaerke: integer;
    function GesamtBonusZauber: integer;
    function GesamtBonusMana: integer;
    function GesamtBonusDeff: integer;
  end;

implementation

constructor TEquipItem.Create(aName: string; aSlot: TEquipSlot;
  aRarity: TRarity; aLeben, aStr, aZaub, aMana, aDeff: integer);
begin
  Name := aName;
  Slot := aSlot;
  Rarity := aRarity;
  UpgradeStufe := 0;

  BasisLeben := aLeben;
  BasisStaerke := aStr;
  BasisZauber := aZaub;
  BasisMana := aMana;
  BasisDeff := aDeff;

  BerechneUpgradeStats;
end;

procedure TEquipItem.BerechneUpgradeStats;
var
  faktor: double;
begin
  faktor := 1.0 + (UpgradeStufe * 0.14);
  if UpgradeStufe >= 7 then faktor := faktor + ((UpgradeStufe - 6) * 0.08);

  if BasisLeben > 0 then BonusLeben := Round(BasisLeben * faktor) + (UpgradeStufe * 4)
  else
    BonusLeben := 0;
  if BasisStaerke > 0 then BonusStaerke := Round(BasisStaerke * faktor) + UpgradeStufe
  else
    BonusStaerke := 0;
  if BasisZauber > 0 then BonusZauber := Round(BasisZauber * faktor) + UpgradeStufe
  else
    BonusZauber := 0;
  if BasisMana > 0 then BonusMana := Round(BasisMana * faktor) + (UpgradeStufe * 3)
  else
    BonusMana := 0;
  if BasisDeff > 0 then BonusDeff := Round(BasisDeff * faktor) + (UpgradeStufe div 2)
  else
    BonusDeff := 0;
end;

function TEquipItem.PasstSegen(segenTyp: TSegenTyp): boolean;
begin
  case Rarity of
    raNormal, raSelten: Result := (segenTyp = stSelten);
    raUltra: Result := (segenTyp = stUltra);
    raLegendaer: Result := (segenTyp = stLegendaer);
    else
      Result := False;
  end;
end;

function TEquipItem.GetBenoetigterSegenName: string;
begin
  case Rarity of
    raNormal, raSelten: Result := 'Segen (S)';
    raUltra: Result := 'Segen (U)';
    raLegendaer: Result := 'Segen (L)';
    else
      Result := 'Segen (S)';
  end;
end;

function TEquipItem.GetUpgradeChance: integer;
begin
  case UpgradeStufe of
    0: Result := 95;
    1: Result := 90;
    2: Result := 85;
    3: Result := 80;
    4: Result := 75;
    5: Result := 70;
    6: Result := 60;
    7: Result := 50;
    8: Result := 25;
    else
      Result := 0;
  end;
end;

function TEquipItem.GetUpgradeGoldKosten: integer;
const
  KOSTEN: array[0..8] of integer = (40, 80, 140, 230, 360, 540, 850, 1300, 2200);
var
  rarMult: double;
begin
  if (UpgradeStufe < 0) or (UpgradeStufe > 8) then
  begin
    Result := 0;
    Exit;
  end;

  case Rarity of
    raNormal: rarMult := 1.0;
    raSelten: rarMult := 1.25;
    raUltra: rarMult := 1.55;
    raLegendaer: rarMult := 2.0;
    else
      rarMult := 1.0;
  end;

  Result := Round(KOSTEN[UpgradeStufe] * rarMult);
end;

function TEquipItem.GetSchutzGoldKosten: integer;
begin
  Result := Round(GetUpgradeGoldKosten * 2.5) + (UpgradeStufe * 75);
end;

function TEquipItem.GetUpgradeAnforderungText: string;
var
  zielStufe: integer;
  matText: string;
begin
  if UpgradeStufe >= 9 then
  begin
    Result := 'Maximale Stufe (+9) erreicht!';
    Exit;
  end;

  zielStufe := UpgradeStufe + 1;
  matText := '';
  if zielStufe = 7 then matText := ' + 2x Bärengalle'
  else if zielStufe = 8 then matText := ' + 1x Weißer Stein'
  else if zielStufe = 9 then matText := ' + 1x Roter Stein';

  Result := 'Auf +' + IntToStr(zielStufe) + ' (' +
    IntToStr(GetUpgradeChance) + '%)' + ' | ' + GetBenoetigterSegenName +
    ' + ' + IntToStr(GetUpgradeGoldKosten) + ' Gold' + matText;
end;

function TEquipItem.GetSlotName: string;
begin
  Result := SLOT_NAMEN[Slot];
end;

function TEquipItem.GetRarityName: string;
begin
  case Rarity of
    raNormal: Result := 'Normal';
    raSelten: Result := 'Selten';
    raUltra: Result := 'Ultra';
    raLegendaer: Result := 'Legendär';
    else
      Result := 'Normal';
  end;
end;

function TEquipItem.GetKurzeAnzeige: string;
begin
  if UpgradeStufe > 0 then
    Result := '[' + GetRarityName + '] ' + Name + ' +' + IntToStr(UpgradeStufe) +
      ' (' + GetSlotName + ')'
  else
    Result := '[' + GetRarityName + '] ' + Name + ' (' + GetSlotName + ')';
end;

function TEquipItem.GetDetailText: string;
var
  s: string;
begin
  s := GetKurzeAnzeige + sLineBreak;
  if BonusLeben > 0 then s := s + '  +' + IntToStr(BonusLeben) + ' Leben' + sLineBreak;
  if BonusStaerke > 0 then s :=
      s + '  +' + IntToStr(BonusStaerke) + ' Stärke' + sLineBreak;
  if BonusZauber > 0 then s :=
      s + '  +' + IntToStr(BonusZauber) + ' Zauber' + sLineBreak;
  if BonusMana > 0 then s := s + '  +' + IntToStr(BonusMana) + ' Mana' + sLineBreak;
  if BonusDeff > 0 then s := s + '  +' + IntToStr(BonusDeff) + ' Deff' + sLineBreak;
  s := s + '  ' + GetUpgradeAnforderungText;
  Result := TrimRight(s);
end;

function TEquipItem.GetBildPfad: string;
var
  slotStr, rarStr: string;
begin
  case Slot of
    esWaffe: slotStr := 'waffe';
    esRuestung: slotStr := 'ruestung';
    esHelm: slotStr := 'helm';
    esSchuhe: slotStr := 'schuhe';
    esSchmuck: slotStr := 'schmuck';
    else
      slotStr := 'waffe';
  end;

  case Rarity of
    raNormal: rarStr := 'normal';
    raSelten: rarStr := 'selten';
    raUltra: rarStr := 'ultra';
    raLegendaer: rarStr := 'legendaer';
    else
      rarStr := 'normal';
  end;

  Result := 'bilder/' + slotStr + '_' + rarStr + '.png';
end;

function ZufallImBereich(basis: integer; faktorMin, faktorMax: double;
  minWert: integer): integer;
var
  unter, ober: integer;
begin
  unter := Round(basis * faktorMin);
  ober := Round(basis * faktorMax);
  if unter < minWert then unter := minWert;
  if ober < unter then ober := unter;
  Result := unter + Random(ober - unter + 1);
end;

class function TEquipItem.GeneriereZufallsItem(pBasisLeben, pStr,
  pZaub, pMaxMana, pDeff: integer; istBoss: boolean = False;
  bonusQualitaet: integer = 0): TEquipItem;
var
  wurf, bonusStats, i, gewaehlt: integer;
  aSlot: TEquipSlot;
  aRarity: TRarity;
  mult: double;
  bLeben, bStr, bZaub, bMana, bDeff: integer;
  basisName, vollName: string;
  hatStat: array[0..4] of boolean;
begin
  aSlot := TEquipSlot(Random(5));

  wurf := Random(100) + bonusQualitaet;
  if istBoss then
    wurf := wurf + 15;

  if wurf < 52 then
  begin
    aRarity := raNormal;
    mult := 1.00;
    bonusStats := 0;
  end
  else if wurf < 78 then
  begin
    aRarity := raSelten;
    mult := 1.20;
    if Random(100) < 50 then bonusStats := 1
    else
      bonusStats := 0;
  end
  else if wurf < 91 then
  begin
    aRarity := raUltra;
    mult := 1.40;
    if Random(100) < 80 then bonusStats := 1
    else
      bonusStats := 0;
  end
  else
  begin
    aRarity := raLegendaer;
    mult := 1.62;
    bonusStats := 2;
  end;

  bLeben := 0;
  bStr := 0;
  bZaub := 0;
  bMana := 0;
  bDeff := 0;

  case aSlot of
    esWaffe:
    begin
      basisName := 'Klinge';
      case Random(3) of
        0: bStr := ZufallImBereich(pStr, 0.25, 0.42, 2);
        1: bZaub := ZufallImBereich(pZaub, 0.25, 0.42, 2);
        2: begin
          bStr := ZufallImBereich(pStr, 0.18, 0.30, 1);
          bZaub := ZufallImBereich(pZaub, 0.18, 0.30, 1);
        end;
      end;
    end;
    esRuestung:
    begin
      basisName := 'Brustpanzer';
      case Random(3) of
        0: bLeben := ZufallImBereich(pBasisLeben, 0.22, 0.38, 15);
        1: bDeff := ZufallImBereich(pDeff, 0.30, 0.50, 1);
        2: begin
          bLeben := ZufallImBereich(pBasisLeben, 0.15, 0.26, 10);
          bDeff := ZufallImBereich(pDeff, 0.20, 0.35, 1);
        end;
      end;
    end;
    esHelm:
    begin
      basisName := 'Helm';
      case Random(3) of
        0: bLeben := ZufallImBereich(pBasisLeben, 0.14, 0.25, 10);
        1: bDeff := ZufallImBereich(pDeff, 0.20, 0.35, 1);
        2: begin
          bLeben := ZufallImBereich(pBasisLeben, 0.10, 0.18, 8);
          bMana := ZufallImBereich(pMaxMana, 0.12, 0.22, 5);
        end;
      end;
    end;
    esSchuhe:
    begin
      basisName := 'Stiefel';
      bLeben := ZufallImBereich(pBasisLeben, 0.08, 0.15, 5);
      bStr := ZufallImBereich(pStr, 0.10, 0.18, 1);
      bZaub := ZufallImBereich(pZaub, 0.10, 0.18, 1);
      bMana := ZufallImBereich(pMaxMana, 0.08, 0.15, 4);
      bDeff := ZufallImBereich(pDeff, 0.10, 0.20, 1);
    end;
    esSchmuck:
    begin
      basisName := 'Amulett';
      bMana := ZufallImBereich(pMaxMana, 0.22, 0.38, 10);
      if Random(2) = 0 then
        bStr := ZufallImBereich(pStr, 0.10, 0.20, 1);
      if Random(2) = 0 then
        bZaub := ZufallImBereich(pZaub, 0.10, 0.20, 1);
    end;
  end;
  bLeben := Round(bLeben * mult);
  bStr := Round(bStr * mult);
  bZaub := Round(bZaub * mult);
  bMana := Round(bMana * mult);
  bDeff := Round(bDeff * mult);
  for i := 1 to bonusStats do
  begin
    hatStat[0] := (bLeben > 0);
    hatStat[1] := (bStr > 0);
    hatStat[2] := (bZaub > 0);
    hatStat[3] := (bMana > 0);
    hatStat[4] := (bDeff > 0);
    gewaehlt := Random(5);
    if not hatStat[gewaehlt] then
    begin
      case gewaehlt of
        0: bLeben := ZufallImBereich(pBasisLeben, 0.08, 0.15, 6);
        1: bStr := ZufallImBereich(pStr, 0.10, 0.18, 1);
        2: bZaub := ZufallImBereich(pZaub, 0.10, 0.18, 1);
        3: bMana := ZufallImBereich(pMaxMana, 0.08, 0.16, 5);
        4: bDeff := ZufallImBereich(pDeff, 0.10, 0.18, 1);
      end;
    end;
  end;
  case aRarity of
    raNormal: vollName := 'Einfache ' + basisName;
    raSelten: vollName := 'Verstärkte ' + basisName;
    raUltra: vollName := 'Meister-' + basisName;
    raLegendaer: vollName := 'Mythische ' + basisName;
  end;
  Result := TEquipItem.Create(vollName, aSlot, aRarity, bLeben,
    bStr, bZaub, bMana, bDeff);
end;

class function TEquipItem.VergleicheItems(item1, item2: TEquipItem): string;

  function DiffZeile(labelName: string; w1, w2: integer): string;
  var
    diff: integer;
  begin
    if (w1 = 0) and (w2 = 0) then
    begin
      Result := '';
      Exit;
    end;
    diff := w2 - w1;
    if diff > 0 then
      Result := 'GOOD|' + labelName + ':  ' + IntToStr(w1) +
        '  ->  ' + IntToStr(w2) + '   (+' + IntToStr(diff) + ' BESSER)' + sLineBreak
    else if diff < 0 then
      Result := 'BAD|' + labelName + ':  ' + IntToStr(w1) +
        '  ->  ' + IntToStr(w2) + '   (' + IntToStr(diff) + ' schlechter)' + sLineBreak
    else
      Result := 'NEUT|' + labelName + ':  ' + IntToStr(w1) +
        '  =  ' + IntToStr(w2) + '   (gleich)' + sLineBreak;
  end;

begin
  if (item1 = nil) and (item2 = nil) then
  begin
    Result :=
      'INFO|Rechtsklick auf zwei Items oder per Drag & Drop in Slot 1 & 2 ziehen!';
    Exit;
  end;
  if (item1 <> nil) and (item2 = nil) then
  begin
    Result := 'HEAD|Slot 1: ' + item1.GetKurzeAnzeige +
      sLineBreak + 'INFO|Jetzt ein zweites Item rechtsklicken oder in Slot 2 ziehen!';
    Exit;
  end;
  if (item1 = nil) and (item2 <> nil) then
  begin
    Result := 'HEAD|Slot 2: ' + item2.GetKurzeAnzeige +
      sLineBreak + 'INFO|Jetzt ein erstes Item rechtsklicken oder in Slot 1 ziehen!';
    Exit;
  end;
  Result := 'HEAD|Slot 1 (Alt): ' + item1.GetKurzeAnzeige +
    sLineBreak + 'HEAD|Slot 2 (Neu): ' + item2.GetKurzeAnzeige +
    sLineBreak + 'LINE|--------------------------------------------' +
    sLineBreak + DiffZeile('Leben', item1.BonusLeben, item2.BonusLeben) +
    DiffZeile('Stärke', item1.BonusStaerke, item2.BonusStaerke) +
    DiffZeile('Zauber', item1.BonusZauber, item2.BonusZauber) +
    DiffZeile('Mana', item1.BonusMana, item2.BonusMana) +
    DiffZeile('Deff', item1.BonusDeff, item2.BonusDeff);
end;

constructor TEquipmentManager.Create;
var
  s: TEquipSlot;
begin
  for s := Low(TEquipSlot) to High(TEquipSlot) do
    Angelegt[s] := nil;
  Inventar := TList.Create;
  LetzterDropBildPfad := '';
end;

destructor TEquipmentManager.Destroy;
var
  s: TEquipSlot;
  i: integer;
begin
  for s := Low(TEquipSlot) to High(TEquipSlot) do
    if Angelegt[s] <> nil then
      Angelegt[s].Free;
  for i := 0 to Inventar.Count - 1 do
    TEquipItem(Inventar[i]).Free;
  Inventar.Free;
  inherited Destroy;
end;

procedure TEquipmentManager.SortiereInventar;
var
  i, j: integer;
  a, b: TEquipItem;
begin
  for i := 0 to Inventar.Count - 2 do
    for j := i + 1 to Inventar.Count - 1 do
    begin
      a := TEquipItem(Inventar[i]);
      b := TEquipItem(Inventar[j]);
      if (Ord(a.Slot) > Ord(b.Slot)) or
        ((Ord(a.Slot) = Ord(b.Slot)) and (Ord(a.Rarity) < Ord(b.Rarity))) then
      begin
        Inventar[i] := b;
        Inventar[j] := a;
      end;
    end;
end;

function TEquipmentManager.VersucheDrop(pBasisLeben, pStr, pZaub,
  pMaxMana, pDeff: integer;
  istBoss, istElite, istInstanz: boolean): TEquipItem;
var
  chance, qualitaet: integer;
begin
  Result := nil;
  LetzterDropBildPfad := '';
  chance := 15;
  qualitaet := 0;
  if istElite then
  begin
    Inc(chance, 10);
    Inc(qualitaet, 8);
  end;
  if istInstanz then
  begin
    Inc(chance, 12);
    Inc(qualitaet, 12);
  end;
  if istBoss then
  begin
    Inc(chance, 20);
    Inc(qualitaet, 15);
  end;
  if Random(100) < chance then
  begin
    Result := TEquipItem.GeneriereZufallsItem(pBasisLeben, pStr,
      pZaub, pMaxMana, pDeff, istBoss, qualitaet);
    LetzterDropBildPfad := Result.GetBildPfad;
    Inventar.Add(Result);
    SortiereInventar;
  end;
end;

function TEquipmentManager.PruefeCraftingAuswahl(auswahl: TList;
  out zielRarity: TRarity; out statusText: string): boolean;
var
  i: integer;
  ersteRarity: TRarity;
begin
  Result := False;
  zielRarity := raNormal;
  if (auswahl = nil) or (auswahl.Count = 0) then
  begin
    statusText := 'Craften (0/10 Items gewählt)';
    Exit;
  end;
  ersteRarity := TEquipItem(auswahl[0]).Rarity;
  if ersteRarity = raLegendaer then
  begin
    statusText := 'Legendär nicht craftbar!';
    Exit;
  end;
  for i := 1 to auswahl.Count - 1 do
  begin
    if TEquipItem(auswahl[i]).Rarity <> ersteRarity then
    begin
      statusText := 'Nur EINE Seltenheit wählen!';
      Exit;
    end;
  end;
  zielRarity := ersteRarity;
  if auswahl.Count <> 10 then
  begin
    statusText := 'Craften (' + IntToStr(auswahl.Count) + '/10 ' +
      TEquipItem(auswahl[0]).GetRarityName + ')';
    Exit;
  end;
  case ersteRarity of
    raNormal: statusText := '10x Normal -> Segen (S) craften';
    raSelten: statusText := '10x Selten -> Segen (U) craften';
    raUltra: statusText := '10x Ultra -> Segen (L) craften';
  end;
  Result := True;
end;

function TEquipmentManager.CrafteSegenAusAuswahl(auswahl: TList;
  wirtschaft: TWirtschaftManager; out meldung: string): boolean;
var
  zielRarity: TRarity;
  i, idx: integer;
  it: TEquipItem;
begin
  Result := False;
  if not PruefeCraftingAuswahl(auswahl, zielRarity, meldung) then Exit;
  for i := 0 to auswahl.Count - 1 do
  begin
    it := TEquipItem(auswahl[i]);
    idx := Inventar.IndexOf(it);
    if idx >= 0 then
    begin
      Inventar.Delete(idx);
      it.Free;
    end;
  end;
  case zielRarity of
    raNormal:
    begin
      Inc(wirtschaft.SegenSelten);
      meldung := 'Crafting erfolgreich! +1 Schriftrolle des Segens (S) hergestellt.';
    end;
    raSelten:
    begin
      Inc(wirtschaft.SegenUltra);
      meldung := 'Crafting erfolgreich! +1 Schriftrolle des Segens (U) hergestellt.';
    end;
    raUltra:
    begin
      Inc(wirtschaft.SegenLegendaer);
      meldung := 'Crafting erfolgreich! +1 Schriftrolle des Segens (L) hergestellt.';
    end;
  end;
  Result := True;
end;

function TEquipmentManager.VersucheUpgradeMitSegen(item: TEquipItem;
  segenTyp: TSegenTyp; wirtschaft: TWirtschaftManager; out meldung: string;
  out schutzPreis: integer): TUpgradeStatus;
var
  zielStufe, goldKosten, chance: integer;
begin
  Result := usUngueltig;
  schutzPreis := 0;
  if (item = nil) or (wirtschaft = nil) then
  begin
    meldung := 'Ziehe zuerst ein Ausrüstungsteil in das Upgrade-Feld!';
    Exit;
  end;
  if not item.PasstSegen(segenTyp) then
  begin
    meldung := 'Falsche Schriftrolle! Dieses Item benötigt: ' +
      item.GetBenoetigterSegenName;
    Exit;
  end;
  if item.UpgradeStufe >= 9 then
  begin
    meldung := 'Dieses Item hat bereits die maximale Stufe (+9)!';
    Exit;
  end;
  zielStufe := item.UpgradeStufe + 1;
  goldKosten := item.GetUpgradeGoldKosten;
  chance := item.GetUpgradeChance;
  if wirtschaft.Gold < goldKosten then
  begin
    meldung := 'Nicht genug Gold! Benötigt: ' + IntToStr(goldKosten) + ' Gold.';
    Exit;
  end;
  if (zielStufe = 7) and (wirtschaft.Materialien[mtBaerengalle] < 2) then
  begin
    meldung := 'Für +7 werden 2x Bärengalle benötigt!';
    Exit;
  end;
  if (zielStufe = 8) and (wirtschaft.Materialien[mtWeisserStein] < 1) then
  begin
    meldung := 'Für +8 wird 1x Weißer Stein benötigt!';
    Exit;
  end;
  if (zielStufe = 9) and (wirtschaft.Materialien[mtRoterStein] < 1) then
  begin
    meldung := 'Für +9 wird 1x Roter Stein benötigt!';
    Exit;
  end;
  case segenTyp of
    stSelten:
    begin
      if wirtschaft.SegenSelten <= 0 then
      begin
        meldung := 'Keine Schriftrolle des Segens (S) vorhanden!';
        Exit;
      end;
      Dec(wirtschaft.SegenSelten);
    end;
    stUltra:
    begin
      if wirtschaft.SegenUltra <= 0 then
      begin
        meldung := 'Keine Schriftrolle des Segens (U) vorhanden!';
        Exit;
      end;
      Dec(wirtschaft.SegenUltra);
    end;
    stLegendaer:
    begin
      if wirtschaft.SegenLegendaer <= 0 then
      begin
        meldung := 'Keine Schriftrolle des Segens (L) vorhanden!';
        Exit;
      end;
      Dec(wirtschaft.SegenLegendaer);
    end;
  end;
  wirtschaft.BezahleGold(goldKosten);
  if zielStufe = 7 then Dec(wirtschaft.Materialien[mtBaerengalle], 2);
  if zielStufe = 8 then Dec(wirtschaft.Materialien[mtWeisserStein], 1);
  if zielStufe = 9 then Dec(wirtschaft.Materialien[mtRoterStein], 1);
  if Random(100) < chance then
  begin
    Inc(item.UpgradeStufe);
    item.BerechneUpgradeStats;
    meldung := 'Upgrade erfolgreich! ' + item.GetKurzeAnzeige +
      ' ist jetzt auf +' + IntToStr(item.UpgradeStufe) + '!';
    Result := usErfolg;
  end
  else
  begin
    schutzPreis := item.GetSchutzGoldKosten;
    meldung := 'Fehlgeschlagen! Das Upgrade auf +' + IntToStr(zielStufe) +
      ' ist misslungen.';
    Result := usFehlgeschlagenMitSchutzOption;
  end;
end;

procedure TEquipmentManager.StufeSenkenNachFehlschlag(item: TEquipItem);
begin
  if (item <> nil) and (item.UpgradeStufe > 0) then
  begin
    Dec(item.UpgradeStufe);
    item.BerechneUpgradeStats;
  end;
end;

procedure TEquipmentManager.AnlegenAusInventar(invIndex: integer);
var
  neuesItem, altesItem: TEquipItem;
  zielSlot: TEquipSlot;
begin
  if (invIndex < 0) or (invIndex >= Inventar.Count) then Exit;
  neuesItem := TEquipItem(Inventar[invIndex]);
  zielSlot := neuesItem.Slot;
  altesItem := Angelegt[zielSlot];
  Inventar.Delete(invIndex);
  Angelegt[zielSlot] := neuesItem;
  if altesItem <> nil then
    Inventar.Add(altesItem);
  SortiereInventar;
end;

procedure TEquipmentManager.AnlegenItemDirekt(item: TEquipItem);
var
  idx: integer;
begin
  if item = nil then Exit;
  idx := Inventar.IndexOf(item);
  if idx >= 0 then
    AnlegenAusInventar(idx);
end;

procedure TEquipmentManager.AblegenInInventar(slot: TEquipSlot);
begin
  if Angelegt[slot] <> nil then
  begin
    Inventar.Add(Angelegt[slot]);
    Angelegt[slot] := nil;
    SortiereInventar;
  end;
end;

procedure TEquipmentManager.WegwerfenAusInventar(invIndex: integer);
var
  it: TEquipItem;
begin
  if (invIndex < 0) or (invIndex >= Inventar.Count) then Exit;
  it := TEquipItem(Inventar[invIndex]);
  Inventar.Delete(invIndex);
  it.Free;
end;

procedure TEquipmentManager.WegwerfenItemDirekt(item: TEquipItem);
var
  idx: integer;
begin
  if item = nil then Exit;
  idx := Inventar.IndexOf(item);
  if idx >= 0 then
    WegwerfenAusInventar(idx);
end;

function TEquipmentManager.GetItemAusInventar(invIndex: integer): TEquipItem;
begin
  if (invIndex >= 0) and (invIndex < Inventar.Count) then
    Result := TEquipItem(Inventar[invIndex])
  else
    Result := nil;
end;

function TEquipmentManager.GetAngelegtesItem(slot: TEquipSlot): TEquipItem;
begin
  Result := Angelegt[slot];
end;

function TEquipmentManager.GesamtBonusLeben: integer;
var
  s: TEquipSlot;
begin
  Result := 0;
  for s := Low(TEquipSlot) to High(TEquipSlot) do
    if Angelegt[s] <> nil then Inc(Result, Angelegt[s].BonusLeben);
end;

function TEquipmentManager.GesamtBonusStaerke: integer;
var
  s: TEquipSlot;
begin
  Result := 0;
  for s := Low(TEquipSlot) to High(TEquipSlot) do
    if Angelegt[s] <> nil then Inc(Result, Angelegt[s].BonusStaerke);
end;

function TEquipmentManager.GesamtBonusZauber: integer;
var
  s: TEquipSlot;
begin
  Result := 0;
  for s := Low(TEquipSlot) to High(TEquipSlot) do
    if Angelegt[s] <> nil then Inc(Result, Angelegt[s].BonusZauber);
end;

function TEquipmentManager.GesamtBonusMana: integer;
var
  s: TEquipSlot;
begin
  Result := 0;
  for s := Low(TEquipSlot) to High(TEquipSlot) do
    if Angelegt[s] <> nil then Inc(Result, Angelegt[s].BonusMana);
end;

function TEquipmentManager.GesamtBonusDeff: integer;
var
  s: TEquipSlot;
begin
  Result := 0;
  for s := Low(TEquipSlot) to High(TEquipSlot) do
    if Angelegt[s] <> nil then Inc(Result, Angelegt[s].BonusDeff);
end;

end.
