# Sparky Stereo OS en détail

[English](edition-in-detail.md) · [Português](edition-in-detail.pt-BR.md) · [Polski](edition-in-detail.pl.md) · [Français](edition-in-detail.fr.md) · [Deutsch](edition-in-detail.de.md) · [Español](edition-in-detail.es.md) · [日本語](edition-in-detail.ja.md) · [한국어](edition-in-detail.ko.md) · [简体中文](edition-in-detail.zh-CN.md) · [繁體中文](edition-in-detail.zh-TW.md)

**Pour** les lecteurs qui veulent la vue d'ensemble : chaque section de la page d'accueil en entier, avec ses images, ses mesures, ses crédits et ses liens.
[Retour à la page d'accueil](../README.fr.md)

**Créez et explorez en 3D sur l'écran que vous avez déjà : peinture, retouche de photos et de vidéos, étude de molécules et de globes, puis films et jeux.**
Un téléviseur 3D fonctionne, tout comme n'importe quel écran ordinaire avec de simples lunettes rouge-cyan, et désormais un téléphone Android compatible dans une visionneuse peu coûteuse : un [bureau stéréo utilisable via USB](https://github.com/Sparky-OS/flat-headset/blob/main/docs/usb-desktop-2026-10-19.md), testé sur du matériel plus ancien.
Sparky Stereo OS, l'édition de Daniel Ramos de SparkyLinux (par Paweł « pavroo » Pijanowski), est un système Linux doté d'un nouveau bureau KDE Plasma stéréo.

**Plus léger pour votre machine et pour la planète :** chaque paquet est livré sans les commentaires et les notes que les programmes ne lisent jamais, donc le même travail lit moins sur le disque : moins d'entrées/sorties, moins d'énergie et moins d'usure.
[Mesuré](lean-code-packages.md#why-it-matters) : lire les en-têtes C++ demande 2 à 4 % de travail en moins que sous Debian, sans rien perdre.

**Lisez l'architecture :** [guide illustré et carte du dépôt](architectural-synthesis.md), avec une [infographie pleine grandeur et sa version texte](architecture-infographic.md), adaptée et vérifiée à partir des recherches Gemini / NotebookLM de Daniel.

<a href="#seen-in-3d"><img src="screenshots/translucent-stereo-desktop-anaglyph.jpg" width="99%" alt="Le bureau stéréo en 3D avec des fenêtres translucides : le menu Réglages de Dolphin et sa liste de jeux de couleurs en avant, les fenêtres vitrines derrière en gradation, le moniteur système et le fond d'écran au plus profond (anaglyphe rouge-cyan)"></a>

**Bureau stéréo :** le bureau lui-même a de la profondeur.
Ce que vous utilisez se trouve à l'écran et ses menus viennent vers vous, comme le menu et le sous-menu de Marble ici, tandis que les fenêtres derrière reculent les unes après les autres, comme des papiers dans une pile, avec le fond d'écran au plus profond.
Un programme 3D garde sa propre profondeur dans sa fenêtre, comme le globe de Marble.
Quelques pixels chacun, dans les limites que vous choisissez.

<a href="#seen-in-3d"><img src="screenshots/doom-2016-in-a-window-anaglyph.jpg" width="32%" alt="DOOM (2016) dans une fenêtre, en 3D, avec le panneau Plasma plat en dessous (anaglyphe rouge-cyan)"></a> <a href="#seen-in-3d"><img src="screenshots/marble-globe-anaglyph.jpg" width="32%" alt="Le globe de Marble devant les étoiles, en 3D (anaglyphe rouge-cyan)"></a> <a href="#seen-in-3d"><img src="screenshots/stereo-desktop-anaglyph.jpg" width="32%" alt="Le bureau stéréo en 3D : le panneau à l'écran, un pop-up du son en avant, et les fenêtres derrière en gradation (anaglyphe rouge-cyan)"></a>

*Des lunettes rouge-cyan les montrent en 3D ([plus](#seen-in-3d)).*

**En cours de développement :** l'[APK de développement de Flat Headset et les instructions de mise à jour du PC correspondantes](https://github.com/Sparky-OS/flat-headset/tree/main/apk) sont disponibles, et une ISO de développement pour les testeurs démarre désormais sur les PC récents avec Secure Boot activé, sur les anciens PC à BIOS et sur les machines UEFI 32 bits ; l'ISO finale de l'édition stéréo est encore en préparation ([où cela va](#where-it-is-going)).

- **[Créer](#create) :** peindre en 3D et en couleurs profondes (16 bits par couleur au lieu de 8), et retoucher des photos et des vidéos 3D.
- **[Science et ingénierie](#science-and-engineering) :** le globe de Marble, les tracés de KAlgebra et les molécules de Kalzium en 3D ; les modèles 3D et les circuits imprimés sont en cours.
- **[Regarder et jouer](#watch-and-play) :** des films, des photos et des jeux 3D, dans une fenêtre ou en plein écran.
- **[Développer](#for-developers) :** rendez votre programme 3D une seule fois ; le bureau l'adapte à chaque écran.
- **[Une autre distribution ?](other-distributions.md)** Pourquoi nous n'empaqueterons pas pour elle, et comment ses mainteneurs peuvent adopter nos corrections.

**Prochaine étape : parlez-nous de votre matériel 3D** et soyez informé au premier signal.
<br>Inscrivez-vous dans votre langue : [🇨🇦](https://github.com/Sparky-OS/sparky-stereo-os/issues/26) [🇧🇷](https://github.com/Sparky-OS/sparky-stereo-os/issues/25) [🇵🇱](https://github.com/Sparky-OS/sparky-stereo-os/issues/27) [🇫🇷](https://github.com/Sparky-OS/sparky-stereo-os/issues/80) [🇩🇪](https://github.com/Sparky-OS/sparky-stereo-os/issues/153) [🇲🇽](https://github.com/Sparky-OS/sparky-stereo-os/issues/351) [🇯🇵](https://github.com/Sparky-OS/sparky-stereo-os/issues/81) [🇰🇷](https://github.com/Sparky-OS/sparky-stereo-os/issues/83) [🇨🇳](https://github.com/Sparky-OS/sparky-stereo-os/issues/84) [🇭🇰](https://github.com/Sparky-OS/sparky-stereo-os/issues/85)

<a id="vr-is-also-a-stereo-monitor"></a>
### La VR est aussi un écran stéréo

**Votre casque VR prend-il la poussière dans un placard ?**
Sparky Stereo OS le retransforme en écran 3D : jouez à des jeux 3D, regardez des films en 3D, éditez du contenu 3D, écrivez vos courriels et codez sur tout le bureau en 3D, et jouez aux jeux PCVR via SteamVR là où votre casque fonctionne sous Linux.
Un téléphone Android compatible dans une visionneuse économique fonctionne déjà aujourd'hui ; les casques autonomes comme le Quest sont les prochains, pas encore testés.

La plupart des casques sont une paire de petits écrans, un pour chaque œil, et les autres coupent un écran en deux, comme le fait un téléviseur 3D ; ainsi ce bureau unique sert aux deux.
- **L'écran 3D déjà dans votre poche :** une visionneuse économique de type Cardboard transforme un téléphone Android compatible en écran pour le bureau stéréo, en couleurs pleines, avec une vue séparée pour chaque œil. Le 19 octobre, Daniel a jugé utilisable l'installation par USB "demi-haut et demi-bas" sur un Redmi Note 7 et un ordinateur portable A10 de 2016 : le bureau fonctionne et la souris réagit. La vidéo est nettement améliorée, mais encore un peu hachée ; le premier essai Wi-Fi domestique est plus proche de l'USB, tandis que le Wi-Fi direct connaît des interruptions plus longues. La pleine résolution et davantage d'appareils restent à tester ([mesures et limites](https://github.com/Sparky-OS/flat-headset/blob/main/docs/usb-desktop-2026-10-19.md)). Le PC fait le dessin, ce qui donne une seconde vie à un téléphone plus ancien. L'[APK de développement, la source et les instructions de mise à jour du PC correspondantes](https://github.com/Sparky-OS/flat-headset/tree/main/apk) sont disponibles ensemble ; mettez d'abord à jour la clé USB de développement ou le PC installé. La visionneuse Android reste une version de test. Photos de [le premier test](https://github.com/Sparky-OS/flat-headset#the-first-test-12-october-2026) et [le bureau sur le téléphone](https://github.com/Sparky-OS/flat-headset#the-desktop-on-the-phone-14-october-2026).
- **Films en VR :** Bino joue les films à 360° et 180°, plats ou en 3D, sur n'importe quel écran 3D, et la souris fait tourner la vue.
- **Jeux en VR :** Half-Life 2 et DOOM (2016) atteignent un écran 3D via leurs modes VR.

<a id="who-builds-it"></a>
## Qui le construit

Daniel, depuis une favela de Brasília, avec pour l'instant trois contributeurs humains : Jeromy Streets, dont le fond d'écran vidéo pour Plasma ([org.kde.video](https://github.com/Sparky-OS/org.kde.video)) vit maintenant chez Sparky-OS avec lui comme mainteneur, et Eff (effcol), qui entretient vivant le code d'iZ3D sous le nom de [wiz3D](https://github.com/Sparky-OS/wiz3D) et qui le maintient ici, et Pedro F. Albanese (pedroalbanese), auteur de la bibliothèque de signatures Ed521 sur laquelle repose [Sparky CA](https://github.com/Sparky-OS/sparky-ca), qui maintient Sparky CA ici avec Daniel.
La stéréo sur Linux a attendu des années des bénévoles : les tentatives précédentes se sont bloquées parce que les relecteurs n'avaient pas d'écran 3D, et le travail touche le noyau, Mesa, KWin, FFmpeg, les lecteurs et les normes web.
Aucun autre développeur ne s'est présenté pour la porter, donc les autres partenaires présents ici sont IA, dirigés et vérifiés par Daniel et nommés dans [la traçabilité IA](ai-provenance.md).
Si vous préférez voir cela construit par des mains humaines, vous êtes plus que bienvenu : chaque fork est public, et chaque tâche est ouverte.
Tout est construit et testé sur deux machines ordinaires, un PC familial et un ordinateur portable de 2016 : [le matériel](hardware.md).
Sur ce portable, chaque cas du bureau tient 24 images par seconde en 2D et en 3D : [ce que la stéréo coûte à KWin, mesuré](measurements/kwin-stereo-cost-a10-2026-10-23.md) (en anglais).

<a id="where-it-is-going"></a>
## Où cela va

L'édition est la preuve fonctionnelle, et ce qu'elle découvre retourne aux normes ouvertes.
Daniel préside le [Groupe communautaire Procedural Memory Knowledge Representation (PM-KR) du W3C](https://www.w3.org/community/pm-kr/) avec Milton Ponson.
Notre rapport [La 3D stéréo sur Linux et le Web](https://www.w3.org/publications/spec-generator/?type=respec&url=https://raw.githubusercontent.com/w3c-cg/pm-kr/main/reports/source/stereo-3d-adoption-report.html) est là comme une proposition individuelle, entrée de discussion pour le groupe : quelles spécifications établies portent déjà la 3D, ce que Linux et le web n'ont jamais adopté, et ce qu'un navigateur devrait avoir.
C'est aussi le sujet de notre exposé dans l'Interest Group Médias et Divertissement du W3C le 13 octobre 2026 ([les diapositives](talks/2026-10-13-w3c-me-ig.md)).
Lors du TPAC 2026 du W3C, Daniel a apporté une contribution écrite à sept sessions parallèles ([le rapport](https://github.com/w3c-cg/pm-kr/blob/main/talks/2026-10-30-tpac-2026-report/README.md)) ; le suivi de la session Web of Worlds a cité sa [contribution pour cette session](https://github.com/w3c-cg/pm-kr/blob/main/talks/2026-10-30-tpac-web-of-worlds/README.md) comme une « in-depth analysis », et la prochaine étape de la session est un atelier du W3C, du Metaverse Standards Forum et de Khronos.
Après le TPAC, notre second rapport, [Stereo 3D after TPAC 2026: Closed Stacks Retreated, Open Standards Stayed](https://www.w3.org/publications/spec-generator/?type=respec&url=https://raw.githubusercontent.com/w3c-cg/pm-kr/main/reports/source/stereo-3d-closed-stacks-open-standards.html), mesure les marchés des casques et des téléviseurs 3D, montre au cas par cas pourquoi les piles fermées ont reculé tandis que les normes ouvertes sont restées, et énumère ce que nous avons ouvert depuis ; c'est le rapport individuel de Daniel, pas un rapport du groupe.
L'inscription au groupe est gratuite avec un compte W3C, et l'aide est bienvenue : testez sur votre écran, relisez le rapport, ou apportez votre cas d'usage.

<a id="create"></a>
## Créer

**Peindre, retoucher des photos et des vidéos en 3D, et peindre en couleurs profondes : 16 bits par couleur au lieu de 8.**

**En développement : les applications Craft en 3D.**
Les applications Craft d'[ArtCraft](https://github.com/storytold/artcraft) (storytold) sont la suite créative que nous apportons à la 3D : une famille de programmes, de la retouche photo et du montage vidéo à la CAO, à l'animation 2D, au dessin vectoriel, à la peinture de textures et aux matériaux, écrite en Rust sous licence MIT ou Apache-2.0.
PhotoCraft et FilmCraft sont publiés avec la 3D ; nous adaptons ce travail, et celui de LightCraft, à leurs versions actuelles, et nous planifions les autres applications.

- **Peinture :** Krita peint sur une toile 16 bits, et sur une toile 3D avec 16 bits dans chaque œil.
- **Photos :** digiKam et Showfoto montrent des photos 3D dans l'album, la table lumineuse, le diaporama et l'éditeur ; KolourPaint retouche une image 3D et l'enregistre avec sa marque 3D.
- **Vidéo :** dans Kdenlive un clip connaît sa mise en page 3D, les moniteurs peuvent l'afficher en 3D, et le rendu garde la marque 3D.
- <a id="stories"></a>**Tours interactifs :** [StorySplat](https://storysplat.com) ("Transformez vos scans 3D en visites interactives") construit des visites à l'intérieur de scans 3D de lieux réels, directement dans le navigateur, et sa vue 3D les montre en 3D sur toute sortie enregistrée, d'abord testée côte à côte sur un téléviseur Sony 3D.
- **Prévu, plus tard :** [Plasma Studio](https://invent.kde.org/niccolove/plasma-studio), l'application KDE de Niccolò Venerandi pour la vidéo, l'audio, les photos, le dessin vectoriel et la 3D réunis. Ses scènes 3D auraient une vue par œil, et son dessin vectoriel gagnerait de la profondeur grâce à [SVGStereo](https://github.com/Sparky-OS/svgstereo), notre marque 3D pour les dessins SVG ; [notre fork](https://invent.kde.org/danielcamposramos/plasma-studio) est conservé pour cette étude.

<a id="scan"></a>
**Scanner un objet ou un lieu pour en faire un modèle 3D.**
Vous filmez autour d'un objet ou en traversant un lieu, avec un téléphone par exemple, et le programme transforme cette vidéo en un modèle 3D dans lequel on peut se déplacer, sur votre propre ordinateur.
Le programme est [Spirula Studio](https://github.com/harry7557558/spirula-studio), de Harry (J.X.) C., sous licence GPLv3 ; le modèle qu'il produit s'appelle un « 3D Gaussian splat », et il peut aussi en tirer un maillage texturé.
L'édition montre le modèle en 3D, avec une vue par œil, sur chaque écran qu'elle prend en charge ; ce travail se trouve dans [notre fork](https://github.com/Sparky-OS/spirula-studio).
Une fois le scan obtenu, [StorySplat](#stories) peut en raconter l'histoire : il construit des visites à partir de scans 3D de ce type et les montre en 3D.

Chaque programme en détail : [Programmes](#programs-the-edition-changes-for-stereo-3d-and-deep-colour).

<a id="for-theme-designers-and-customizers"></a>
### Pour les concepteurs et les personnalisateurs de thèmes

**Sur ce bureau, un thème décide de ce qui ressort et de ce qui plonge :** [de nouvelles frontières pour la conception des thèmes](#depth-on-the-desktop).

<a id="science-and-engineering"></a>
## Science et ingénierie

**Étudier et concevoir en 3D : un globe, des tracés et des molécules fonctionnent en 3D dès aujourd'hui, et les modèles 3D et les circuits imprimés sont en cours.**
- **Apprentissage et science :** le globe de Marble, les tracés de KAlgebra, les molécules de Kalzium et le cube de Kubrick, en 3D par défaut sur un bureau 3D.
- **Modèles 3D et circuits imprimés :** des aperçus 3D dans OpenSCAD, KiCad et F3D sont en cours.
- **Scan 3D :** transformer une vidéo d'une pièce, d'un site ou d'un spécimen en modèle 3D, avec Spirula Studio ([Scan](#scan)).
- **Du bureau au client, en couleurs pleines :** le même modèle en profondeur sur un écran 3D sans lunettes au bureau de l'ingénieur (avec [DisplayXR](https://displayxr.org), en cours), sur un téléviseur 3D ou un projecteur pour une équipe ou une formation, et sur le téléphone de chaque employé et client dans une visionneuse de type Cardboard ([Flat Headset](https://github.com/Sparky-OS/flat-headset)). C'est ouvert de bout en bout, donc personne n'est captif d'un seul fabricant d'écrans.

Chaque programme en détail : [Programmes](#programs-the-edition-changes-for-stereo-3d-and-deep-colour).

<a id="watch-and-play"></a>
## Regarder et jouer

**Des films, des photos et des jeux 3D s'affichent en 3D dans leur propre fenêtre ou plein écran, et le reste du bureau reste tel quel.**
- **Écrans :** un téléviseur 3D, un moniteur ou un projecteur, y compris les ensembles [HDMI®](https://www.hdmi.org/resource/brand) 3D de 2010 à 2013, ou n'importe quel écran ordinaire avec des lunettes rouge-cyan ; chaque écran peut afficher un genre de 3D différent en même temps, et les écrans 3D sans lunettes sont en cours avec l'équipe DisplayXR.
- **Films :** les vidéos 3D se lisent en 3D dans Haruna, VLC, mpv, Bino, PlasmaTube et d'autres.
- **Photos :** Gwenview, digiKam et KolourPaint montrent des photos 3D (MPO, JPS et PNG stéréo) en 3D.
- **Jeux :** DOOM (2016) dans une fenêtre et Half-Life 2, tous deux via un mode VR ([la formule](formula.md)) ; [Slay the Tire](https://store.steampowered.com/app/5379690/Slay_the_Tire/?utm_source=web-github-com&utm_medium=press&utm_campaign=launch_2026), un jeu Windows, via son propre mode 3D côte à côte.
- **Un noyau réglé pour jouer :** l'édition utilise Linux 7.3 avec nos correctifs stéréo. Son nouvel ordonnanceur a fait passer la fréquence d'images la plus basse d'un jeu de 4 à 29 i/s sur un processeur ancien, dans le propre test de son auteur ([les chiffres](https://lore.kernel.org/all/20260511113104.563854162@infradead.org/)), et il permet aux cartes AMD dotées de peu de mémoire vidéo de garder la mémoire d'un jeu sur la carte ([la modification](https://pixelcluster.dev/VRAM-Mgmt-fixed/)).

Chaque programme, ce qu'il gagne et sa preuve : [Programmes](#programs-the-edition-changes-for-stereo-3d-and-deep-colour).

<a id="seen-in-3d"></a>
### Vus en 3D

Les images de cette page sont des captures d'écran faites avec le Spectacle de l'édition, qui conserve chacun des deux yeux.
Des lunettes rouge-cyan les montrent en 3D ici ; les fichiers MPO s'ouvrent en 3D dans les programmes de photos de l'édition, sur toute sortie enregistrée. Le tout, avec sa version rouge-cyan et un téléchargement MPO direct : [la galerie de captures](screenshots/README.md). Les propres photos 3D de Daniel prises avec un téléphone LG Optimus 3D, 2014 à 2016, avec les originaux : [la galerie de photos](photos/README.md).

- **Bureau stéréo, translucide** ([MPO](https://raw.githubusercontent.com/Sparky-OS/sparky-stereo-os/main/docs/screenshots/translucent-stereo-desktop.mpo)), sur le téléviseur 3D, 15 octobre 2026. Les fenêtres sont vitrées, donc la pile se voit à travers. Mesuré entre les yeux : Dolphin, la fenêtre au premier plan, 0 px, et son menu Réglages +5 px (devant, à la limite d'avancée choisie par l'utilisateur) ; la longue liste de jeux de couleurs 0 px, parce qu'elle touche le haut de l'écran et que ce qui s'avance et touche le bord reste à l'écran ; Thunderbird derrière -3 px ; le widget du moniteur système et le fond d'écran -10 px ; le panneau 0 px. Les deux adresses e-mail sont floutées dans les deux yeux.
- **Bureau stéréo, un menu au-dessus d'un menu** ([MPO](screenshots/stereo-desktop-dialogs.mpo)), sur un téléviseur 3D en frame packing, 13 octobre 2026. Mesuré entre les yeux : la fenêtre Marble au premier plan 0 px, son menu Réglages +2 px et le sous-menu Panneaux +4 px, les quatre fenêtres derrière -3, -5, -8 et -10 px, les widgets et le fond d'écran -10 px ; dans la fenêtre, la 3D propre de Marble : les étiquettes de la Terre +12 px, celles des étoiles -13 px. Les messages du salon Diolinux derrière sont flous.
- **DOOM (2016) dans une fenêtre ordinaire** ([MPO](screenshots/doom-2016-in-a-window.mpo)), à partir de [KHARVOX](https://github.com/CactusVRStudios/KHARVOX), la mod de conversion en VR de DOOM (2016) de CactusVRStudios (MIT) : le jeu a de la profondeur tandis que le panneau et le cadre de la fenêtre restent plats dans les deux yeux. Mesuré entre les yeux : le rocher le plus proche à 23 px, les montagnes lointaines 1 px, le panneau 0 px.
- **Slay the Tire, un jeu avec son propre mode 3D** ([MPO](screenshots/slay-the-tire-battle.mpo)), de [Save Point LLC](https://store.steampowered.com/app/5379690/Slay_the_Tire/?utm_source=web-github-com&utm_medium=press&utm_campaign=launch_2026), sur un téléviseur 3D en frame packing, 24 novembre 2026. Un jeu Windows exécuté via Proton : son mode Full SBS dessine une image complète de 1920x1080 pour chaque œil et le bureau transmet la paire au téléviseur. Mesuré entre les yeux, à la profondeur de 40 % réglée dans le jeu : les cartes et les panneaux du jeu 0 px, le motard au premier plan jusqu'à +6 px, les arbres de la rive lointaine -20 px. Capturé depuis la fenêtre du jeu.
- **Le globe de Marble** ([MPO](screenshots/marble-globe.mpo)) : la Terre devant l'écran (+11 px) et les étoiles derrière (-12 px), le panneau latéral plat. Cette capture date d'avant les corrections apportées depuis ; l'image menu-au-dessus-de-menu montre Marble aujourd'hui.
- **Bureau stéréo, un pop-up** ([MPO](screenshots/stereo-desktop.mpo)), le même jour. Mesuré entre les yeux : le panneau 0 px (à l'écran), le pop-up du son +4 px (en avant), les trois fenêtres derrière -3, -7 et -10 px, et le widget du moniteur système -10 px, au fond avec le fond d'écran.

<a id="depth-on-the-desktop"></a>
<a id="the-stereo-desktop-new-frontiers-for-theme-design"></a>
## Le bureau stéréo : de nouvelles frontières pour la conception des thèmes

**Sur le bureau stéréo, un thème décide de ce qui ressort et de ce qui plonge, et pas seulement de la manière dont les choses sont rendues.**
Depuis des décennies, les ombres, les biseaux et les boutons en relief ne faisaient qu'en avoir l'air ; sur le bureau stéréo c'est réel, et doux : quelques pixels, dans les limites que vous choisissez (Configuration du système, "Profondeur 3D").

- **Ce que vous utilisez ressort :** les menus, les info-bulles, les notifications et les dialogues avancent vers vous, et la fenêtre dans laquelle vous travaillez reste à l'écran. *Construit, et vu sur un téléviseur 3D le 13 octobre 2026 ([l'image en haut](#seen-in-3d)).*
- **Le reste s'enfonce :** les fenêtres derrière reculent les unes après les autres, comme des papiers dans une pile, et le fond d'écran plonge le plus profond. *Construit.*
- **Les petits objets gardent leur place :** le pointeur prend le niveau de ce qui est dessous, une ombre se pose là où elle tombe, et une fenêtre épinglée, comme une webcam au-dessus de vos diapositives, continue de s'avancer au-dessus de tout. *Construit.*
- **Des fonds d'écran en 3D :** une photo 3D en fond d'écran garde son avance et son recul, loin derrière chaque fenêtre. *Construit.* Les fonds d'écran en vidéo 3D arrivent ensuite, avec le fond d'écran vidéo de Jeromy Streets. *À venir.*
- **Des écrans de veille en 3D :** le champ d'étoiles classique et les écrans de veille stéréo, en vraie 3D. *Construit.*
- **Des images et des icônes en 3D :** les photos 3D s'affichent en 3D dans les aperçus de Dolphin et dans les visionneuses d'images. *Construit.* Les icônes dessinées par paire, une pour chaque œil, font partie de Stereo Oxygen, l'apparence propre de l'édition. *À venir.*
- **Des effets qui ressortent et plongent vraiment :** une fenêtre en fermeture peut voler vers vous en morceaux, ou plonger derrière l'écran et rebondir sur un sol. *Construit sur notre branche de KWin, arrivant dans le prochain paquet.* Des sélecteurs de fenêtres en éventail en 3D, et le bureau cube en vraie 3D. *À venir.*
- **La 3D dès l'allumage :** l'écran de démarrage et l'écran de connexion suivent le mode 3D enregistré pour votre écran principal. *Construit.*

**Et c'est toujours un bureau 2D normal.**
Sur un écran ordinaire, rien ne change : le même thème, la même disposition, les mêmes effets, dessinés une seule fois.
La 3D n'apparaît que là où un écran peut l'afficher, ou à travers des lunettes rouge-cyan, et un thème conçu pour la 3D est aussi un thème 2D complet.

<a id="the-desktop-cube-what-one-format-makes-possible"></a>Les détails : [Profondeur sur le bureau](depth-on-the-desktop.md) et [Pour les concepteurs et les personnalisateurs de thèmes](for-theme-designers.md) ; les idées, croquis et maquettes 3D sont bienvenus dans [la demande sur les thèmes](https://github.com/Sparky-OS/sparky-stereo-os/issues/78).

<a id="for-developers"></a>
## Pour les développeurs

**Rendez un programme 3D une seule fois : donnez les deux yeux au bureau, et il s'occupe de chaque écran.**
Vous pouvez écrire et vérifier le travail sur l'écran que vous avez déjà.
- [Développer la 3D et la XR sur un moniteur ordinaire](develop-3d-on-an-ordinary-monitor.md) : commencez ici.
- [Votre scène 3D en stéréo, depuis une page web](web-3d-in-stereo.md) : three.js, WebGL et WebXR, des lunettes rouge et cyan dans n'importe quel navigateur à tous les écrans 3D.
- [Formats maison](house-formats.md) et [Découpage du travail stéréo](stereo-labor-division.md) : les règles, liées aux spécifications.
- [Tester la stéréo sans téléviseur 3D](test-stereo-without-a-3d-tv.md) et [Une machine virtuelle avec un affichage 3D](stereo-vm.md) : tester la sortie 3D sur un affichage virtuel ou dans une machine virtuelle ; un système de fichiers racine prêt avec KWin stéréo est sur [notre serveur de dépôt](https://repo.sparkyos.org/bench/kwin-root/).
- [Compétences](../skills/README.md) : instructions pour les personnes et les assistants IA qui travaillent sur l'édition.

<a id="how-it-works"></a>
## Comment cela fonctionne

<a id="why-one-format-full-side-by-side-at-any-resolution"></a>**Les programmes décrivent chaque image ; le bureau l'adapte à chaque écran.** En stéréo, les deux vues voyagent ensemble dans un seul tampon côte à côte complet. L'extension HDR proposée préserve la description des couleurs de l'image et les informations de reconstruction à travers ce même partage du travail.

**Le contrat stéréo en trois lignes.**
- **KWin stéréo** (le compositeur de KDE Plasma, avec nos modifications stéréo) parle côte à côte complet, à toute résolution.
- **Les programmes** décodent ou génèrent la stéréo selon n'importe quelle norme, et livrent du côte à côte complet, à toute résolution, à KWin stéréo.
- **Les sorties** (les filtres de KWin stéréo à la fin, un par genre d'écran) convertissent cela selon ce dont chaque écran a besoin.

Pourquoi côte à côte complet, un bureau sur deux téléviseurs 3D à partir de deux GPU, et comment ce même principe s'étend à la HDR : [Comment cela fonctionne](how-it-works.md). La [déclaration HDR](stereo-hdr-content.md) est une conception en attente d'implémentation et de tests d'appareils inter-formats ; la représentation d'échange HDR reste un choix d'ingénierie à valider. Les tests de stéréo existants et de couleurs profondes ne valident pas ce chemin HDR.

<a id="stereo-in-the-open-stack-not-in-one-product"></a>
## La stéréo dans la pile ouverte, pas dans un seul produit

Ailleurs, la stéréo est liée à un seul produit : un casque, un injecteur d'un fournisseur, un noyau d'un fournisseur.
Ici, c'est une propriété des couches ouvertes (KDE, le noyau, les formats de fichiers), donc elle atteint l'écran que vous possédez déjà : [La stéréo dans la pile ouverte](open-stack.md).

<a id="programs-the-edition-changes-for-stereo-3d-and-deep-colour"></a>
## Programmes que l'édition modifie pour la 3D stéréo et les couleurs profondes

Ce que la 3D apporte à chaque programme, des films et des photos aux globes et molécules : [Programmes](programs.md).
Comment chaque programme a été modifié et prouvé, par domaine (le chemin d'affichage, la vidéo, la science et l'ingénierie, les images, les simulateurs, le système, et ce qui n'est pas fait) : [Programmes en détail](programs-in-detail.md).

<a id="our-branches-on-kdes-gitlab"></a>
## Nos branches sur le GitLab de KDE

Chaque modification KDE est une branche de notre fork sur [invent.kde.org](https://invent.kde.org/danielcamposramos), testée par la CI de KDE avant d'être proposée en amont : [les branches et leurs résultats de CI](kde-branches.md).

<a id="merged-outside-sparky-stereo"></a>
## Contributions fusionnées hors de Sparky Stereo

**26 octobre 2026 : l’IANA a attribué les valeurs StereoMode 15 à 20 de Matroska** aux images regroupant une vue et sa profondeur, après l’attribution des types de plans 3 à 5 le 20 octobre aux pistes de profondeur séparées de l’œil gauche, de l’œil droit et de l’arrière-plan.
Les deux enregistrements citent notre spécification stereo-layer.
[Registre actuel](https://www.iana.org/assignments/matroska) et [jalon d’enregistrement et fusions amont](upstream-merges.md#registered-identifiers).

Là où un programme casse la stéréo ou les couleurs profondes en chemin vers l'écran, la correction va au projet du programme lui-même.
Des projets comme HandBrake, mpv, Qt Multimedia et PeerTube ont fusionné des corrections issues de notre travail ; chacune, avec le mainteneur qui l'a fusionnée, et ce qui est en revue, est dans [Contributions fusionnées hors de Sparky Stereo](upstream-merges.md).
Chaque morceau est montré en fonctionnement avant d'être appelé terminé, avec les chiffres et une image anaglyphe et MPO : [Preuves](proofs/README.md).
Ce que les personnes qui travaillent avec la stéréo en ont dit, en public et avec des liens : [Ce que les gens ont dit](what-people-said.md).

<a id="documents"></a>
## Documents

[La formule du moteur VR vers écran 3D](formula.md), [les premières exécutions de KWin sur de vrais téléviseurs](first-runs/kwin-2026-10-01/README.md) et [les diapositives de l'exposé du W3C](talks/2026-10-13-w3c-me-ig.md) du 13 octobre 2026 ; chaque page est dans [docs](./).
[Le glossaire](glossary.md) : chaque nom que porte l'édition du fichier à l'écran, avec ce qu'il signifie ici, la page qui le définit et son nom dans chaque format et chaque interface qui le porte aussi.

<a id="tools"></a>
## Outils

[vkms-stereo-bench](../tools/vkms-stereo-bench/README.md) vérifie les modes 3D sur un affichage virtuel, et [hibernate-bench](../tools/hibernate-bench/README.md) vérifie l'hibernation sous Secure Boot, tous deux dans une machine virtuelle.

<a id="the-base-three-open-lists"></a>
## La base : trois listes ouvertes

Les recherches derrière cette édition sont publiques, dans trois listes sélectionnées que chacun peut copier (CC0) : [awesome-stereoscopy](https://github.com/danielcamposramos/awesome-stereoscopy) pour la 3D stéréo, [awesome-linux-hdr](https://github.com/danielcamposramos/awesome-linux-hdr) pour la HDR et les couleurs profondes, et [awesome-vr](https://github.com/danielcamposramos/awesome-vr) pour la réalité virtuelle.

<a id="credit"></a>
## Crédits

Sparky Stereo OS, l'édition de Daniel Ramos (Capitain Jack) de SparkyLinux (par Paweł « pavroo » Pijanowski).

**Mainteneurs de paquets**, chacun avec les pleins droits sur son propre dépôt dans [Sparky-OS](https://github.com/Sparky-OS) :

| | |
| --- | --- |
| <a href="https://github.com/effcol"><img src="https://github.com/effcol.png?size=96" width="72" alt="Eff"></a> | **Eff (effcol)**<br>Entretient [wiz3D](https://github.com/Stereopticon-Org/wiz3D), l'enrobage universel de 3D stéréoscopique pour DirectX, OpenGL, AMD HD3D et NVIDIA 3D Vision, basé sur iZ3D, pour tout système, et son paquet ici, [Sparky-OS/wiz3D](https://github.com/Sparky-OS/wiz3D).<br>[![Suivre Eff](https://img.shields.io/badge/Follow-effcol-2777AD?style=flat-square&logo=github)](https://github.com/effcol) |
| <a href="https://github.com/halverneus"><img src="https://github.com/halverneus.png?size=96" width="72" alt="Jeromy Streets"></a> | **Jeromy Streets (halverneus)**<br>Créé et maintient [org.kde.video](https://github.com/Sparky-OS/org.kde.video), le fond d'écran vidéo et l'écran de verrouillage pour KDE Plasma.<br>[![Suivre Jeromy](https://img.shields.io/badge/Follow-halverneus-2777AD?style=flat-square&logo=github)](https://github.com/halverneus) |
| <a href="https://github.com/pedroalbanese"><img src="https://github.com/pedroalbanese.png?size=96" width="72" alt="Pedro F. Albanese"></a> | **Pedro F. Albanese (pedroalbanese)**<br>Maintient [Sparky CA](https://github.com/Sparky-OS/sparky-ca) avec Daniel, l'outil qui installe les certificats de l'ICP-Brasil et les tient à jour, et a écrit [e521](https://github.com/pedroalbanese/e521), la bibliothèque des signatures Ed521 qu'utilise une racine de l'ICP-Brasil.<br>[![Suivre Pedro](https://img.shields.io/badge/Follow-pedroalbanese-2777AD?style=flat-square&logo=github)](https://github.com/pedroalbanese) |

**Version :** Sparky Stereo OS 9 "Mashtabba", basé sur Debian 14 "Forky", KDE Plasma uniquement.

Tout ce sur quoi s'appuie cette édition, par nom : [ATTRIBUTIONS.md](../ATTRIBUTIONS.md).

**Remerciements particuliers :**
- **David Fattal**, cofondateur de Leia et mainteneur de DisplayXR, pour ses encouragements, son temps et son effort, et pour avoir testé notre bureau sur les écrans 3D qu'il construit.
- **Milton Ponson** et **Christoph Dorn**, les relais de Daniel dans le groupe PM-KR du W3C, chaque membre de ce groupe, et **Dave Raggett**, **Ian Jacobs** et **Chris Needham** du W3C, qui lui a ouvert ses portes à ce travail.
- **Tim Berners-Lee** et tout le monde qui a construit Internet, couche par couche, et l'a rendu disponible.
- L'équipe **Foottroller**, pour avoir ouvert la porte à la marche en VR avec ses propres pieds sous Linux.
- **Eric Allard**, l'ingénieur qui a donné vie à Johnny 5 dans *Short Circuit* ; les scénaristes du film, **S. S. Wilson** et **Brent Maddock** ; et sa musique, par **El DeBarge**, **Peter Wolf**, **Ina Wolf** et **David Shire**, jouée de nombreuses fois pendant la construction de cette édition.

**Citez le :** [![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.23309024.svg)](https://doi.org/10.5281/zenodo.23309024)

**Étoilez le :** [![GitHub stars](https://img.shields.io/github/stars/Sparky-OS/sparky-stereo-os?style=flat-square&logo=github&label=Stars)](https://github.com/Sparky-OS/sparky-stereo-os/stargazers) ⭐ Si Sparky Stereo OS vous est utile, une étoile aide d'autres personnes à le trouver.

**Soutenez-le :** [![Sponsor Daniel](https://img.shields.io/badge/Sponsor-danielcamposramos-EA4AAA?style=flat-square&logo=githubsponsors)](https://github.com/sponsors/danielcamposramos) [![Donnez à SparkyLinux](https://img.shields.io/badge/Donate-SparkyLinux-2777AD?style=flat-square)](https://sparkylinux.org/donate/) Sponsoriser Daniel finance cette édition, et un don à SparkyLinux soutient la distribution de Paweł, la base sur laquelle elle est construite.

<a href="https://sourceforge.net/p/sparkyos/"><picture><source media="(prefers-color-scheme: dark)" srcset="https://sourceforge.net/sflogo.php?type=18&amp;group_id=3189517"><img alt="SparkyOS sur SourceForge" src="https://sourceforge.net/sflogo.php?type=17&amp;group_id=3189517" width="200"></picture></a>

<a id="licence"></a>
## Licence

Les documents sont sous licence [Creative Commons Attribution 4.0 International](https://creativecommons.org/licenses/by/4.0/) (CC BY 4.0) : partagez-les et adaptez-les, en donnant le crédit à Sparky Stereo OS.

> "L'information, c'est le pouvoir. Mais comme tout pouvoir, il y a ceux qui veulent le garder pour eux."
> — Aaron Swartz, [*Guerilla Open Access Manifesto*](https://archive.org/details/GuerillaOpenAccessManifesto) (juillet 2008)

Les scripts sous `docs/first-runs/` et les outils sous `tools/` sont du code et sont sous licence GNU General Public License, version 2 ou suivante (GPL-2.0-or-later) ; voir [LICENSE-GPL-2.0](../LICENSE-GPL-2.0).

HDMI®, HDMI® High-Definition Multimedia Interface and the HDMI® Logo are trademarks or registered trademarks of HDMI Licensing Administrator, Inc.
