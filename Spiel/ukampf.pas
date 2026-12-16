unit uKampf;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, uTypen, uSpieler, uMonster, uSkills, uInstanz,
  uGebiete, uItems, uStatistik, uEquipment, uWirtschaft;

type
  TKampfSystem = class
  public
    Spieler: TSpieler;
    KaempfeBisBoss: integer;

    Wirtschaft: TWirtschaftManager;
    Equipment: TEquipmentManager;
    Statistik: TStatistik;
    Inventar: TInventar;
    Instanzen: TInstanzManager;
    Gebiete: TGebietManager;
    SpielerSkills: TSkillSet;
    AktuellesMonster: TMonster;
    LetzteNachricht: string;
    LetzterItemDropBildPfad: string;
    KampfInfo: string;
    KampfLog: TStringList;

    constructor Create;
    destructor Destroy; override;

    function BerechneMaxLeben: integer;
    function BerechneMaxMana: integer;
    function BerechneGesamtDeff: integer;
    function BerechneAktiveStaerke: integer;
    function BerechneAktivenZauber: integer;
    function BerechneNormalSchaden: integer;
    function BerechneExpBelohnung: integer;

    procedure LogEintrag(typ, Text: string);
    procedure NeuenGegnerLaden(einfach: boolean);
    function BetreteAusgewaehltesGebiet(gebietIndex: integer): TKampfErgebnis;
    function VerlasseAktivesGebiet: TKampfErgebnis;
    function StarteAusgewaehlteInstanz(instanzIndex: integer): TKampfErgebnis;
    function VerlasseAktiveInstanz: TKampfErgebnis;
    function GebeExp(menge: integer): boolean;
    function PruefeMonsterTod: TKampfErgebnis;
    function FuehreAngriffAus: TKampfErgebnis;
    function NutzeSkill(skillIndex: integer): TKampfErgebnis;
    function GegnerGreiftAn: TKampfErgebnis;
    function NutzeHeiltrank(groesse: integer): TKampfErgebnis;
    function NutzeManatrank: TKampfErgebnis;
    function NutzeStaerketrank: TKampfErgebnis;
    function NutzeZaubertrank: TKampfErgebnis;
    function SkilleAttribut(zeile: integer): boolean;
  end;

implementation

constructor TKampfSystem.Create;
begin
  Spieler := TSpieler.Create;
  KaempfeBisBoss := BOSSE_INTERVALL;

  KampfLog := TStringList.Create;
  Wirtschaft := TWirtschaftManager.Create;
  Equipment := TEquipmentManager.Create;
  Statistik := TStatistik.Create;
  Inventar := TInventar.Create;
  Instanzen := TInstanzManager.Create;
  Gebiete := TGebietManager.Create;
  SpielerSkills := TSkillSet.CreateSpielerSkills;

  Spieler.StelleKomplettWiederHer(
    Equipment.GesamtBonusLeben,
    Equipment.GesamtBonusMana,
    Equipment.GesamtBonusDeff
    );

  AktuellesMonster := nil;
  LetzterItemDropBildPfad := '';
  KampfInfo := 'Level-Grounds';
  NeuenGegnerLaden(False);
end;

destructor TKampfSystem.Destroy;
begin
  if KampfLog <> nil then KampfLog.Free;
  if Spieler <> nil then Spieler.Free;
  if Wirtschaft <> nil then Wirtschaft.Free;
  if Equipment <> nil then Equipment.Free;
  if Statistik <> nil then Statistik.Free;
  if Inventar <> nil then Inventar.Free;
  if Instanzen <> nil then Instanzen.Free;
  if Gebiete <> nil then Gebiete.Free;
  if SpielerSkills <> nil then SpielerSkills.Free;
  if AktuellesMonster <> nil then AktuellesMonster.Free;
  inherited Destroy;
end;

procedure TKampfSystem.LogEintrag(typ, Text: string);
begin
  KampfLog.Add(typ + '|' + Text);
  KampfLog.Add('LEER|');
end;

function TKampfSystem.BerechneGesamtDeff: integer;
begin
  Result := Spieler.BerechneGesamtDeff(Equipment.GesamtBonusDeff);
end;

function TKampfSystem.BerechneMaxLeben: integer;
begin
  Result := Spieler.BerechneMaxLeben(Equipment.GesamtBonusLeben,
    Equipment.GesamtBonusDeff);
end;

function TKampfSystem.BerechneMaxMana: integer;
begin
  Result := Spieler.BerechneMaxMana(Equipment.GesamtBonusMana);
end;

function TKampfSystem.BerechneAktiveStaerke: integer;
begin
  Result := Spieler.BerechneAktiveStaerke(Equipment.GesamtBonusStaerke,
    Inventar.StaerkeBuffRunden > 0);
end;

function TKampfSystem.BerechneAktivenZauber: integer;
begin
  Result := Spieler.BerechneAktivenZauber(Equipment.GesamtBonusZauber,
    Inventar.ZauberBuffRunden > 0);
end;

function TKampfSystem.BerechneNormalSchaden: integer;
begin
  Result := Spieler.BerechneNormalSchaden(Equipment.GesamtBonusStaerke,
    Inventar.StaerkeBuffRunden > 0);
end;

function TKampfSystem.BerechneExpBelohnung: integer;
var
  differenz: integer;
begin
  differenz := AktuellesMonster.Level - Spieler.Level;
  Result := 42 + (differenz * 6);

  if AktuellesMonster.IstElite then
    Result := Round(Result * 1.35);

  if AktuellesMonster.IstBoss then
    Result := Result + 65;

  if Result < 15 then
    Result := 15;

  Result := Round(Result * Instanzen.BerechneExpMultiplikator);

  if (Spieler.Level - AktuellesMonster.Level) >= 6 then
  begin
    Result := Round(Result * 0.15);
    if Result < 2 then
      Result := 2;
  end;
end;

procedure TKampfSystem.NeuenGegnerLaden(einfach: boolean);
var
  g: TGebietInfo;
  b: TInstanzBereich;
  effStr, effZaub, effDeff: integer;
begin
  if AktuellesMonster <> nil then
    AktuellesMonster.Free;

  SpielerSkills.RundenTick;

  if Instanzen.IstInInstanz then
  begin
    b := Instanzen.GetAktiveInstanz;
    AktuellesMonster := Instanzen.ErstelleWaveMonster;
    LogEintrag('INFO', '=== INSTANZ [Lv.' + IntToStr(b.MinLevel) +
      '-' + IntToStr(b.MaxLevel) + ']' + ' | Wave ' +
      IntToStr(Instanzen.AktuelleWave) + '/' + IntToStr(Instanzen.MaxWaves) +
      ': ' + AktuellesMonster.Name + ' ===');
    Exit;
  end;

  if Gebiete.IstInFarmGebiet then
  begin
    g := Gebiete.GetAktuellesGebiet;
    if einfach then
      AktuellesMonster := TMonster.ErstelleEinfachesMonster(g.MinLevel)
    else if KaempfeBisBoss <= 0 then
    begin
      AktuellesMonster := Gebiete.ErstelleGebietMonster(Spieler.Level, True);
      KaempfeBisBoss := BOSSE_INTERVALL;
    end
    else
      AktuellesMonster := Gebiete.ErstelleGebietMonster(Spieler.Level, False);

    LogEintrag('INFO', '=== ' + g.Name + ': ' + AktuellesMonster.Name +
      ' (' + IntToStr(AktuellesMonster.MaxLeben) + ' LP) ===');
    Exit;
  end;

  effStr := Spieler.Str + Equipment.GesamtBonusStaerke;
  effZaub := Spieler.Zaub + Equipment.GesamtBonusZauber;
  effDeff := BerechneGesamtDeff;

  if einfach then
    AktuellesMonster := TMonster.ErstelleEinfachesMonster(Spieler.Level)
  else if KaempfeBisBoss <= 0 then
  begin
    AktuellesMonster := TMonster.ErstelleLevelGroundMonster(
      Spieler.Level, BerechneMaxLeben, effStr, effZaub, BerechneMaxMana,
      effDeff, True);
    KaempfeBisBoss := BOSSE_INTERVALL;
  end
  else
    AktuellesMonster := TMonster.ErstelleLevelGroundMonster(
      Spieler.Level, BerechneMaxLeben, effStr, effZaub, BerechneMaxMana,
      effDeff, False);

  LogEintrag('INFO', '=== Level-Grounds: ' + AktuellesMonster.Name +
    ' (' + IntToStr(AktuellesMonster.MaxLeben) + ' LP) ===');
end;

function TKampfSystem.BetreteAusgewaehltesGebiet(gebietIndex: integer): TKampfErgebnis;
begin
  Result := keWeiter;
  if Instanzen.IstInInstanz then Exit;

  if Gebiete.BetreteGebiet(gebietIndex, Spieler.Level) then
  begin
    KaempfeBisBoss := BOSSE_INTERVALL;
    Spieler.StelleKomplettWiederHer(Equipment.GesamtBonusLeben,
      Equipment.GesamtBonusMana, Equipment.GesamtBonusDeff);
    Inventar.ResetBuffs;
    LogEintrag('LVL', 'Farm-Gebiet betreten: ' + Gebiete.GetAktuellesGebiet.Name);
    KampfInfo := Gebiete.GetAktuellesGebiet.Name;
    NeuenGegnerLaden(False);
    Result := keSieg;
  end;
end;

function TKampfSystem.VerlasseAktivesGebiet: TKampfErgebnis;
begin
  Result := keWeiter;
  if Gebiete.IstInFarmGebiet then
  begin
    Gebiete.VerlasseGebiet;
    KaempfeBisBoss := BOSSE_INTERVALL;
    Spieler.StelleKomplettWiederHer(Equipment.GesamtBonusLeben,
      Equipment.GesamtBonusMana, Equipment.GesamtBonusDeff);
    Inventar.ResetBuffs;
    LogEintrag('INFO', 'Farm-Gebiet verlassen. Zurück in den Level-Grounds.');
    KampfInfo := 'Level-Grounds';
    NeuenGegnerLaden(False);
    Result := keSieg;
  end;
end;

function TKampfSystem.StarteAusgewaehlteInstanz(instanzIndex: integer): TKampfErgebnis;
var
  b: TInstanzBereich;
begin
  Result := keWeiter;
  if Instanzen.StarteInstanzByIndex(Spieler.Level, instanzIndex) then
  begin
    b := Instanzen.GetAktiveInstanz;
    Spieler.StelleKomplettWiederHer(Equipment.GesamtBonusLeben,
      Equipment.GesamtBonusMana, Equipment.GesamtBonusDeff);
    Inventar.ResetBuffs;
    LogEintrag('LVL', 'INSTANZ [Lv.' + IntToStr(b.MinLevel) + '-' +
      IntToStr(b.MaxLevel) + '] GESTARTET! (30 Waves)');
    KampfInfo := 'Instanz Lv.' + IntToStr(b.MinLevel) + '-' +
      IntToStr(b.MaxLevel) + ' (Wave 1/30)';
    NeuenGegnerLaden(False);
    Result := keSieg;
  end;
end;

function TKampfSystem.VerlasseAktiveInstanz: TKampfErgebnis;
begin
  Result := keWeiter;
  if Instanzen.IstInInstanz then
  begin
    Instanzen.VerlasseInstanz;
    Spieler.StelleKomplettWiederHer(Equipment.GesamtBonusLeben,
      Equipment.GesamtBonusMana, Equipment.GesamtBonusDeff);
    Inventar.ResetBuffs;
    if Gebiete.IstInFarmGebiet then
    begin
      LogEintrag('INFO', 'Du hast die Instanz verlassen. Zurück in: ' +
        Gebiete.GetAktuellesGebiet.Name);
      KampfInfo := Gebiete.GetAktuellesGebiet.Name;
    end
    else
    begin
      LogEintrag('INFO', 'Du hast die Instanz verlassen. Zurück in den Level-Grounds.');
      KampfInfo := 'Level-Grounds';
    end;
    NeuenGegnerLaden(False);
    Result := keSieg;
  end;
end;

function TKampfSystem.GebeExp(menge: integer): boolean;
begin
  Inc(Statistik.GesamtExp, menge);
  Result := Spieler.GebeExp(menge, Equipment.GesamtBonusLeben,
    Equipment.GesamtBonusMana, Equipment.GesamtBonusDeff);
  if Result then
  begin
    Instanzen.AktualisiereInstanzen(Spieler.Level);
    Gebiete.AktualisiereGebiete(Spieler.Level);
  end;
end;

function TKampfSystem.PruefeMonsterTod: TKampfErgebnis;
var
  erhalteneExp, erhaltenesGold, mLevel: integer;
  lootText, gegnerName, instanzName: string;
  hatLevelUp, warBoss, warElite, warInstanz, instanzGeschafft, ueberlevelt: boolean;
  neuesEquip: TEquipItem;
  b: TInstanzBereich;
begin
  gegnerName := AktuellesMonster.Name;
  mLevel := AktuellesMonster.Level;
  warBoss := AktuellesMonster.IstBoss;
  warElite := AktuellesMonster.IstElite;
  warInstanz := Instanzen.IstInInstanz;
  ueberlevelt := ((Spieler.Level - mLevel) >= 6);
  erhalteneExp := BerechneExpBelohnung;
  instanzGeschafft := False;
  if warBoss then
    Inc(Statistik.BosseBesiegt);
  if warInstanz then
    Inc(Statistik.MonsterInstanzen)
  else
    Inc(Statistik.MonsterLevelGrounds);
  erhaltenesGold := Wirtschaft.BerechneMonsterGold(mLevel, Spieler.Level,
    warElite, warBoss, warInstanz);
  Wirtschaft.AddGold(erhaltenesGold);
  lootText := ' | +' + IntToStr(erhaltenesGold) + ' Gold';
  neuesEquip := nil;
  Inventar.LetzterDropBildPfad := '';
  Equipment.LetzterDropBildPfad := '';
  Wirtschaft.LetzterDropBildPfad := '';
  LetzterItemDropBildPfad := '';
  if ueberlevelt then
  begin
    if Random(100) < 2 then
    begin
      neuesEquip := Equipment.VersucheDrop(Spieler.BasisLeben +
        Equipment.GesamtBonusLeben, Spieler.Str + Equipment.GesamtBonusStaerke,
        Spieler.Zaub + Equipment.GesamtBonusZauber, BerechneMaxMana,
        BerechneGesamtDeff, False, False, False);
      if neuesEquip <> nil then
        lootText := lootText + ' | AUSRÜSTUNG: ' + neuesEquip.GetKurzeAnzeige + '!';
    end;
    if Gebiete.IstInFarmGebiet then
      lootText := lootText + Wirtschaft.VersucheMaterialDrop(
        Gebiete.AktuellesGebietIndex, True);
    lootText := lootText + ' (Überlevelt: wenig EXP & Loot)';
  end
  else
  begin
    lootText := lootText + Inventar.ErhalteZufallsDrop(warBoss or warElite);
    lootText := lootText + Wirtschaft.VersucheSegenDrop(warBoss, warElite);
    if Gebiete.IstInFarmGebiet then
      lootText := lootText + Wirtschaft.VersucheMaterialDrop(
        Gebiete.AktuellesGebietIndex, False);
    neuesEquip := Equipment.VersucheDrop(Spieler.BasisLeben +
      Equipment.GesamtBonusLeben, Spieler.Str + Equipment.GesamtBonusStaerke,
      Spieler.Zaub + Equipment.GesamtBonusZauber, BerechneMaxMana,
      BerechneGesamtDeff, warBoss, warElite, warInstanz);
    if neuesEquip <> nil then
      lootText := lootText + ' | AUSRÜSTUNG: ' + neuesEquip.GetKurzeAnzeige + '!';
  end;
  if Wirtschaft.LetzterDropBildPfad <> '' then
    LetzterItemDropBildPfad := Wirtschaft.LetzterDropBildPfad
  else if Inventar.LetzterDropBildPfad <> '' then
    LetzterItemDropBildPfad := Inventar.LetzterDropBildPfad;
  Spieler.StelleKomplettWiederHer(Equipment.GesamtBonusLeben,
    Equipment.GesamtBonusMana, Equipment.GesamtBonusDeff);
  hatLevelUp := GebeExp(erhalteneExp);
  LogEintrag('SIEG', 'Sieg über ' + gegnerName + '! (+' + IntToStr(erhalteneExp) +
    ' EXP' + lootText + ')');
  if hatLevelUp then
    LogEintrag('LVL', 'LEVEL UP! Du bist jetzt Level ' + IntToStr(Spieler.Level) +
      '! (+2 Punkte)');
  if warInstanz then
  begin
    if Instanzen.AktuelleWave >= Instanzen.MaxWaves then
    begin
      b := Instanzen.GetAktiveInstanz;
      instanzName := 'Lv.' + IntToStr(b.MinLevel) + '-' + IntToStr(b.MaxLevel);
      Instanzen.SchliesseAktiveInstanzAb;
      Instanzen.AktualisiereInstanzen(Spieler.Level);
      Inc(Statistik.InstanzenAbgeschlossen);
      instanzGeschafft := True;
      LogEintrag('LVL', '*** INSTANZ [' + instanzName + '] ABGESCHLOSSEN! ***');
    end
    else
      Inc(Instanzen.AktuelleWave);
  end
  else
  begin
    if not warBoss then
      Dec(KaempfeBisBoss);
  end;
  NeuenGegnerLaden(False);
  if instanzGeschafft then
  begin
    KampfInfo := 'Instanz [' + instanzName + '] geschafft! Zurück im Gebiet.';
    LetzteNachricht := KampfInfo;
    Result := keLevelUp;
  end
  else if hatLevelUp then
  begin
    KampfInfo := 'LEVEL UP (Lv.' + IntToStr(Spieler.Level) + ')! +' +
      IntToStr(erhalteneExp) + ' EXP' + lootText;
    LetzteNachricht := KampfInfo;
    Result := keLevelUp;
  end
  else
  begin
    KampfInfo := 'Sieg über ' + gegnerName + '! +' + IntToStr(erhalteneExp) +
      ' EXP' + lootText;
    LetzteNachricht := KampfInfo;
    Result := keSieg;
  end;
end;

function TKampfSystem.GegnerGreiftAn: TKampfErgebnis;
var
  gegnerSchaden, heilung, i, gewaehlterSkill, gesamtDeff: integer;
  sk: TSkill;
  aktionText: string;
begin
  gesamtDeff := BerechneGesamtDeff;
  AktuellesMonster.Skills.RundenTick;
  AktuellesMonster.Mana := AktuellesMonster.Mana + 6;
  if AktuellesMonster.Mana > AktuellesMonster.MaxMana then
    AktuellesMonster.Mana := AktuellesMonster.MaxMana;
  gewaehlterSkill := 0;
  if Random(100) < 35 then
  begin
    for i := 4 downto 1 do
    begin
      if (AktuellesMonster.Skills.Skills[i] <> nil) and
        AktuellesMonster.Skills.Skills[i].IstBereit(AktuellesMonster.Mana,
        AktuellesMonster.Level) then
      begin
        gewaehlterSkill := i;
        Break;
      end;
    end;
  end;
  if gewaehlterSkill > 0 then
  begin
    sk := AktuellesMonster.Skills.Skills[gewaehlterSkill];
    AktuellesMonster.Mana := AktuellesMonster.Mana -
      sk.GetManaKosten(AktuellesMonster.Level);
    sk.SetzeCooldown;
    if sk.HeilAnteil > 0 then
    begin
      heilung := Round(AktuellesMonster.MaxLeben * sk.HeilAnteil) +
        sk.BerechneWert(AktuellesMonster.Staerke, AktuellesMonster.Zauber,
        AktuellesMonster.MaxMana);
      AktuellesMonster.Leben := AktuellesMonster.Leben + heilung;
      if AktuellesMonster.Leben > AktuellesMonster.MaxLeben then
        AktuellesMonster.Leben := AktuellesMonster.MaxLeben;
      aktionText := AktuellesMonster.Name + ' setzt ' + sk.Name +
        ' ein -> heilt +' + IntToStr(heilung) + ' LP!';
      LogEintrag('HEAL', aktionText);
    end
    else
    begin
      gegnerSchaden := sk.BerechneWert(AktuellesMonster.Staerke,
        AktuellesMonster.Zauber, AktuellesMonster.MaxMana) - gesamtDeff;
      if gegnerSchaden < 1 then
        gegnerSchaden := 1;
      Spieler.Leben := Spieler.Leben - gegnerSchaden;
      aktionText := AktuellesMonster.Name + ' setzt ' + sk.Name + ' ein -> -' +
        IntToStr(gegnerSchaden) + ' DMG an Spieler!';
      LogEintrag('GDMG', aktionText);
    end;
  end
  else
  begin
    gegnerSchaden := AktuellesMonster.Staerke - gesamtDeff;
    if gegnerSchaden < 1 then
      gegnerSchaden := 1;
    Spieler.Leben := Spieler.Leben - gegnerSchaden;
    aktionText := AktuellesMonster.Name + ' benutzt Angriff -> -' +
      IntToStr(gegnerSchaden) + ' DMG an Spieler.';
    LogEintrag('GDMG', aktionText);
  end;
  KampfInfo := aktionText;
  if Spieler.Leben <= 0 then
  begin
    Spieler.Leben := 0;
    Inc(Statistik.Tode);
    Inventar.ResetBuffs;
    if Instanzen.IstInInstanz then
    begin
      Instanzen.VerlasseInstanz;
      LetzteNachricht := 'In der Instanz gestorben! Du wurdest geheilt und zurückgebracht.';
      LogEintrag('GDMG', LetzteNachricht);
      KampfInfo := LetzteNachricht;
      Spieler.StelleKomplettWiederHer(Equipment.GesamtBonusLeben,
        Equipment.GesamtBonusMana, Equipment.GesamtBonusDeff);
      NeuenGegnerLaden(False);
    end
    else
    begin
      LetzteNachricht :=
        'Du wurdest besiegt! Du wirst geheilt und bekommst einen einfacheren Gegner.';
      LogEintrag('GDMG', 'Du wurdest von ' + AktuellesMonster.Name + ' besiegt!');
      KampfInfo := LetzteNachricht;
      Spieler.StelleKomplettWiederHer(Equipment.GesamtBonusLeben,
        Equipment.GesamtBonusMana, Equipment.GesamtBonusDeff);
      NeuenGegnerLaden(True);
    end;
    Result := keNiederlage;
  end
  else
    Result := keWeiter;
end;

function TKampfSystem.FuehreAngriffAus: TKampfErgebnis;
var
  meinSchaden, echterSchaden, manaRegen, aktuellesMaxMana: integer;
begin
  if AktuellesMonster = nil then
  begin
    Result := keWeiter;
    Exit;
  end;
  SpielerSkills.RundenTick;
  aktuellesMaxMana := BerechneMaxMana;
  manaRegen := 12 + (BerechneAktivenZauber div 2) + (aktuellesMaxMana div 14);
  Spieler.Mana := Spieler.Mana + manaRegen;
  if Spieler.Mana > aktuellesMaxMana then
    Spieler.Mana := aktuellesMaxMana;
  meinSchaden := BerechneNormalSchaden;
  echterSchaden := AktuellesMonster.SchadenNehmen(meinSchaden);
  Statistik.RegistriereNormalSchaden(echterSchaden);
  LogEintrag('SDMG', 'Spieler benutzt Angriff -> ' + IntToStr(echterSchaden) +
    ' DMG an ' + AktuellesMonster.Name + ' (+' + IntToStr(manaRegen) + ' MP)');
  KampfInfo := 'Angriff: ' + IntToStr(echterSchaden) + ' DMG';
  Inventar.RundenTick;
  if not AktuellesMonster.IstAmLeben then
  begin
    Result := PruefeMonsterTod;
    Exit;
  end;
  Result := GegnerGreiftAn;
end;

function TKampfSystem.NutzeSkill(skillIndex: integer): TKampfErgebnis;
var
  sk: TSkill;
  kosten, wert, echterSchaden, heilung, aktuellesMaxMana: integer;
begin
  Result := keWeiter;
  if (AktuellesMonster = nil) or (skillIndex < 1) or (skillIndex > 4) then Exit;
  sk := SpielerSkills.Skills[skillIndex];
  if (sk = nil) or (not sk.IstBereit(Spieler.Mana, Spieler.Level)) then Exit;
  kosten := sk.GetManaKosten(Spieler.Level);
  SpielerSkills.RundenTick;
  Spieler.Mana := Spieler.Mana - kosten;
  sk.SetzeCooldown;
  aktuellesMaxMana := BerechneMaxMana;
  wert := sk.BerechneWert(BerechneAktiveStaerke, BerechneAktivenZauber,
    aktuellesMaxMana);
  if Inventar.ZauberBuffRunden > 0 then
    wert := Round(wert * 1.40);
  if sk.HeilAnteil > 0 then
  begin
    heilung := Round(BerechneMaxLeben * sk.HeilAnteil) + wert;
    Spieler.Leben := Spieler.Leben + heilung;
    if Spieler.Leben > BerechneMaxLeben then
      Spieler.Leben := BerechneMaxLeben;
    LogEintrag('HEAL', 'Spieler setzt ' + sk.Name + ' ein -> heilt +' +
      IntToStr(heilung) + ' LP!');
    KampfInfo := sk.Name + ': +' + IntToStr(heilung) + ' LP';
  end
  else
  begin
    echterSchaden := AktuellesMonster.SchadenNehmen(wert);
    Statistik.RegistriereZauberSchaden(echterSchaden);
    LogEintrag('SDMG', 'Spieler setzt ' + sk.Name + ' ein -> ' +
      IntToStr(echterSchaden) + ' DMG an ' + AktuellesMonster.Name + '!');
    KampfInfo := sk.Name + ': ' + IntToStr(echterSchaden) + ' DMG';
  end;
  Inventar.RundenTick;
  if not AktuellesMonster.IstAmLeben then
  begin
    Result := PruefeMonsterTod;
    Exit;
  end;
  Result := GegnerGreiftAn;
end;

function TKampfSystem.NutzeHeiltrank(groesse: integer): TKampfErgebnis;
var
  heilung: integer;
  trankName: string;
begin
  Result := keWeiter;
  if AktuellesMonster = nil then Exit;
  heilung := Inventar.NutzeHeiltrank(groesse, BerechneMaxLeben);
  if heilung > 0 then
  begin
    SpielerSkills.RundenTick;
    Inventar.RundenTick;
    Spieler.Leben := Spieler.Leben + heilung;
    if Spieler.Leben > BerechneMaxLeben then
      Spieler.Leben := BerechneMaxLeben;
    case groesse of
      1: begin
        trankName := 'Kleinen Heiltrank';
        Inc(Statistik.GenutztHeilKlein);
      end;
      2: begin
        trankName := 'Mittleren Heiltrank';
        Inc(Statistik.GenutztHeilMittel);
      end;
      3: begin
        trankName := 'Großen Heiltrank';
        Inc(Statistik.GenutztHeilGross);
      end;
      else
        trankName := 'Heiltrank';
    end;
    LogEintrag('HEAL', 'Spieler setzt ' + trankName + ' ein -> heilt +' +
      IntToStr(heilung) + ' LP!');
    KampfInfo := trankName + ': +' + IntToStr(heilung) + ' LP';
    Result := GegnerGreiftAn;
  end;
end;

function TKampfSystem.NutzeManatrank: TKampfErgebnis;
var
  manaPlus, aktuellesMaxMana: integer;
begin
  Result := keWeiter;
  if AktuellesMonster = nil then Exit;
  aktuellesMaxMana := BerechneMaxMana;
  manaPlus := Inventar.NutzeManatrank(aktuellesMaxMana);
  if manaPlus > 0 then
  begin
    SpielerSkills.RundenTick;
    Inventar.RundenTick;
    Inc(Statistik.GenutztMana);
    Spieler.Mana := Spieler.Mana + manaPlus;
    if Spieler.Mana > aktuellesMaxMana then
      Spieler.Mana := aktuellesMaxMana;
    LogEintrag('MANA', 'Spieler setzt Manatrank ein -> stellt +' +
      IntToStr(manaPlus) + ' MP wieder her.');
    KampfInfo := 'Manatrank: +' + IntToStr(manaPlus) + ' MP';
    Result := GegnerGreiftAn;
  end;
end;

function TKampfSystem.NutzeStaerketrank: TKampfErgebnis;
begin
  Result := keWeiter;
  if AktuellesMonster = nil then Exit;
  if Inventar.NutzeStaerketrank then
  begin
    SpielerSkills.RundenTick;
    Inc(Statistik.GenutztStaerke);
    LogEintrag('LVL', 'Spieler setzt Stärketrank ein -> +35% Stärke für 3 Runden!');
    KampfInfo := 'Stärketrank aktiv (3 Runden)';
    Result := GegnerGreiftAn;
  end;
end;

function TKampfSystem.NutzeZaubertrank: TKampfErgebnis;
begin
  Result := keWeiter;
  if AktuellesMonster = nil then Exit;
  if Inventar.NutzeZaubertrank then
  begin
    SpielerSkills.RundenTick;
    Inc(Statistik.GenutztZauber);
    LogEintrag('MANA',
      'Spieler setzt Zaubertrank ein -> +40% Zauber & Skill-Kraft für 3 Runden!');
    KampfInfo := 'Zaubertrank aktiv (3 Runden)';
    Result := GegnerGreiftAn;
  end;
end;

function TKampfSystem.SkilleAttribut(zeile: integer): boolean;
begin
  Result := Spieler.SkilleAttribut(zeile);
end;

end.
