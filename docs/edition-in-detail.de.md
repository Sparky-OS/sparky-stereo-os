# Sparky Stereo OS im Detail

[English](edition-in-detail.md) · [Português](edition-in-detail.pt-BR.md) · [Polski](edition-in-detail.pl.md) · [Français](edition-in-detail.fr.md) · [Deutsch](edition-in-detail.de.md) · [Español](edition-in-detail.es.md) · [日本語](edition-in-detail.ja.md) · [한국어](edition-in-detail.ko.md) · [简体中文](edition-in-detail.zh-CN.md) · [繁體中文](edition-in-detail.zh-TW.md)

**Für** Leser, die das ganze Bild möchten: jeder Abschnitt der Startseite in voller Länge, mit Bildern, Messwerten, Mitwirkenden und Links.
[Zurück zur Startseite](../README.de.md)

**Gestalten und entdecken Sie in 3D auf dem Bildschirm, den Sie schon haben: malen, Fotos und Videos bearbeiten, Moleküle und Globen erkunden, dann Filme ansehen und spielen.**
Ein 3D-Fernseher funktioniert, ebenso jeder gewöhnliche Monitor mit einer günstigen Rot-Cyan-Brille, und jetzt auch ein kompatibles Android-Telefon in einem preiswerten Betrachter: ein [nutzbarer Stereo-Desktop über USB](https://github.com/Sparky-OS/flat-headset/blob/main/docs/usb-desktop-2026-10-19.md), getestet auf älterer Hardware.
Sparky Stereo OS, Daniel Ramos' Edition von SparkyLinux (von Paweł "pavroo" Pijanowski), ist ein Linux-System mit einem neuen Stereo-KDE-Plasma-Desktop.

**Leichter für Ihren Rechner und für den Planeten:** Jedes Paket kommt ohne die Kommentare und Notizen, die Programme nie lesen; dieselbe Arbeit liest so weniger vom Datenträger: weniger Ein-/Ausgabe, weniger Energie und weniger Verschleiß.
[Gemessen](lean-code-packages.md#why-it-matters): Das Lesen der C++-Header erfordert 2 bis 4 % weniger Arbeit als unter Debian, ohne dass etwas verloren geht.

**Die Architektur lesen:** [illustrierter Leitfaden und Repository-Karte](architectural-synthesis.md), mit einer [Infografik in voller Größe und einer Textfassung](architecture-infographic.md), angepasst und geprüft anhand von Daniels Recherche mit Gemini / NotebookLM.

<a href="#seen-in-3d"><img src="screenshots/translucent-stereo-desktop-anaglyph.jpg" width="99%" alt="Der Stereo-Desktop in 3D mit durchscheinenden Fenstern: vorn das Einstellungsmenü von Dolphin mit der Liste der Farbschemata, dahinter treten die Glasfenster stufenweise zurück, am tiefsten liegen die Systemüberwachung und das Hintergrundbild (Rot-Cyan-Anaglyphe)"></a>

**Stereo-Desktop:** Der Desktop selbst hat Tiefe.
Was Sie gerade benutzen, liegt auf der Bildschirmebene, und seine Menüs treten nach vorn, wie hier das Menü und das Untermenü von Marble, während die Fenster dahinter eines nach dem anderen zurücktreten, wie Blätter in einem Stapel, mit dem Hintergrundbild am tiefsten.
Ein 3D-Programm behält seine eigene Tiefe in seinem Fenster, wie Marbles Globus.
Jeweils einige Pixel, innerhalb der Grenzen, die Sie wählen.

<a href="#seen-in-3d"><img src="screenshots/doom-2016-in-a-window-anaglyph.jpg" width="32%" alt="DOOM (2016) in einem Fenster, in 3D, darunter die flache Plasma-Leiste (Rot-Cyan-Anaglyphe)"></a> <a href="#seen-in-3d"><img src="screenshots/marble-globe-anaglyph.jpg" width="32%" alt="Marbles Globus vor den Sternen, in 3D (Rot-Cyan-Anaglyphe)"></a> <a href="#seen-in-3d"><img src="screenshots/stereo-desktop-anaglyph.jpg" width="32%" alt="Der Stereo-Desktop in 3D: die Leiste auf der Bildschirmebene, davor ein Lautstärke-Fenster, dahinter die zurücktretenden Fenster (Rot-Cyan-Anaglyphe)"></a>

*Mit einer Rot-Cyan-Brille erscheinen diese Bilder in 3D ([mehr](#seen-in-3d)).*

**In Entwicklung:** Das [Entwicklungs-APK von Flat Headset und die zugehörige Aktualisierungsanleitung für den PC](https://github.com/Sparky-OS/flat-headset/tree/main/apk) sind verfügbar, und ein Entwickler-ISO für Tester startet nun auf neuen PCs mit eingeschaltetem Secure Boot, auf älteren BIOS-PCs und auf 32-Bit-UEFI-Rechnern; das endgültige ISO der Stereo-Edition wird noch vorbereitet ([wohin es geht](#where-it-is-going)).

- **[Gestalten](#create):** in 3D und in hoher Farbtiefe malen (16 Bit je Farbe statt 8) und 3D-Fotos und 3D-Videos bearbeiten.
- **[Wissenschaft und Technik](#science-and-engineering):** Marbles Globus, die Graphen von KAlgebra und die Moleküle von Kalzium in 3D; 3D-Modelle und Leiterplatten sind in Arbeit.
- **[Ansehen und Spielen](#watch-and-play):** 3D-Filme, 3D-Fotos und Spiele, im Fenster oder im Vollbild.
- **[Entwickeln](#for-developers):** Machen Sie Ihr Programm einmal 3D-fähig; der Desktop passt es an jeden Bildschirm an.
- **[Eine andere Distribution?](other-distributions.md)** Warum wir nicht für sie paketieren und wie ihre Betreuer unsere Korrekturen übernehmen können.

**Nächster Schritt: Erzählen Sie uns von Ihrer 3D-Ausrüstung** und erfahren Sie als Erste, wenn es bereit ist.
<br>Melden Sie sich in Ihrer Sprache an: [🇨🇦](https://github.com/Sparky-OS/sparky-stereo-os/issues/26) [🇧🇷](https://github.com/Sparky-OS/sparky-stereo-os/issues/25) [🇵🇱](https://github.com/Sparky-OS/sparky-stereo-os/issues/27) [🇫🇷](https://github.com/Sparky-OS/sparky-stereo-os/issues/80) [🇩🇪](https://github.com/Sparky-OS/sparky-stereo-os/issues/153) [🇲🇽](https://github.com/Sparky-OS/sparky-stereo-os/issues/351) [🇯🇵](https://github.com/Sparky-OS/sparky-stereo-os/issues/81) [🇰🇷](https://github.com/Sparky-OS/sparky-stereo-os/issues/83) [🇨🇳](https://github.com/Sparky-OS/sparky-stereo-os/issues/84) [🇭🇰](https://github.com/Sparky-OS/sparky-stereo-os/issues/85)

<a id="vr-is-also-a-stereo-monitor"></a>
### VR ist auch ein Stereo-Monitor

**Verstaubt Ihr VR-Headset im Schrank?**
Sparky Stereo OS macht es wieder zu einem 3D-Bildschirm: Spielen Sie 3D-Spiele, sehen Sie 3D-Filme an, bearbeiten Sie 3D-Inhalte, schreiben Sie E-Mails und programmieren Sie auf dem gesamten Desktop in 3D, und spielen Sie PCVR-Spiele über SteamVR, sofern Ihr Headset unter Linux funktioniert.
Ein kompatibles Android-Telefon in einem preiswerten Betrachter funktioniert schon heute; eigenständige Headsets wie die Quest sind als Nächstes dran und noch nicht getestet.

Die meisten Headsets sind ein Paar kleiner Bildschirme, einer für jedes Auge, und die übrigen teilen einen Bildschirm in zwei Hälften, genau wie ein 3D-Fernseher; derselbe Desktop bedient daher beide.
- **Der 3D-Bildschirm, den Sie schon in der Tasche haben:** Ein preiswerter Betrachter im Cardboard-Stil macht ein kompatibles Android-Telefon zu einem Bildschirm für den Stereo-Desktop, in voller Farbe, mit einer eigenen Ansicht für jedes Auge. Am 19. Oktober hat Daniel den USB-Aufbau mit halbhoher Oben-Unten-Anordnung auf einem Redmi Note 7 und einem A10-Laptop von 2016 als nutzbar abgenommen: Der Desktop funktioniert und die Maus reagiert direkt. Video hat sich deutlich verbessert, ruckelt aber noch etwas; der erste Test im Heim-WLAN kommt USB näher, während Direct Wi-Fi längere Aussetzer zeigt. Volle Auflösung und weitere Geräte müssen noch getestet werden ([Messwerte und Grenzen](https://github.com/Sparky-OS/flat-headset/blob/main/docs/usb-desktop-2026-10-19.md)). Der PC übernimmt das Zeichnen und gibt einem älteren Telefon eine neue Aufgabe. Das [Entwicklungs-APK, der Quellcode und die zugehörige Aktualisierungsanleitung für den PC](https://github.com/Sparky-OS/flat-headset/tree/main/apk) stehen gemeinsam bereit; aktualisieren Sie zuerst den Entwicklungs-Live-USB-Stick oder den installierten PC. Der Android-Betrachter bleibt ein Test-Build. Fotos vom [ersten Test](https://github.com/Sparky-OS/flat-headset#the-first-test-12-october-2026) und vom [Desktop auf dem Telefon](https://github.com/Sparky-OS/flat-headset#the-desktop-on-the-phone-14-october-2026).
- **VR-Filme:** Bino spielt 360°- und 180°-Filme, flach oder in 3D, auf jedem 3D-Bildschirm ab, und die Maus dreht die Ansicht.
- **VR-Spiele:** Half-Life 2 und DOOM (2016) erreichen über ihre VR-Modi einen 3D-Bildschirm.

<a id="who-builds-it"></a>
## Wer es baut

Daniel, aus einer Favela in Brasília, bislang mit drei menschlichen Mitwirkenden: Jeromy Streets, dessen Video-Hintergrundbild für Plasma ([org.kde.video](https://github.com/Sparky-OS/org.kde.video)) jetzt bei Sparky-OS liegt und von ihm betreut wird, Eff (effcol), der den Code von iZ3D als [wiz3D](https://github.com/Sparky-OS/wiz3D) am Leben hält und ihn hier betreut, sowie Pedro F. Albanese (pedroalbanese), der die Ed521-Signaturbibliothek geschrieben hat, auf die [Sparky CA](https://github.com/Sparky-OS/sparky-ca) aufbaut, und der Sparky CA hier gemeinsam mit Daniel betreut.
Stereo unter Linux wartete jahrelang auf Freiwillige: Frühere Versuche stockten, weil die Prüfer keinen 3D-Bildschirm hatten, und die Arbeit reicht über den Kernel, Mesa, KWin, FFmpeg, die Player und die Webstandards.
Es fand sich kein anderer Entwickler, der das tragen wollte, daher sind die anderen Partner hier KI-Partner, angeleitet und geprüft von Daniel und benannt unter [KI-Herkunft](ai-provenance.md).
Wenn Sie es lieber von Menschenhand gebaut sehen möchten, sind Sie herzlich willkommen: Jeder Fork ist öffentlich und jede Aufgabe steht offen.
Alles wird auf zwei gewöhnlichen Rechnern gebaut und getestet, einem Heim-PC und einem Laptop von 2016: [die Hardware](hardware.md).
Auf diesem Laptop hält jeder Desktop-Fall 24 fps in 2D und 3D: [was Stereo in KWin kostet, gemessen](measurements/kwin-stereo-cost-a10-2026-10-23.md).

<a id="where-it-is-going"></a>
## Wohin es geht

Die Edition ist der laufende Beweis, und was sie herausfindet, fließt zurück in offene Standards.
Daniel leitet gemeinsam mit Milton Ponson die [Procedural Memory Knowledge Representation Community Group (PM-KR)](https://www.w3.org/community/pm-kr/) des W3C.
Unser Bericht [Stereo 3D on Linux and the Web](https://www.w3.org/publications/spec-generator/?type=respec&url=https://raw.githubusercontent.com/w3c-cg/pm-kr/main/reports/source/stereo-3d-adoption-report.html) liegt dort als persönlicher Vorschlag vor, als Grundlage für die Diskussion in der Gruppe: welche etablierten Spezifikationen bereits 3D tragen, was Linux und das Web nie übernommen haben und was ein Browser bräuchte.
Das ist auch das Thema unseres Vortrags in der Media and Entertainment Interest Group des W3C am 13. Oktober 2026 ([Folien](talks/2026-10-13-w3c-me-ig.md)).
Beim TPAC 2026 des W3C brachte Daniel schriftliche Beiträge in sieben Breakout-Sitzungen ein ([der Bericht](https://github.com/w3c-cg/pm-kr/blob/main/talks/2026-10-30-tpac-2026-report/README.md)); die Nachbereitung der Sitzung „Web of Worlds“ führte seinen [Beitrag zu dieser Sitzung](https://github.com/w3c-cg/pm-kr/blob/main/talks/2026-10-30-tpac-web-of-worlds/README.md) als „in-depth analysis“ auf, und der nächste Schritt der Sitzung ist ein Workshop von W3C, Metaverse Standards Forum und Khronos.
Nach dem TPAC misst unser zweiter Bericht, [Stereo 3D after TPAC 2026: Closed Stacks Retreated, Open Standards Stayed](https://www.w3.org/publications/spec-generator/?type=respec&url=https://raw.githubusercontent.com/w3c-cg/pm-kr/main/reports/source/stereo-3d-closed-stacks-open-standards.html), die Märkte für Headsets und 3D-Fernseher, zeigt Fall für Fall, warum geschlossene Stacks sich zurückzogen, während offene Standards blieben, und listet auf, was wir seither eröffnet haben; es ist Daniels persönlicher Bericht, kein Gruppenbericht.
Die Teilnahme an der Gruppe ist mit einem W3C-Konto kostenlos, und Mithilfe ist willkommen: Testen Sie auf Ihrem Bildschirm, prüfen Sie den Bericht oder bringen Sie Ihren Anwendungsfall ein.

<a id="create"></a>
## Gestalten

**Malen, Fotos und Videos in 3D bearbeiten und in hoher Farbtiefe malen: 16 Bit je Farbe statt 8.**

**In Entwicklung: die Craft-Apps in 3D.**
Die Craft-Apps aus [ArtCraft](https://github.com/storytold/artcraft) von storytold sind die Kreativsuite, die wir in 3D bringen: eine Programmfamilie von Foto- und Videobearbeitung über CAD, 2D-Animation und Vektorgrafik bis zu Texturmalerei und Materialien, geschrieben in Rust unter der MIT- oder Apache-2.0-Lizenz.
PhotoCraft und FilmCraft sind mit 3D veröffentlicht; wir übertragen diese Arbeit und die von LightCraft auf ihre aktuellen Versionen und planen die übrigen Apps.

- **Malen:** Krita malt auf einer 16-Bit-Leinwand und auf einer 3D-Leinwand mit 16 Bit für jedes Auge.
- **Fotos:** digiKam und Showfoto zeigen 3D-Fotos im Album, auf dem Leuchttisch, in der Diaschau und im Editor; KolourPaint bearbeitet ein 3D-Bild und speichert es mit seiner 3D-Markierung.
- **Video:** In Kdenlive kennt ein Clip seine 3D-Anordnung, die Monitore können ihn in 3D anzeigen, und das Rendern behält die 3D-Markierung.
- <a id="stories"></a>**Geschichten:** [StorySplat](https://storysplat.com) („Verwandeln Sie Ihre 3D-Scans in interaktive Rundgänge“) baut Rundgänge durch 3D-Scans realer Orte direkt im Browser, und sein 3D View zeigt sie auf jeder registrierten Ausgabe in 3D, zuerst im Side-by-Side-Modus auf einem Sony-3D-Fernseher getestet.
- **Geplant, später:** [Plasma Studio](https://invent.kde.org/niccolove/plasma-studio), Niccolò Venerandis KDE-App für Video, Audio, Fotos, Vektorgrafik und 3D an einem Ort. Seine 3D-Szenen bekämen eine Ansicht pro Auge und seine Vektorgrafik Tiefe über [SVGStereo](https://github.com/Sparky-OS/svgstereo), unsere 3D-Markierung für SVG-Zeichnungen; [unser Fork](https://invent.kde.org/danielcamposramos/plasma-studio) bleibt für diese Untersuchung erhalten.

<a id="scan"></a>
**Einen Gegenstand oder einen Ort zu einem 3D-Modell scannen.**
Sie nehmen ein Video rund um einen Gegenstand oder durch einen Ort auf, etwa mit einem Telefon, und das Programm macht daraus auf Ihrem eigenen Rechner ein 3D-Modell, in dem man sich bewegen kann.
Das Programm ist [Spirula Studio](https://github.com/harry7557558/spirula-studio) von Harry (J.X.) C. unter der GPLv3; das erzeugte Modell heißt 3D Gaussian Splat, und es kann daraus auch ein texturiertes Netz erstellen.
Die Edition zeigt das Modell auf jedem von ihr unterstützten Bildschirm in 3D, mit einer Ansicht pro Auge; diese Arbeit liegt in [unserem Fork](https://github.com/Sparky-OS/spirula-studio).
Mit einem fertigen Scan kann [StorySplat](#stories) seine Geschichte erzählen: Es baut Rundgänge aus 3D-Scans dieser Art und zeigt sie in 3D.

Jedes Programm vollständig: [Programme](#programs-the-edition-changes-for-stereo-3d-and-deep-colour).

<a id="for-theme-designers-and-customizers"></a>
### Für Theme-Designer und alle, die ihren Desktop anpassen

**Auf diesem Desktop entscheidet ein Theme, was hervortritt und was zurücktritt:** [Neuland für das Theme-Design](#depth-on-the-desktop).

<a id="science-and-engineering"></a>
## Wissenschaft und Technik

**In 3D lernen und konstruieren: Globus, Graphen und Moleküle funktionieren heute in 3D, und 3D-Modelle sowie Leiterplatten sind in Arbeit.**
- **Lernen und Wissenschaft:** Marbles Globus, die Graphen von KAlgebra, die Moleküle von Kalzium und der Kubrick-Würfel, standardmäßig in 3D auf einem 3D-Desktop.
- **3D-Modelle und Leiterplatten:** 3D-Vorschauen in OpenSCAD, KiCad und F3D sind in Arbeit.
- **Scannen:** Aus einem Video eines Bauteils, eines Geländes oder einer Probe wird mit Spirula Studio ein 3D-Modell ([Scannen](#scan)).
- **Vom Schreibtisch bis zum Kunden, in voller Farbe:** Dasselbe Modell mit Tiefe auf einem brillenlosen 3D-Monitor am Schreibtisch des Ingenieurs (mit [DisplayXR](https://displayxr.org), in Arbeit), auf einem 3D-Fernseher oder 3D-Projektor für ein Team oder eine Schulung, und auf dem eigenen Telefon jedes Mitarbeiters und jedes Kunden in einem Cardboard-Betrachter ([Flat Headset](https://github.com/Sparky-OS/flat-headset)). Es ist von Anfang bis Ende offen, sodass niemand an einen einzigen Display-Hersteller gebunden ist.

Jedes Programm vollständig: [Programme](#programs-the-edition-changes-for-stereo-3d-and-deep-colour).

<a id="watch-and-play"></a>
## Ansehen und Spielen

**3D-Filme, 3D-Fotos und Spiele erscheinen in 3D in ihrem eigenen Fenster oder im Vollbild, und der Rest des Desktops bleibt, wie er ist.**
- **Bildschirme:** Ein 3D-Fernseher, 3D-Monitor oder 3D-Projektor, einschließlich der [HDMI®](https://www.hdmi.org/resource/brand)-3D-Geräte von 2010 bis 2013, oder jeder gewöhnliche Monitor mit Rot-Cyan-Brille; jeder Bildschirm kann gleichzeitig eine andere Art von 3D anzeigen, und brillenlose 3D-Monitore sind gemeinsam mit dem DisplayXR-Team in Arbeit.
- **Filme:** 3D-Videos laufen in 3D in Haruna, VLC, mpv, Bino, PlasmaTube und weiteren Programmen.
- **Fotos:** Gwenview, digiKam und KolourPaint zeigen 3D-Fotos (MPO, JPS und Stereo-PNG) in 3D.
- **Spiele:** DOOM (2016) in einem Fenster und Half-Life 2, beide über einen VR-Modus ([die Formel](formula.md)); [Slay the Tire](https://store.steampowered.com/app/5379690/Slay_the_Tire/?utm_source=web-github-com&utm_medium=press&utm_campaign=launch_2026), ein Windows-Spiel, über seinen eigenen Side-by-Side-3D-Modus.
- **Ein auf Spiele abgestimmter Kernel:** Die Edition läuft mit Linux 7.3 und unseren Stereo-Patches. Sein neuer Scheduler hob die niedrigste Bildrate eines Spiels auf einer älteren CPU im eigenen Test des Autors von 4 auf 29 fps an ([die Zahlen](https://lore.kernel.org/all/20260511113104.563854162@infradead.org/)), und er ermöglicht AMD-Karten mit wenig Videospeicher, den Speicher eines Spiels auf der Karte zu behalten ([die Änderung](https://pixelcluster.dev/VRAM-Mgmt-fixed/)).

Jedes Programm, was es gewinnt und wie es belegt wurde: [Programme](#programs-the-edition-changes-for-stereo-3d-and-deep-colour).

<a id="seen-in-3d"></a>
### In 3D gesehen

Die Bilder auf dieser Seite sind Bildschirmfotos, aufgenommen mit dem Spectacle der Edition, das beide Augen bewahrt.
Eine Rot-Cyan-Brille zeigt sie hier in 3D; die MPO-Dateien öffnen sich in 3D in den Fotoprogrammen der Edition, auf jeder registrierten Ausgabe. Alle zusammen, jeweils mit Rot-Cyan-Fassung und direktem MPO-Download: [die Galerie der Bildschirmfotos](screenshots/README.md). Daniels eigene 3D-Fotos von einem LG-Optimus-3D-Telefon aus den Jahren 2014 bis 2016, mit den Originalen: [die Fotogalerie](photos/README.md).

- **Stereo-Desktop, durchscheinend** ([MPO](https://raw.githubusercontent.com/Sparky-OS/sparky-stereo-os/main/docs/screenshots/translucent-stereo-desktop.mpo)), auf dem 3D-Fernseher, 15. Oktober 2026. Die Fenster sind aus Glas, sodass der Stapel dahinter durchscheint. Zwischen den Augen gemessen: Dolphin, das aktive Fenster, 0 px, und sein Einstellungsmenü +5 px (vorn, an der vom Benutzer gewählten Grenze für das Hervortreten); die lange Liste der Farbschemata 0 px, weil sie den oberen Bildschirmrand berührt und ein hervortretendes Element, das den Rand berührt, auf der Bildschirmebene bleibt; Thunderbird dahinter -3 px; das Systemüberwachungs-Widget und das Hintergrundbild -10 px; die Leiste 0 px. Die beiden E-Mail-Adressen sind in beiden Augen unkenntlich gemacht.
- **Stereo-Desktop, ein Menü über einem Menü** ([MPO](screenshots/stereo-desktop-dialogs.mpo)), auf einem 3D-Fernseher im Frame-Packing-Modus, 13. Oktober 2026. Zwischen den Augen gemessen: das aktive Marble-Fenster 0 px, sein Einstellungsmenü +2 px und das Untermenü Seitenleisten +4 px, die vier Fenster dahinter -3, -5, -8 und -10 px, die Widgets und das Hintergrundbild -10 px; im Fenster Marbles eigenes 3D: die Beschriftungen der Erde +12 px, die der Sterne -13 px. Die Nachrichten im Diolinux-Chat dahinter sind unkenntlich gemacht.
- **DOOM (2016) in einem gewöhnlichen Fenster** ([MPO](screenshots/doom-2016-in-a-window.mpo)), basierend auf [KHARVOX](https://github.com/CactusVRStudios/KHARVOX), dem VR-Konversions-Mod für DOOM (2016) von CactusVRStudios (MIT): Das Spiel hat Tiefe, während die Leiste und der Fensterrahmen in beiden Augen flach bleiben. Zwischen den Augen gemessen: der nächste Felsen 23 px auseinander, die fernen Berge 1 px, die Leiste 0 px.
- **Slay the Tire, ein Spiel mit eigenem 3D-Modus** ([MPO](screenshots/slay-the-tire-battle.mpo)), von [Save Point LLC](https://store.steampowered.com/app/5379690/Slay_the_Tire/?utm_source=web-github-com&utm_medium=press&utm_campaign=launch_2026), auf einem 3D-Fernseher im Frame-Packing-Modus, 24. November 2026. Ein Windows-Spiel über Proton: Sein Full-SBS-Modus zeichnet ein volles Bild mit 1920x1080 für jedes Auge, und der Desktop übergibt das Paar an den Fernseher. Zwischen den Augen bei 40 % Spieltiefe gemessen: die Karten und die eigenen Bedienfelder des Spiels 0 px, der Fahrer vorn bis zu +6 px, die Bäume am fernen Ufer -20 px. Aus dem Spielfenster aufgenommen.
- **Marbles Globus** ([MPO](screenshots/marble-globe.mpo)): die Erde vor dem Bildschirm (+11 px) und die Sterne dahinter (-12 px), die Seitenleiste flach. Diese Aufnahme entstand vor seither erfolgten Korrekturen; das Bild mit Menü über Menü zeigt Marble heute.
- **Stereo-Desktop, ein Pop-up** ([MPO](screenshots/stereo-desktop.mpo)), am selben Tag. Zwischen den Augen gemessen: die Leiste 0 px (auf der Bildschirmebene), das Lautstärke-Pop-up +4 px (davor), die drei Fenster dahinter -3, -7 und -10 px und das Systemüberwachungs-Widget -10 px, ganz hinten beim Hintergrundbild.

<a id="depth-on-the-desktop"></a>
<a id="the-stereo-desktop-new-frontiers-for-theme-design"></a>
## Der Stereo-Desktop: Neuland für das Theme-Design

**Auf dem Stereo-Desktop entscheidet ein Theme, was hervortritt und was zurücktritt, nicht nur, wie Dinge aussehen.**
Jahrzehntelang haben Schatten, Kanten und erhabene Schaltflächen das nur vorgetäuscht; auf dem Stereo-Desktop ist es echt und behutsam: einige Pixel, innerhalb der Grenzen, die Sie wählen (Systemeinstellungen, „3D-Tiefe“).

- **Was Sie benutzen, tritt hervor:** Menüs, Kurzinfos, Benachrichtigungen und Dialoge kommen auf Sie zu, und das Fenster, in dem Sie arbeiten, bleibt auf der Bildschirmebene. *Umgesetzt und am 13. Oktober 2026 auf einem 3D-Fernseher gesehen ([das Bild ganz oben](#seen-in-3d)).*
- **Der Rest tritt zurück:** Die Fenster dahinter weichen eines nach dem anderen zurück, wie Blätter in einem Stapel, und das Hintergrundbild liegt am tiefsten. *Umgesetzt.*
- **Kleine Dinge behalten ihren Platz:** Der Mauszeiger nimmt die Ebene dessen an, worüber er steht, ein Schatten liegt auf dem, worauf er fällt, und ein angeheftetes Fenster, wie eine Webcam über Ihren Folien, tritt weiterhin über alles hervor. *Umgesetzt.*
- **Hintergrundbilder in 3D:** Ein 3D-Foto als Hintergrund behält sein eigenes Hervortreten und Zurücktreten, weit hinter allen Fenstern. *Umgesetzt.* 3D-Videohintergründe folgen als Nächstes, mit Jeromy Streets' Video-Hintergrundbild. *Kommt.*
- **Bildschirmschoner in 3D:** Das klassische Sternenfeld und die Stereo-Schoner, in echtem 3D. *Umgesetzt.*
- **Bilder und Symbole in 3D:** 3D-Fotos erscheinen in 3D in den Vorschauen von Dolphin und in den Bildbetrachtern. *Umgesetzt.* Symbole, die paarweise gezeichnet sind, eines für jedes Auge, gehören zu Stereo Oxygen, dem eigenen Erscheinungsbild der Edition. *Kommt.*
- **Effekte, die wirklich hervortreten und zurücktreten:** Ein sich schließendes Fenster kann in Stücken auf Sie zufliegen oder hinter den Bildschirm abtauchen und auf einem Boden abprallen. *In unserem KWin-Zweig umgesetzt, kommt im nächsten Paket.* Fensterwechsler, die sich in 3D auffächern, und der Arbeitsflächen-Würfel in echtem 3D. *Kommt.*
- **3D vom Moment des Einschaltens an:** Der Startbildschirm und der Anmeldebildschirm folgen dem 3D-Modus, den Sie für Ihren Hauptbildschirm gespeichert haben. *Umgesetzt.*

**Und es bleibt ein normaler 2D-Desktop.**
Auf einem gewöhnlichen Bildschirm ändert sich nichts: dasselbe Theme, dasselbe Layout, dieselben Effekte, einmal gezeichnet.
3D erscheint nur dort, wo ein Bildschirm es zeigen kann, oder durch eine Rot-Cyan-Brille, und ein für 3D gestaltetes Theme ist zugleich ein vollständiges 2D-Theme.

<a id="the-desktop-cube-what-one-format-makes-possible"></a>Die Einzelheiten: [Tiefe auf dem Desktop](depth-on-the-desktop.md) und [Für Theme-Designer und alle, die ihren Desktop anpassen](for-theme-designers.md); Ideen, Skizzen und 3D-Entwürfe sind willkommen im [Theme-Issue](https://github.com/Sparky-OS/sparky-stereo-os/issues/78).

<a id="for-developers"></a>
## Für Entwickler

**Machen Sie ein Programm einmal 3D-fähig: Übergeben Sie dem Desktop beide Augen, und er kümmert sich um jeden Bildschirm.**
Sie können die Arbeit auf dem Bildschirm schreiben und prüfen, den Sie schon haben.
- [3D und XR auf einem gewöhnlichen Monitor entwickeln](develop-3d-on-an-ordinary-monitor.md): Hier beginnen.
- [Ihre 3D-Szene in Stereo, aus einer Webseite](web-3d-in-stereo.md): three.js, WebGL und WebXR, von der Rot-Cyan-Brille in jedem Browser bis zu jedem 3D-Bildschirm.
- [Hausformate](house-formats.md) und [Stereo-Arbeitsteilung](stereo-labor-division.md): die Regeln, gebunden an die Spezifikationen.
- [Stereo ohne 3D-Fernseher testen](test-stereo-without-a-3d-tv.md) und [Eine virtuelle Maschine mit einem 3D-Display](stereo-vm.md): 3D-Ausgabe auf einem virtuellen Display oder in einer virtuellen Maschine testen; ein fertiges Root-Dateisystem mit Stereo KWin liegt auf [unserem Repository-Server](https://repo.sparkyos.org/bench/kwin-root/).
- [Skills](../skills/README.md): Anleitungen für Menschen und KI-Assistenten, die an der Edition arbeiten.

<a id="how-it-works"></a>
## So funktioniert es

<a id="why-one-format-full-side-by-side-at-any-resolution"></a>**Programme beschreiben jedes Bild; der Desktop passt es an jeden Bildschirm an.** Für Stereo reisen beide Ansichten gemeinsam in einem Puffer, vollständig nebeneinander (Full Side by Side). Die vorgeschlagene HDR-Erweiterung bewahrt die Farbbeschreibung und die Rekonstruktionsdaten des Bildes über dieselbe Arbeitsteilung.

**Der Stereo-Vertrag in drei Zeilen.**
- **Stereo KWin** (der Compositor von KDE Plasma, mit unseren Stereo-Änderungen) spricht vollständig nebeneinander (Full Side by Side), bei beliebiger Auflösung.
- **Programme** dekodieren oder erzeugen Stereo in jedem beliebigen Standard und liefern vollständig nebeneinander (Full Side by Side), bei beliebiger Auflösung, an Stereo KWin.
- **Ausgaben** (die Filter von Stereo KWin am Ende, einer pro Bildschirmart) wandeln das in das um, was der jeweilige Bildschirm braucht.

Warum vollständig nebeneinander (Full Side by Side), ein Desktop auf zwei 3D-Fernsehern aus zwei GPUs und wie sich dasselbe Prinzip auf HDR ausdehnt: [So funktioniert es](how-it-works.md). Die [HDR-Deklaration](stereo-hdr-content.md) ist ein Entwurf, der auf Umsetzung und formatübergreifende Gerätetests wartet; die HDR-Austauschdarstellung bleibt eine noch zu prüfende Ingenieursentscheidung. Bestehende Stereo- und Farbtiefentests prüfen diesen HDR-Pfad nicht.

<a id="stereo-in-the-open-stack-not-in-one-product"></a>
## Stereo im offenen Stack, nicht in einem einzelnen Produkt

Anderswo ist Stereo an ein einzelnes Produkt gebunden: an ein Headset, den Injector eines Herstellers, den Kernel eines Herstellers.
Hier ist es eine Eigenschaft der offenen Schichten (KDE, der Kernel, die Dateiformate), sodass es den Bildschirm erreicht, den Sie schon besitzen: [Stereo im offenen Stack](open-stack.md).

<a id="programs-the-edition-changes-for-stereo-3d-and-deep-colour"></a>
## Programme, die die Edition für Stereo-3D und hohe Farbtiefe ändert

Was 3D jedem Programm bringt, von Filmen und Fotos bis zu Globen und Molekülen: [Programme](programs.md).
Wie jedes einzelne geändert und belegt wurde, nach Bereichen (Anzeigepfad, Video, Wissenschaft und Technik, Bilder, Simulatoren, System und was noch nicht fertig ist): [Programme im Detail](programs-in-detail.md).

<a id="our-branches-on-kdes-gitlab"></a>
## Unsere Zweige in KDEs GitLab

Jede KDE-Änderung ist ein Zweig unseres Forks auf [invent.kde.org](https://invent.kde.org/danielcamposramos), getestet von KDEs eigener CI, bevor sie dem Hauptprojekt vorgeschlagen wird: [die Zweige und ihre CI-Ergebnisse](kde-branches.md).

<a id="merged-outside-sparky-stereo"></a>
## Außerhalb von Sparky Stereo übernommen

**26. Oktober 2026: Die IANA hat die Matroska-Werte StereoMode 15 bis 20 zugewiesen** für gepackte Bild-und-Tiefe-Anordnungen, nachdem sie am 20. Oktober die Track Plane Types 3 bis 5 für getrennte Tiefenspuren für linkes Auge, rechtes Auge und Hintergrund zugewiesen hatte.
Beide Registrierungen verweisen auf unsere stereo-layer-Spezifikation.
[Aktuelles Register](https://www.iana.org/assignments/matroska) und [Register-Meilenstein und Übernahmen in Hauptprojekte](upstream-merges.md#registered-identifiers).

Wo ein Programm Stereo oder hohe Farbtiefe auf dem Weg zum Bildschirm zerstört, geht die Korrektur an das eigene Projekt dieses Programms.
Projekte wie HandBrake, mpv, Qt Multimedia und PeerTube haben Korrekturen aus unserer Arbeit übernommen; jede einzelne, mit dem Betreuer, der sie übernommen hat, und was noch in Prüfung ist, steht unter [Außerhalb von Sparky Stereo übernommen](upstream-merges.md).
Jeder Baustein wird funktionsfähig gezeigt, bevor er als fertig gilt, mit den Messzahlen und einem Bild als Anaglyphe und MPO: [Nachweise](proofs/README.md).
Was Menschen, die mit Stereo arbeiten, öffentlich darüber gesagt haben, mit Links: [Was andere gesagt haben](what-people-said.md).

<a id="documents"></a>
## Dokumente

[Die Formel von der VR-Engine zum 3D-Display](formula.md), [die ersten KWin-Läufe auf echten Fernsehern](first-runs/kwin-2026-10-01/README.md) und [die Folien des W3C-Vortrags](talks/2026-10-13-w3c-me-ig.md) vom 13. Oktober 2026; jede Seite liegt in [docs](./).
[Das Glossar](glossary.md): jeder Name, den die Edition von der Datei bis zum Bildschirm trägt, jeweils mit seiner Bedeutung hier, der Seite, die ihn festlegt, und seinem Namen in jedem Format und jeder Schnittstelle, die ihn ebenfalls kennt.

<a id="tools"></a>
## Werkzeuge

[vkms-stereo-bench](../tools/vkms-stereo-bench/README.md) prüft 3D-Modi auf einem virtuellen Display, und [hibernate-bench](../tools/hibernate-bench/README.md) prüft den Ruhezustand mit Secure Boot, beide in einer virtuellen Maschine.

<a id="the-base-three-open-lists"></a>
## Die Grundlage: drei offene Listen

Die Recherche hinter dieser Edition ist öffentlich, in drei kuratierten Listen, die jeder kopieren darf (CC0): [awesome-stereoscopy](https://github.com/danielcamposramos/awesome-stereoscopy) für Stereo-3D, [awesome-linux-hdr](https://github.com/danielcamposramos/awesome-linux-hdr) für HDR und hohe Farbtiefe sowie [awesome-vr](https://github.com/danielcamposramos/awesome-vr) für virtuelle Realität.

<a id="credit"></a>
## Mitwirkende und Dank

Sparky Stereo OS, Daniel Ramos' (Capitain Jack) Edition von SparkyLinux (von Paweł "pavroo" Pijanowski).

**Paketbetreuer**, jeder mit vollen Rechten an seinem eigenen Repository unter [Sparky-OS](https://github.com/Sparky-OS):

| | |
| --- | --- |
| <a href="https://github.com/effcol"><img src="https://github.com/effcol.png?size=96" width="72" alt="Eff"></a> | **Eff (effcol)**<br>Betreut [wiz3D](https://github.com/Stereopticon-Org/wiz3D), den universellen stereoskopischen 3D-Wrapper für DirectX, OpenGL, AMD HD3D und NVIDIA 3D Vision auf Basis von iZ3D, für jedes System, sowie dessen Paket hier, [Sparky-OS/wiz3D](https://github.com/Sparky-OS/wiz3D).<br>[![Eff folgen](https://img.shields.io/badge/Follow-effcol-2777AD?style=flat-square&logo=github)](https://github.com/effcol) |
| <a href="https://github.com/halverneus"><img src="https://github.com/halverneus.png?size=96" width="72" alt="Jeromy Streets"></a> | **Jeromy Streets (halverneus)**<br>Erstellte und betreut [org.kde.video](https://github.com/Sparky-OS/org.kde.video), das Video-Hintergrundbild und den Sperrbildschirm für KDE Plasma.<br>[![Jeromy folgen](https://img.shields.io/badge/Follow-halverneus-2777AD?style=flat-square&logo=github)](https://github.com/halverneus) |
| <a href="https://github.com/pedroalbanese"><img src="https://github.com/pedroalbanese.png?size=96" width="72" alt="Pedro F. Albanese"></a> | **Pedro F. Albanese (pedroalbanese)**<br>Betreut [Sparky CA](https://github.com/Sparky-OS/sparky-ca) gemeinsam mit Daniel, das Werkzeug, das Brasiliens ICP-Brasil-Zertifikate installiert und aktuell hält, und schrieb [e521](https://github.com/pedroalbanese/e521), die Bibliothek für die Ed521-Signaturen, die ein ICP-Brasil-Stammzertifikat nutzt.<br>[![Pedro folgen](https://img.shields.io/badge/Follow-pedroalbanese-2777AD?style=flat-square&logo=github)](https://github.com/pedroalbanese) |

**Version:** Sparky Stereo OS 9 "Mashtabba", basierend auf Debian 14 "Forky", ausschließlich KDE Plasma.

Alle, auf deren Arbeit diese Edition aufbaut, mit Namen: [ATTRIBUTIONS.md](../ATTRIBUTIONS.md).

**Besonderer Dank:**
- **David Fattal**, Mitgründer von Leia und Betreuer von DisplayXR, für seine Ermutigung, seine Zeit und seinen Einsatz sowie für das Testen unseres Desktops auf den 3D-Displays, die er baut.
- **Milton Ponson** und **Christoph Dorn**, Daniels Stützen in der W3C-Gruppe PM-KR, jedes Mitglied dieser Gruppe sowie **Dave Raggett**, **Ian Jacobs** und **Chris Needham** vom W3C, die dieser Arbeit dessen Türen geöffnet haben.
- **Tim Berners-Lee** und alle, die das Internet Schicht für Schicht aufgebaut und verschenkt haben.
- Das **Foottroller**-Team dafür, unter Linux die Tür zum Gehen mit den eigenen Füßen in VR geöffnet zu haben.
- **Eric Allard**, der Ingenieur, der Johnny 5 in *Short Circuit* zum Leben erweckte; die Drehbuchautoren des Films, **S. S. Wilson** und **Brent Maddock**; und seine Musik von **El DeBarge**, **Peter Wolf**, **Ina Wolf** und **David Shire**, die beim Bau dieser Edition viele Male lief.

**Zitieren:** [![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.23309024.svg)](https://doi.org/10.5281/zenodo.23309024)

**Einen Stern geben:** [![GitHub stars](https://img.shields.io/github/stars/Sparky-OS/sparky-stereo-os?style=flat-square&logo=github&label=Stars)](https://github.com/Sparky-OS/sparky-stereo-os/stargazers) ⭐ Wenn Sparky Stereo OS für Sie nützlich ist, hilft ein Stern anderen, es zu finden.

**Unterstützen:** [![Sponsor Daniel](https://img.shields.io/badge/Sponsor-danielcamposramos-EA4AAA?style=flat-square&logo=githubsponsors)](https://github.com/sponsors/danielcamposramos) [![Donate to SparkyLinux](https://img.shields.io/badge/Donate-SparkyLinux-2777AD?style=flat-square)](https://sparkylinux.org/donate/) Wer Daniel sponsert, finanziert diese Edition, und eine Spende an SparkyLinux unterstützt Pawełs Distribution, die Basis, auf der sie aufbaut.

<a href="https://sourceforge.net/p/sparkyos/"><picture><source media="(prefers-color-scheme: dark)" srcset="https://sourceforge.net/sflogo.php?type=18&amp;group_id=3189517"><img alt="SparkyOS auf SourceForge" src="https://sourceforge.net/sflogo.php?type=17&amp;group_id=3189517" width="200"></picture></a>

<a id="licence"></a>
## Lizenz

Die Dokumente stehen unter der Lizenz [Creative Commons Namensnennung 4.0 International](https://creativecommons.org/licenses/by/4.0/) (CC BY 4.0): Teilen und bearbeiten Sie sie, mit Nennung von Sparky Stereo OS.

> „Information ist Macht. Aber wie bei jeder Macht gibt es Menschen, die sie für sich behalten wollen.“
> — Aaron Swartz, [*Guerilla Open Access Manifesto*](https://archive.org/details/GuerillaOpenAccessManifesto) (Juli 2008)

Die Skripte unter `docs/first-runs/` und die Werkzeuge unter `tools/` sind Code und stehen unter der GNU General Public License, Version 2 oder neuer (GPL-2.0-or-later); siehe [LICENSE-GPL-2.0](../LICENSE-GPL-2.0).

HDMI®, HDMI® High-Definition Multimedia Interface and the HDMI® Logo are trademarks or registered trademarks of HDMI Licensing Administrator, Inc.
