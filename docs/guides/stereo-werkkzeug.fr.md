# Stereo Werkkzeug : des textures procédurales, avec des partenaires IA

[English](stereo-werkkzeug.en.md) · [Polski](stereo-werkkzeug.pl.md) · [Português (Brasil)](stereo-werkkzeug.pt-BR.md) · [Français](stereo-werkkzeug.fr.md) · [Deutsch](stereo-werkkzeug.de.md) · [Español](stereo-werkkzeug.es.md) · [日本語](stereo-werkkzeug.ja.md) · [한국어](stereo-werkkzeug.ko.md) · [简体中文](stereo-werkkzeug.zh-CN.md) · [繁體中文](stereo-werkkzeug.zh-TW.md)

**En bref :** installez Stereo Werkkzeug depuis Stereo APTus, lancez-le depuis le Menu des applications, sous Graphisme, et construisez une texture à partir d’opérateurs, ou laissez le programme trouver les opérateurs d’une image que vous choisissez ; voyez ensuite le relief de la texture sur une sphère, en 3D sur un écran 3D.

Stereo Werkkzeug est l’éditeur de textures de Sparky Stereo OS, construit sur werkkzeug3, l’outil avec lequel Farbrausch a fait ses démos et .kkrieger.
Une texture est une courte procédure, quelques opérateurs qui la dessinent, au lieu d’une image : elle reste petite, elle n’a pas de taille propre, et chaque étape peut être modifiée plus tard.
Des partenaires IA peuvent travailler avec vous sur le même projet, de la façon que vous choisissez.
Les images de cette page montrent le programme en anglais ; les noms en gras sont ceux qu’il affiche en français.

## L’installer

1. Ouvrez **Stereo APTus** depuis le Menu des applications (**Système**). Il demande votre mot de passe, puis lit ce que chaque source de paquets propose avant d’ouvrir sa fenêtre, ce qui peut prendre quelques minutes.
2. Dans **Lecteurs, éditeurs et outils stéréo**, trouvez **Stereo Werkkzeug**. La carte dit ce qui sera téléchargé et la place que cela prend, avant l’installation.
3. Cliquez sur **Installer**.

Depuis un terminal, c’est `sudo apt install stereo-werkkzeug`.

## Le lancer

Ouvrez le **Menu des applications**, puis **Graphisme** et **Stereo Werkkzeug**, ou tapez « Werkkzeug » dans le champ de recherche du menu.

![Le Menu des applications avec Graphisme ouvert sur Stereo Werkkzeug](images/stereo-werkkzeug/menu.jpg)

La première fois qu’un partenaire IA se connecte, le programme demande comment les partenaires doivent travailler sur vos projets (plus bas) ; tant que vous n’avez pas répondu, un partenaire peut lire et dessiner votre projet, mais pas le modifier.

## Faire une texture

- **Fichier > Nouveau à partir d'un exemple** ouvre une texture terminée à démonter, ou **Fichier > Ouvrir...** ouvre un projet werkkzeug3 (`.k`).
- **Édition > Ajouter un opérateur…** ajoute une étape ; les valeurs de chaque opérateur sont dans le panneau **Paramètres**, et chaque modification peut être annulée.

## Laisser le programme trouver une texture pour une image

1. **Édition > Ajuster une image…**, puis choisissez une image. Le panneau **Ajuster une image** indique son nom et sa taille.
2. **Comment ajuster…** ouvre **Comment ajuster l'image**. Sa dernière ligne, **L’image montre**, est l’endroit où vous dites ce que montre l’image : un mur de briques (**Un mur de briques : les briques en saillie, une marche arrondie vers le mortier**) ou de l’écorce (**Écorce : fissures enfoncées, nœuds en saillie**) ; le genre décide de la façon dont le relief est lu. Les autres lignes peuvent rester telles quelles.
3. **Ok**, puis **Ajuster l'image**. Le programme lit les pixels de l’image et pose des opérateurs qui dessinent une image semblable, sur une page à eux (une photo de briques de 512 × 512 a pris environ 10 secondes). Chaque opérateur peut être modifié, et **Annuler** revient en arrière étape par étape.

![Comment ajuster l'image, avec « Un mur de briques » choisi](images/stereo-werkkzeug/how-to-fit.jpg)

![Le mur de briques ajusté : sa page d’opérateurs et le journal des deux étapes de l’ajustement](images/stereo-werkkzeug/fitted.jpg)

## La voir en 3D

- **Affichage > Montrer l'image sur > Une sphère** (ou un plan, ou un cube) montre la texture sur un objet éclairé, avec son relief.
- **3D > Afficher en 3D**, coché dès le départ, montre l’aperçu avec une image pour chaque œil, dans la fenêtre ; décochez-le pour voir une seule image.
- **3D > Configuration de l'affichage…** ouvre la configuration de l’affichage du bureau, où l’on active la 3D de chaque écran et où l’on règle son format, l’ordre des yeux et la profondeur. Stereo Werkkzeug remet les deux yeux au bureau ; le format de l’écran est l’affaire du bureau.
- **3D > Résolution de rendu par œil** règle avec combien de pixels chaque œil est dessiné.
- **Fichier > Exporter l'image stéréo…** écrit les deux yeux dans un PNG stéréo (`.pns`).

![La texture de briques sur une sphère dans l’aperçu](images/stereo-werkkzeug/sphere.jpg)

## L’enregistrer

**Fichier > Enregistrer** garde le projet comme projet werkkzeug3 (`.k`) : ses pages et ses opérateurs, pas une image ; il reste donc petit, et chaque étape reste modifiable.
Si vous fermez la fenêtre avec des modifications non enregistrées, le programme demande s’il faut les enregistrer.

## Travailler avec un partenaire IA

Un assistant qui parle le Model Context Protocol se connecte à la fenêtre ouverte par l’outil propre du programme :

```sh
swz-mcp --attach "$XDG_RUNTIME_DIR/stereo-werkkzeug.sock"
```

Pour Claude Code, par exemple : `claude mcp add stereo-werkkzeug -- swz-mcp --attach "$XDG_RUNTIME_DIR/stereo-werkkzeug.sock"` ; les autres assistants ont leur propre façon d’ajouter un serveur.

La première fois, le programme demande **Comment les partenaires IA doivent-ils travailler sur vos projets ?**

![La question à la première connexion d’un partenaire, rien n’étant encore choisi](images/stereo-werkkzeug/partner-question.jpg)

- **Appliquer et montrer :** la modification d’un partenaire est faite tout de suite, sous le nom du partenaire, et montrée ; vous l’annulez comme n’importe quelle autre étape.
- **Suggérer seulement :** la modification d’un partenaire est gardée comme suggestion jusqu’à ce que vous la preniez.
- **Demander à chaque fois :** on vous demande pour chaque modification, et le partenaire attend votre réponse.

Votre choix est gardé, et vous pouvez le changer à tout moment dans **Configuration > Configurer Stereo Werkkzeug...**, page **Partenaires IA**.

`wz --help` et `swz-mcp --help` disent en français comment utiliser les commandes du programme ; `man wz` contient le manuel (en anglais).

## Le désinstaller

Dans Stereo APTus, la même carte propose **Désinstaller** ; depuis un terminal, `sudo apt purge stereo-werkkzeug`.
Vos projets sont vos fichiers et restent là où vous les avez enregistrés.

## Remerciements

werkkzeug3 et ses opérateurs sont de Farbrausch et .theprodukkt (Dierk Ohlerich, Fabian Giesen, Thomas Mahlke, Christoph Muetze, Tammo Hinrichs et Bastian Zuehlke), licence BSD ; les remerciements de l’édition sont dans [ATTRIBUTIONS.md](../../ATTRIBUTIONS.md).
