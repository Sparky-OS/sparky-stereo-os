# Essayez-le sur votre PC Windows

🇨🇦 [English](try-on-windows.en.md) · 🇧🇷 [Português](try-on-windows.pt-BR.md) · 🇵🇱 [Polski](try-on-windows.pl.md) · 🇫🇷 [Français](try-on-windows.fr.md) · 🇩🇪 [Deutsch](try-on-windows.de.md) · 🇲🇽 [Español](try-on-windows.es.md) · 🇯🇵 [日本語](try-on-windows.ja.md) · 🇰🇷 [한국어](try-on-windows.ko.md) · 🇨🇳 [简体中文](try-on-windows.zh-CN.md) · 🇭🇰 [繁體中文](try-on-windows.zh-TW.md)

**Pour** toute personne disposant d'un PC Windows et d'une clé USB : voyez le bureau 3D sur votre propre écran en dix étapes, sans rien installer et sans modifier Windows.

Sparky Stereo OS démarre depuis la clé USB et fonctionne à partir de la clé et de la mémoire vive.
Il ne modifie rien sur vos disques tant que vous ne lancez pas vous-même le programme d'installation, et rien de ce que vous faites dans la session n'est conservé après un redémarrage.
Il s'agit de la bêta 1 : tout le monde peut l'essayer, et le lien de téléchargement est fourni sur demande (étape 3). Chaque étape ci-dessous est tirée du [guide détaillé (en anglais)](beta1-install-classic-linux.en.md), où chacune a été exécutée sur l'image de la bêta 1.

**D'abord la voie sûre. Ensuite la 3D.**

1. **Enregistrez votre clé de récupération BitLocker et sauvegardez vos fichiers.**
   De nombreux PC Windows chiffrent leur disque sans que personne n'ait activé cette option, et Windows peut demander une clé à 48 chiffres après un changement dans la façon dont le PC démarre.
   Trouvez la clé maintenant, grâce à la page officielle de Microsoft : [Rechercher votre clé de récupération BitLocker](https://support.microsoft.com/fr-fr/windows/find-your-bitlocker-recovery-key-6b71ad27-0b89-ea08-f143-056f5ab347d6).
   **Vérifiez :** vous pouvez lire la clé sur papier ou sur un autre appareil, pas seulement sur ce PC.
2. **Laissez Secure Boot (Démarrage sécurisé) activé.**
   Secure Boot est la vérification propre au PC qui garantit que seuls des systèmes signés peuvent démarrer.
   Ne modifiez rien dans les paramètres du micrologiciel (le « BIOS ») : la clé USB est signée et démarre avec Secure Boot activé.
   Désactiver Secure Boot peut amener Windows à demander la clé de récupération au démarrage suivant.
3. **Demandez le téléchargement.**
   Le lien est envoyé aux testeurs : demandez-le dans le [fil des testeurs](https://github.com/Sparky-OS/sparky-stereo-os/issues/80) et indiquez quel écran 3D ou quelles lunettes vous avez, le cas échéant.
4. **Vérifiez le fichier.**
   Cela prouve que le téléchargement est complet et intact.
   Dans une Invite de commandes (tapez `cmd` dans le menu Démarrer), dans le dossier de téléchargement, exécutez `certutil -hashfile sparky-stereo-os-9-mashtabba-beta1-x86_64.iso SHA256` et comparez le résultat avec [la somme de contrôle dans le guide détaillé](beta1-install-classic-linux.en.md#1-download-and-check-the-image).
   **Vérifiez :** chaque caractère est identique. Sinon, téléchargez le fichier à nouveau.
5. **Écrivez-le sur une clé USB d'au moins 8 Go.**
   Tout ce qui se trouve sur la clé est effacé.
   Dans [Rufus](https://rufus.ie), un programme Windows gratuit qui écrit sur des clés USB, choisissez la clé et le fichier, cliquez sur DÉMARRER (START) et choisissez « Écrire en mode Image DD » (« Write in DD Image mode ») lorsqu'il vous le demande ([Rufus, étape par étape](beta1-install-classic-linux.en.md#rufus-in-dd-image-mode)).
   Rufus lui-même n'a pas été exécuté lors de nos tests ; le mode Image DD produit exactement la même copie que l'outil qui a été testé.
6. **Redémarrez et choisissez la clé USB.**
   Appuyez sur la touche du menu de démarrage ponctuel à l'allumage du PC (F12 ou F11 sur de nombreux PC, F8 sur les cartes ASUS, parfois Échap) et choisissez l'entrée correspondant à la clé qui commence par « UEFI: ».
7. **Choisissez « Sparky Stereo OS (live) ».**

   ![Le menu de démarrage de la clé USB](images/beta1/boot-menu-uefi.jpg)

   L'écran affiche ensuite deux lignes en anglais, « error: bad shim loader signature. » et « The Sparky Stereo OS key is not enrolled: starting Debian's signed kernel instead. »
   Les deux sont attendues lors d'un premier essai, et rien n'est cassé : attendez dix secondes et le système démarre.
8. **Attendez le bureau.**
   Le premier démarrage prend quelques minutes, car tout est lu depuis la clé USB.

   ![La session live](images/beta1/live-desktop.jpg)

   **Si le texte est trop petit pour être lu :** faites un clic droit sur le bureau, choisissez Configure Display Settings (Configurer les paramètres d'affichage) et augmentez Scale (Échelle).
9. **Activez la 3D pour votre écran.**
   Faites un clic droit sur le bureau et choisissez Configure Display Settings (Configurer les paramètres d'affichage).
   Avec des lunettes rouge-cyan sur n'importe quel écran : cochez Anaglyph (Anaglyphe, le nom de la 3D en rouge et cyan), cliquez sur Apply (Appliquer) et choisissez la résolution marquée « (anaglyph, modern screens) ».
   Avec un téléviseur, un projecteur ou un écran 3D : cochez « Other stereo formats » (Autres formats stéréo), cliquez sur Apply (Appliquer) et choisissez le format de votre écran dans la liste Refresh rate (Taux de rafraîchissement).
   Sans l'un ni l'autre, le bureau reste un bureau 2D ordinaire.

   ![Configuration de l'affichage avec les deux interrupteurs](images/beta1/display-settings.jpg)

   **Vérifiez :** la question « Keep display configuration? » (Conserver la configuration de l'affichage ?) apparaît ; cliquez sur Keep (Conserver) si l'image est correcte, ou attendez dix secondes et l'affichage revient de lui-même.
10. **Explorez, puis éteignez le PC et retirez la clé USB.**
    Ouvrez une photo 3D dans Gwenview ou un film 3D dans Bino ou mpv, et déplacez une fenêtre par-dessus une autre pour voir la profondeur propre au bureau.
    Lorsque vous éteignez l'ordinateur et retirez la clé USB, Windows démarre comme avant.

**Ce que vous venez de faire :** vous avez exécuté un système complet depuis la clé USB.
Rien n'a été écrit sur vos disques, et la clé ne conserve rien de la session.

<a id="when-you-want-more"></a>
## Quand vous en voulez plus

Une page à la fois, chacune dans le [guide détaillé (en anglais)](beta1-install-classic-linux.en.md) :

- **Le noyau propre à l'édition et le pilote NVIDIA, avec Secure Boot toujours activé :** [inscrire la clé de Sparky Stereo OS](beta1-install-classic-linux.en.md#secure-boot-and-the-sparky-stereo-os-key), une fois par ordinateur.
- **Tous les formats 3D, et deux écrans formant une seule paire 3D :** [le bureau 3D dans la session live](beta1-install-classic-linux.en.md#5-the-3d-desktop-in-the-live-session).
- **L'installer à côté de Windows :** [quoi faire d'abord dans Windows](beta1-install-classic-linux.en.md#7-installing-beside-windows), puis le programme d'installation.
- **Ce qui ne fonctionne pas encore :** [problèmes connus de la bêta 1](beta1-install-classic-linux.en.md#9-known-issues-of-beta-1).

<a id="why-step-1-comes-first"></a>
## Pourquoi l'étape 1 vient en premier

Le chiffrement peut être activé sans que personne ne l'ait choisi : « Le chiffrement de l’appareil est une fonctionnalité Windows qui active automatiquement le chiffrement BitLocker pour le lecteur du système d’exploitation et les lecteurs fixes » ([Chiffrement d’appareil dans Windows](https://support.microsoft.com/fr-fr/windows/device-encryption-in-windows-cf7e2b6f-3e70-4882-9532-18633605b7df)).
Windows conserve la clé d'un disque chiffré dans une puce de la carte mère et ne la libère que tant que le PC démarre de la même façon qu'au moment où la clé a été enregistrée.
Microsoft, dans l'original en anglais : « By default, BitLocker provides integrity protection for Secure Boot by utilizing the TPM PCR[7] measurement » ([BitLocker countermeasures](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/countermeasures)).
Parmi les événements que Microsoft énumère comme déclenchant la récupération figurent « Changes to the boot manager » et « On devices with TPM 1.2, changing the BIOS or firmware boot device order » ([BitLocker recovery overview](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/recovery-overview)).
Avec la clé enregistrée, un écran de récupération coûte une minute de saisie.
Sans elle, les fichiers sur ce disque sont perdus.

Sparky Stereo OS, l'édition de Daniel Ramos de SparkyLinux (par Paweł « pavroo » Pijanowski).
