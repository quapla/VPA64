# Tipps und Tricks

## Friendly Codes: allgemeine Regeln

THost ist das originale `HOST.EXE`, PHost der Portable Host (Stand 4.1h).

### Das Minenfeld übernimmt den Code eines Planeten

Ein Minenfeld hat keinen eigenen Code. Es gilt der des Planeten, der dem Besitzer des Feldes gehört und am nächsten an der Mitte des Feldes liegt. Wer diesen Planeten umstellt, stellt also auch das Feld um. Schiffe mit genau diesem Code fliegen gefahrlos hindurch.

*Gilt bei: THost, PHost, planets.nu*

### Gleicher Code: Hochbeamen erlaubt

Steht dein Schiff über einem fremden Planeten und haben beide denselben Code, kannst du mit den Beam-up-Aufträgen (Gather …) Ladung von dort holen. Groß- und Kleinschreibung muss stimmen.

*Gilt bei: THost, PHost, planets.nu*

- **PHost:** Codes mit Sonderwirkung (z. B. `mkt`) zählen nie als gleich.

### Vorsicht: Gleicher Code über einer fremden Sternenbasis

Hat die Basis den Auftrag „Force a Surrender“, ergibt sich ihr ein Schiff mit demselben Code – es gehört dann dem Gegner. Vor dem Hochbeamen also überlegen, ob dort eine Basis stehen könnte.

*Gilt bei: THost, PHost, planets.nu*

### Super Spy: X am Anfang lässt den Planeten in Ruhe

Vogelschiffe mit Super Spy können dem Planeten ihren eigenen Code aufzwingen (Super Spy Deluxe). Beginnt der Code des **Schiffes** mit `X` oder `x`, unterbleibt das; ausspioniert wird der Planet trotzdem.

*Gilt bei: THost, PHost, planets.nu*

### Bündnis mit ffX

Mit `ffX` auf einem Schiff bietest du der Rasse X ein Bündnis an (1–9, `a` = Rebellen, `b` = Kolonien). Es gilt, sobald auch die andere Seite den Code gesetzt hat. Ein Zug genügt: Danach bleibt das Bündnis bestehen, bis jemand es mit `eeX` beendet.

*Gilt bei: THost*

- **PHost:** kennt `ffX` nicht; Bündnisse laufen dort über Befehle wie `allies add 5`.
- **planets.nu:** führt `ffX` nicht in seiner Liste der Friendly Codes.

## Netze (Web Mines) bei planets.nu: welches Bündnis schützt?

Es zählt, was der **Besitzer des Netzes dir** gewährt, nicht was du ihm gewährst. Wie viel nötig ist, steht in den Spieleinstellungen unter „Other Rule Options“, getrennt für zwei Dinge:

- **Diplomatic web immunity** – dein Schiff trifft beim Flug kein Netz: je nach Spiel ab Safe Passage, ab Share Intel, nur mit Full Alliance oder gar nicht.
- **Diplomatic web drain immunity** – das Netz saugt keinen Treibstoff ab: dieselbe Stufe wie oben oder schon ab Safe Passage.

Üblich sind zwei Fälle:

- **Normal:** gegen Treffer schützt nur die Full Alliance, gegen das Absaugen schon Safe Passage. Mit Safe Passage allein kannst du also noch im Netz hängen bleiben.
- **Classic Rules:** Safe Passage schützt gegen beides.

Bei normalen Minen genügt immer Safe Passage.

*Gilt bei: planets.nu*
