# Esenser Weihnachtsanhänger zum Lasern

Vier Motive, je 90 × 100 mm mit 4-mm-Öse: St.-Magnus-Kirche, Peldemühle, Esenser Bär, Rathaus.
`alle-anhaenger` enthält alle vier auf einem Bogen von 190 × 210 mm. `vorschau.*` ist nur zum Ansehen.

| SVG-Farbe | DXF-Ebene | Bearbeitung |
|---|---|---|
| Schwarz, gefüllt | `GRAVUR_FLAECHE` | Flächengravur (Schrift) |
| Blau, Linie | `GRAVUR_LINIE` | Liniengravur |
| Rot, Linie | `SCHNITT_INNEN`, dann `SCHNITT_AUSSEN` | Schneiden |

- Gedacht für 3-mm-Sperrholz. Die Sternstege sind nur 1,2 mm breit; nicht viel kleiner skalieren.
- Schnittfuge ist nicht kompensiert. Nach dem Import die Breite prüfen: 90 mm.
- Die Motive sind stilisiert und nach Textbeschreibungen gezeichnet, nicht nach Fotos.

Ändern: `generate.py` anpassen, dann `pip install shapely ezdxf matplotlib && python3 generate.py`.
