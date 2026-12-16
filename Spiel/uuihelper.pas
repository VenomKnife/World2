unit uUIHelper;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, StdCtrls, LCLType, Types,
  uTypen, uEquipment, uInstanz, uGebiete, uWirtschaft, uKampf;

function GetRarityFarbe(r: TRarity): TColor;
function GetInventarItemBeiZeile(lb: TListBox; index: integer): TEquipItem;

procedure FuellInventarListe(lb: TListBox; eq: TEquipmentManager; wi: TWirtschaftManager);
procedure FuellAngelegtListe(lb: TListBox; eq: TEquipmentManager);
procedure FuellInstanzListe(lb: TListBox; kampf: TKampfSystem);
procedure FuellGebietListe(lb: TListBox; kampf: TKampfSystem);

procedure ZeichneKampfLogZeile(lb: TListBox; index: integer; aRect: TRect);
procedure ZeichneInventarZeile(lb: TListBox; index: integer; aRect: TRect; state: TOwnerDrawState);
procedure ZeichneAngelegtZeile(lb: TListBox; index: integer; aRect: TRect; state: TOwnerDrawState; eq: TEquipmentManager);
procedure ZeichneVergleichsZeile(lb: TListBox; index: integer; aRect: TRect);

implementation

function GetRarityFarbe(r: TRarity): TColor;
begin
  case r of
    raNormal: Result := clGray;
    raSelten: Result := clBlue;
    raUltra: Result := clRed;
    raLegendaer: Result := RGBToColor(215, 165, 0);
  else
    Result := clGray;
  end;
end;

function GetInventarItemBeiZeile(lb: TListBox; index: integer): TEquipItem;
begin
  Result := nil;
  if (lb <> nil) and (index >= 0) and (index < lb.Items.Count) then
    Result := TEquipItem(lb.Items.Objects[index]);
end;

procedure FuellInventarListe(lb: TListBox; eq: TEquipmentManager; wi: TWirtschaftManager);
var
  i: integer;
  s: TEquipSlot;
  it: TEquipItem;
  hatEintrag: boolean;
begin
  if (lb = nil) or (eq = nil) then Exit;

  eq.SortiereInventar;
  lb.Items.BeginUpdate;
  lb.Items.Clear;

  for s := Low(TEquipSlot) to High(TEquipSlot) do
  begin
    lb.Items.AddObject(EBENEN_NAMEN[s], nil);
    hatEintrag := False;
    for i := 0 to eq.Inventar.Count - 1 do
    begin
      it := eq.GetItemAusInventar(i);
      if (it <> nil) and (it.Slot = s) then
      begin
        lb.Items.AddObject('   ' + it.GetKurzeAnzeige, it);
        hatEintrag := True;
      end;
    end;
    if not hatEintrag then
      lb.Items.AddObject('   (Keine)', nil);
  end;

  if wi <> nil then
  begin
    lb.Items.AddObject('--- SCHRIFTROLLEN DES SEGENS ---', nil);
    lb.Items.AddObject('   Schriftrolle des Segens (S): ' + IntToStr(wi.SegenSelten) + 'x', nil);
    lb.Items.AddObject('   Schriftrolle des Segens (U): ' + IntToStr(wi.SegenUltra) + 'x', nil);
    lb.Items.AddObject('   Schriftrolle des Segens (L): ' + IntToStr(wi.SegenLegendaer) + 'x', nil);

    lb.Items.AddObject('--- UPP-ITEMS ---', nil);
    lb.Items.AddObject('   Bärengalle: ' + IntToStr(wi.Materialien[mtBaerengalle]) + 'x', nil);
    lb.Items.AddObject('   Weißer Stein: ' + IntToStr(wi.Materialien[mtWeisserStein]) + 'x', nil);
    lb.Items.AddObject('   Roter Stein: ' + IntToStr(wi.Materialien[mtRoterStein]) + 'x', nil);
  end;

  lb.Items.EndUpdate;
end;

procedure FuellAngelegtListe(lb: TListBox; eq: TEquipmentManager);
var
  s: TEquipSlot;
  it: TEquipItem;
begin
  if (lb = nil) or (eq = nil) then Exit;

  lb.Items.BeginUpdate;
  lb.Items.Clear;
  for s := Low(TEquipSlot) to High(TEquipSlot) do
  begin
    it := eq.GetAngelegtesItem(s);
    if it <> nil then
      lb.Items.Add(SLOT_NAMEN[s] + ': ' + it.GetKurzeAnzeige)
    else
      lb.Items.Add(SLOT_NAMEN[s] + ': [Leer]');
  end;
  lb.Items.EndUpdate;
end;

procedure FuellInstanzListe(lb: TListBox; kampf: TKampfSystem);
var
  i, gemerkterIndex: integer;
  b: TInstanzBereich;
  statusText: string;
begin
  if (lb = nil) or (kampf = nil) then Exit;

  gemerkterIndex := lb.ItemIndex;
  kampf.Instanzen.AktualisiereInstanzen(kampf.Spieler.Level);
  lb.Items.Clear;

  for i := 0 to High(kampf.Instanzen.Bereiche) do
  begin
    b := kampf.Instanzen.Bereiche[i];

    if kampf.Spieler.Level < b.MinLevel then
      statusText := 'Instanz [Lv.' + IntToStr(b.MinLevel) + '-' + IntToStr(b.MaxLevel) + ']  [Gesperrt - Ab Lv.' + IntToStr(b.MinLevel) + ']'
    else if kampf.Instanzen.IstInstanzAbgeschlossen(i) then
      statusText := 'Instanz [Lv.' + IntToStr(b.MinLevel) + '-' + IntToStr(b.MaxLevel) + ']  [FARM-MODUS - Ziel Lv.' + IntToStr(b.ZielLevel) + ']'
    else
      statusText := 'Instanz [Lv.' + IntToStr(b.MinLevel) + '-' + IntToStr(b.MaxLevel) + ']  [VERFÜGBAR - Ziel Lv.' + IntToStr(b.ZielLevel) + ']';

    lb.Items.Add(statusText);
  end;

  if (gemerkterIndex >= 0) and (gemerkterIndex < lb.Items.Count) then
    lb.ItemIndex := gemerkterIndex
  else if lb.Items.Count > 0 then
    lb.ItemIndex := 0;
end;

procedure FuellGebietListe(lb: TListBox; kampf: TKampfSystem);
var
  i, gemerkterIndex: integer;
  g: TGebietInfo;
  statusText: string;
begin
  if (lb = nil) or (kampf = nil) then Exit;

  gemerkterIndex := lb.ItemIndex;
  kampf.Gebiete.AktualisiereGebiete(kampf.Spieler.Level);
  lb.Items.Clear;

  for i := 0 to High(kampf.Gebiete.Gebiete) do
  begin
    g := kampf.Gebiete.Gebiete[i];

    if kampf.Spieler.Level < g.MinLevel then
      statusText := g.Name + '  [Gesperrt - Ab Lv.' + IntToStr(g.MinLevel) + ']  |  ' + g.DropText
    else if kampf.Spieler.Level >= g.MaxLevel + 6 then
      statusText := g.Name + '  [Überlevelt: Wenig EXP/Loot]  |  ' + g.DropText
    else
      statusText := g.Name + '  [VERFÜGBAR]  |  ' + g.DropText;

    lb.Items.Add(statusText);
  end;

  if (gemerkterIndex >= 0) and (gemerkterIndex < lb.Items.Count) then
    lb.ItemIndex := gemerkterIndex
  else if lb.Items.Count > 0 then
    lb.ItemIndex := 0;
end;

procedure ZeichneKampfLogZeile(lb: TListBox; index: integer; aRect: TRect);
var
  zeile, typ, nachricht: string;
  trennPos: integer;
begin
  zeile := lb.Items[index];
  trennPos := Pos('|', zeile);

  if trennPos > 0 then
  begin
    typ := Copy(zeile, 1, trennPos - 1);
    nachricht := Copy(zeile, trennPos + 1, Length(zeile));
  end
  else
  begin
    typ := 'INFO';
    nachricht := zeile;
  end;

  lb.Canvas.Brush.Color := clWhite;
  lb.Canvas.FillRect(aRect);

  if typ = 'LEER' then Exit;

  lb.Canvas.Font.Style := [];
  if typ = 'SDMG' then
  begin
    lb.Canvas.Font.Color := clRed;
    lb.Canvas.Font.Style := [fsBold];
  end
  else if typ = 'GDMG' then
    lb.Canvas.Font.Color := RGBToColor(180, 0, 0)
  else if typ = 'HEAL' then
  begin
    lb.Canvas.Font.Color := clGreen;
    lb.Canvas.Font.Style := [fsBold];
  end
  else if typ = 'MANA' then
    lb.Canvas.Font.Color := clBlue
  else if (typ = 'SIEG') or (typ = 'LVL') then
  begin
    lb.Canvas.Font.Color := RGBToColor(200, 110, 0);
    lb.Canvas.Font.Style := [fsBold];
  end
  else
  begin
    lb.Canvas.Font.Color := RGBToColor(60, 60, 70);
    lb.Canvas.Font.Style := [fsBold];
  end;

  lb.Canvas.TextOut(aRect.Left + 6, aRect.Top + 2, nachricht);
end;

procedure ZeichneInventarZeile(lb: TListBox; index: integer; aRect: TRect; state: TOwnerDrawState);
var
  it: TEquipItem;
  zeile: string;
begin
  zeile := lb.Items[index];
  it := GetInventarItemBeiZeile(lb, index);

  if it = nil then
  begin
    if Pos('---', zeile) > 0 then
    begin
      lb.Canvas.Brush.Color := RGBToColor(235, 238, 245);
      lb.Canvas.FillRect(aRect);
      lb.Canvas.Font.Color := RGBToColor(40, 50, 75);
      lb.Canvas.Font.Style := [fsBold];
    end
    else if Pos('(Keine)', zeile) > 0 then
    begin
      lb.Canvas.Brush.Color := clWhite;
      lb.Canvas.FillRect(aRect);
      lb.Canvas.Font.Color := clSilver;
      lb.Canvas.Font.Style := [fsItalic];
    end
    else
    begin
      lb.Canvas.Brush.Color := clWhite;
      lb.Canvas.FillRect(aRect);
      lb.Canvas.Font.Color := RGBToColor(45, 75, 45);
      lb.Canvas.Font.Style := [fsBold];
    end;
    lb.Canvas.TextOut(aRect.Left + 6, aRect.Top + 3, zeile);
    Exit;
  end;

  if odSelected in state then
    lb.Canvas.Brush.Color := RGBToColor(230, 235, 245)
  else
    lb.Canvas.Brush.Color := clWhite;

  lb.Canvas.FillRect(aRect);
  lb.Canvas.Font.Color := GetRarityFarbe(it.Rarity);
  lb.Canvas.Font.Style := [fsBold];
  lb.Canvas.TextOut(aRect.Left + 6, aRect.Top + 3, zeile);
end;

procedure ZeichneAngelegtZeile(lb: TListBox; index: integer; aRect: TRect; state: TOwnerDrawState; eq: TEquipmentManager);
var
  it: TEquipItem;
begin
  if odSelected in state then
    lb.Canvas.Brush.Color := RGBToColor(230, 235, 245)
  else
    lb.Canvas.Brush.Color := clWhite;

  lb.Canvas.FillRect(aRect);

  if (index >= 0) and (index <= 4) then
    it := eq.GetAngelegtesItem(TEquipSlot(index))
  else
    it := nil;

  if it <> nil then
  begin
    lb.Canvas.Font.Color := GetRarityFarbe(it.Rarity);
    lb.Canvas.Font.Style := [fsBold];
  end
  else
  begin
    lb.Canvas.Font.Color := clGray;
    lb.Canvas.Font.Style := [];
  end;

  lb.Canvas.TextOut(aRect.Left + 6, aRect.Top + 3, lb.Items[index]);
end;

procedure ZeichneVergleichsZeile(lb: TListBox; index: integer; aRect: TRect);
var
  zeile, typ, textPart: string;
  p: integer;
begin
  zeile := lb.Items[index];
  p := Pos('|', zeile);
  if p > 0 then
  begin
    typ := Copy(zeile, 1, p - 1);
    textPart := Copy(zeile, p + 1, Length(zeile));
  end
  else
  begin
    typ := 'INFO';
    textPart := zeile;
  end;

  lb.Canvas.Brush.Color := clWhite;
  lb.Canvas.FillRect(aRect);
  lb.Canvas.Font.Style := [fsBold];

  if typ = 'GOOD' then
    lb.Canvas.Font.Color := clGreen
  else if typ = 'BAD' then
    lb.Canvas.Font.Color := clRed
  else if typ = 'HEAD' then
    lb.Canvas.Font.Color := clNavy
  else
  begin
    lb.Canvas.Font.Color := clGray;
    lb.Canvas.Font.Style := [];
  end;

  lb.Canvas.TextOut(aRect.Left + 6, aRect.Top + 3, textPart);
end;

end.

