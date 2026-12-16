unit uTypen;

{$mode objfpc}{$H+}

interface

type
  TKampfErgebnis = (keWeiter, keSieg, keLevelUp, keNiederlage);
  TEquipSlot = (esWaffe, esRuestung, esHelm, esSchuhe, esSchmuck);
  TRarity = (raNormal, raSelten, raUltra, raLegendaer);

const
  MAX_INSTANZ_WAVES = 30;
  BOSSE_INTERVALL = 8;

  SLOT_NAMEN: array[TEquipSlot] of string = (
    'Waffe', 'Rüstung', 'Helm', 'Schuhe', 'Schmuck'
  );

  EBENEN_NAMEN: array[TEquipSlot] of string = (
    '--- WAFFEN ---', '--- RÜSTUNG ---', '--- HELME ---', '--- SCHUHE ---', '--- SCHMUCK ---'
  );

implementation

end.

