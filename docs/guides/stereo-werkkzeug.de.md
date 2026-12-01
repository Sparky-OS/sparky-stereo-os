# Stereo Werkkzeug: prozedurale Texturen, mit KI-Partnern

[English](stereo-werkkzeug.en.md) · [Polski](stereo-werkkzeug.pl.md) · [Português (Brasil)](stereo-werkkzeug.pt-BR.md) · [Français](stereo-werkkzeug.fr.md) · [Deutsch](stereo-werkkzeug.de.md) · [Español](stereo-werkkzeug.es.md) · [日本語](stereo-werkkzeug.ja.md) · [한국어](stereo-werkkzeug.ko.md) · [简体中文](stereo-werkkzeug.zh-CN.md) · [繁體中文](stereo-werkkzeug.zh-TW.md)

**Kurz gesagt:** Installieren Sie Stereo Werkkzeug über Stereo APTus, starten Sie es im Anwendungsmenü unter Grafik, und bauen Sie eine Textur aus Operatoren, oder lassen Sie das Programm die Operatoren für ein Bild Ihrer Wahl finden; dann sehen Sie das Relief der Textur auf einer Kugel, auf einem 3D-Bildschirm in 3D.

Stereo Werkkzeug ist der Textur-Editor von Sparky Stereo OS, gebaut auf werkkzeug3, dem Werkzeug, mit dem Farbrausch seine Demos und .kkrieger gemacht hat.
Eine Textur ist eine kurze Prozedur, einige Operatoren, die sie zeichnen, statt eines Bildes: Sie bleibt klein, hat keine eigene Größe, und jeder Schritt lässt sich später ändern.
KI-Partner können mit Ihnen am selben Projekt arbeiten, auf die Art, die Sie wählen.
Die Bilder dieser Seite zeigen das Programm auf Englisch; die fett gesetzten Namen sind die, die es auf Deutsch zeigt.

## Installieren

1. Öffnen Sie **Stereo APTus** im Anwendungsmenü (**System**). Es fragt nach Ihrem Passwort und liest dann, was jede Paketquelle anbietet, bevor sich sein Fenster öffnet; das kann einige Minuten dauern.
2. Suchen Sie unter **Stereo-Player, Editoren und Werkzeuge** den Eintrag **Stereo Werkkzeug**. Die Karte sagt vor der Installation, was heruntergeladen wird und wie viel Platz es braucht.
3. Klicken Sie auf **Installieren**.

Im Terminal lautet es `sudo apt install stereo-werkkzeug`.

## Starten

Öffnen Sie das **Anwendungsmenü**, dann **Grafik** und **Stereo Werkkzeug**, oder tippen Sie „Werkkzeug“ in das Suchfeld des Menüs.

![Das Anwendungsmenü mit geöffneter Grafik bei Stereo Werkkzeug](images/stereo-werkkzeug/menu.jpg)

Wenn sich zum ersten Mal ein KI-Partner verbindet, fragt das Programm, wie Partner an Ihren Projekten arbeiten sollen (siehe unten); bis Sie antworten, kann ein Partner Ihr Projekt lesen und zeichnen, aber nicht ändern.

## Eine Textur machen

- **Datei > Neu aus einem Beispiel** öffnet eine fertige Textur zum Zerlegen, oder **Datei > Öffnen …** öffnet ein werkkzeug3-Projekt (`.k`).
- **Bearbeiten > Operator hinzufügen …** fügt einen Schritt hinzu; die Werte jedes Operators stehen im Bereich **Parameter**, und jede Änderung lässt sich rückgängig machen.

## Das Programm eine Textur für ein Bild finden lassen

1. **Bearbeiten > Ein Bild anpassen …**, dann ein Bild wählen. Der Bereich **Ein Bild anpassen** nennt seinen Namen und seine Größe.
2. **Wie anpassen …** öffnet **Wie das Bild angepasst wird**. In der letzten Zeile, **Das Bild zeigt**, sagen Sie, was auf dem Bild ist: eine Ziegelwand (**Eine Ziegelwand: die Ziegel hervortretend, eine gerundete Stufe in den Mörtel**) oder Rinde (**Rinde: Risse versenkt, Äste hervortretend**); die Art bestimmt, wie das Relief gelesen wird. Die anderen Zeilen können bleiben, wie sie sind.
3. **OK**, dann **Das Bild anpassen**. Das Programm liest die Pixel des Bildes und legt Operatoren an, die ein Bild wie dieses zeichnen, auf einer eigenen Seite (ein Ziegelfoto von 512 × 512 brauchte etwa 10 Sekunden). Jeder Operator lässt sich ändern, und **Rückgängig** geht Schritt für Schritt zurück.

![Wie das Bild angepasst wird, mit „Eine Ziegelwand“ gewählt](images/stereo-werkkzeug/how-to-fit.jpg)

![Die angepasste Ziegelwand: ihre Seite mit Operatoren und das Journal der beiden Anpassungsschritte](images/stereo-werkkzeug/fitted.jpg)

## In 3D sehen

- **Ansicht > Das Bild zeigen auf > Eine Kugel** (oder eine Ebene oder ein Würfel) zeigt die Textur auf einem beleuchteten Objekt mit ihrem Relief.
- **3D > In 3D anzeigen**, von Anfang an markiert, zeigt die Vorschau mit einem Bild für jedes Auge, innerhalb des Fensters; heben Sie die Markierung auf, um ein einziges Bild zu sehen.
- **3D > Anzeige-Einstellungen …** öffnet die Anzeige-Einstellungen der Arbeitsfläche, wo das 3D jedes Bildschirms eingeschaltet und sein Format, die Reihenfolge der Augen und die Tiefe eingestellt werden. Stereo Werkkzeug gibt beide Augen an die Arbeitsfläche; das Format des Bildschirms ist Sache der Arbeitsfläche.
- **3D > Renderauflösung pro Auge** legt fest, mit wie vielen Pixeln jedes Auge gezeichnet wird.
- **Datei > Das Stereobild exportieren …** schreibt beide Augen in ein Stereo-PNG (`.pns`).

![Die Ziegeltextur auf einer Kugel in der Vorschau](images/stereo-werkkzeug/sphere.jpg)

## Speichern

**Datei > Speichern** hält das Projekt als werkkzeug3-Projekt (`.k`) fest: seine Seiten und Operatoren, kein Bild; so bleibt es klein, und jeder Schritt bleibt änderbar.
Wenn Sie das Fenster mit ungespeicherten Änderungen schließen, fragt das Programm, ob es sie speichern soll.

## Mit einem KI-Partner arbeiten

Ein Assistent, der das Model Context Protocol spricht, verbindet sich über das eigene Werkzeug des Programms mit dem offenen Fenster:

```sh
swz-mcp --attach "$XDG_RUNTIME_DIR/stereo-werkkzeug.sock"
```

In Claude Code zum Beispiel: `claude mcp add stereo-werkkzeug -- swz-mcp --attach "$XDG_RUNTIME_DIR/stereo-werkkzeug.sock"`; andere Assistenten haben ihren eigenen Weg, einen Server hinzuzufügen.

Beim ersten Mal fragt das Programm **Wie sollen KI-Partner an Ihren Projekten arbeiten?**

![Die Frage bei der ersten Verbindung eines Partners, noch nichts gewählt](images/stereo-werkkzeug/partner-question.jpg)

- **Anwenden und zeigen:** Die Änderung eines Partners wird sofort gemacht, unter dem Namen des Partners, und gezeigt; Sie machen sie rückgängig wie jeden anderen Schritt.
- **Nur vorschlagen:** Die Änderung eines Partners wird als Vorschlag aufbewahrt, bis Sie sie übernehmen.
- **Jedes Mal fragen:** Sie werden bei jeder Änderung gefragt, und der Partner wartet auf Ihre Antwort.

Ihre Wahl bleibt erhalten, und Sie können sie jederzeit unter **Einstellungen > Stereo Werkkzeug einrichten …**, Seite **KI-Partner**, ändern.

`wz --help` und `swz-mcp --help` sagen auf Deutsch, wie die Befehle des Programms benutzt werden; `man wz` enthält das Handbuch (auf Englisch).

## Entfernen

In Stereo APTus hat dieselbe Karte **Deinstallieren**; im Terminal `sudo apt purge stereo-werkkzeug`.
Ihre Projekte sind Ihre Dateien und bleiben, wo Sie sie gespeichert haben.

## Mitwirkende

werkkzeug3 und seine Operatoren stammen von Farbrausch und .theprodukkt (Dierk Ohlerich, Fabian Giesen, Thomas Mahlke, Christoph Muetze, Tammo Hinrichs und Bastian Zuehlke), BSD-Lizenz; die Mitwirkenden der Edition stehen in [ATTRIBUTIONS.md](../../ATTRIBUTIONS.md).
