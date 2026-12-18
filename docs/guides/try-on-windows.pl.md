# Wypróbuj na swoim komputerze z Windows

🇨🇦 [English](try-on-windows.en.md) · 🇧🇷 [Português](try-on-windows.pt-BR.md) · 🇵🇱 [Polski](try-on-windows.pl.md) · 🇫🇷 [Français](try-on-windows.fr.md) · 🇩🇪 [Deutsch](try-on-windows.de.md) · 🇲🇽 [Español](try-on-windows.es.md) · 🇯🇵 [日本語](try-on-windows.ja.md) · 🇰🇷 [한국어](try-on-windows.ko.md) · 🇨🇳 [简体中文](try-on-windows.zh-CN.md) · 🇭🇰 [繁體中文](try-on-windows.zh-TW.md)

**Dla** każdego z komputerem z Windows i pendrive'em: zobacz pulpit 3D na własnym ekranie w dziesięciu krokach, bez instalowania czegokolwiek i bez zmian w systemie Windows.

Sparky Stereo OS uruchamia się z pendrive'a i działa z pendrive'a oraz z pamięci operacyjnej.
Nie zmienia niczego na Twoich dyskach, dopóki samodzielnie nie uruchomisz instalatora, a nic z tego, co w nim zrobisz, nie zostanie zachowane po ponownym uruchomieniu.
To jest beta 1: każdy może ją wypróbować, a odnośnik do pobrania jest przekazywany na prośbę (krok 3). Każdy poniższy krok pochodzi z [obszernego przewodnika (po angielsku)](beta1-install-classic-linux.en.md), w którym każdy z nich został wykonany na obrazie beta 1.

**Najpierw bezpieczna droga. Potem 3D.**

1. **Zapisz swój klucz odzyskiwania funkcji BitLocker i wykonaj kopię zapasową swoich plików.**
   Wiele komputerów z Windows szyfruje swój dysk, choć nikt tej funkcji nie włączał, a Windows może poprosić o 48-cyfrowy klucz po zmianie sposobu uruchamiania komputera.
   Znajdź ten klucz teraz, korzystając z własnej strony firmy Microsoft: [Znajdowanie klucza odzyskiwania funkcji BitLocker](https://support.microsoft.com/pl-pl/windows/find-your-bitlocker-recovery-key-6b71ad27-0b89-ea08-f143-056f5ab347d6).
   **Sprawdź:** potrafisz odczytać klucz z kartki albo z innego urządzenia, nie tylko na tym komputerze.
2. **Pozostaw funkcję Secure Boot (Bezpieczny rozruch) włączoną.**
   Secure Boot to własny mechanizm komputera sprawdzający, czy uruchamiają się wyłącznie podpisane systemy.
   Nie zmieniaj niczego w ustawieniach oprogramowania układowego (tzw. "BIOS"): pendrive jest podpisany i uruchamia się przy włączonym Secure Boot.
   Wyłączenie funkcji Secure Boot może sprawić, że Windows poprosi o klucz odzyskiwania przy następnym uruchomieniu.
3. **Poproś o plik do pobrania.**
   Odnośnik trafia do testerów: poproś w [wątku dla testerów](https://github.com/Sparky-OS/sparky-stereo-os/issues/27) i napisz, jaki ekran 3D albo jakie okulary masz, jeśli jakieś posiadasz.
4. **Sprawdź plik.**
   To dowodzi, że pobrany plik jest kompletny i niezmieniony.
   W oknie Wiersza polecenia (wpisz `cmd` w menu Start), w folderze z pobranym plikiem, uruchom `certutil -hashfile sparky-stereo-os-9-mashtabba-beta1-x86_64.iso SHA256` i porównaj wynik z [sumą kontrolną w obszernym przewodniku](beta1-install-classic-linux.en.md#1-download-and-check-the-image).
   **Sprawdź:** każdy znak jest taki sam. Jeśli nie, pobierz plik ponownie.
5. **Zapisz obraz na pendrivie o pojemności co najmniej 8 GB.**
   Wszystko na pendrivie zostanie usunięte.
   W programie [Rufus](https://rufus.ie), darmowym programie dla Windows służącym do zapisywania obrazów na pendrive'ach, wybierz pendrive i plik, kliknij START i wybierz "Zapisz w trybie Obraz DD" ("Write in DD Image mode"), gdy program o to zapyta ([Rufus, krok po kroku](beta1-install-classic-linux.en.md#rufus-in-dd-image-mode)).
   Sam Rufus nie był uruchamiany w naszych testach; tryb obrazu DD tworzy dokładnie taką samą kopię jak narzędzie, które było testowane.
6. **Uruchom ponownie komputer i wybierz pendrive.**
   Naciśnij klawisz jednorazowego menu rozruchowego podczas włączania komputera (F12 lub F11 w wielu komputerach, F8 na płytach głównych ASUS, czasem Esc) i wybierz wpis dla pendrive'a zaczynający się od "UEFI:".
7. **Wybierz "Sparky Stereo OS (live)".**

   ![Menu rozruchowe pendrive'a](images/beta1/boot-menu-uefi.jpg)

   Ekran pokaże następnie dwa wiersze po angielsku: "error: bad shim loader signature." oraz "The Sparky Stereo OS key is not enrolled: starting Debian's signed kernel instead."
   Oba komunikaty są oczekiwane przy pierwszej próbie i nic nie jest zepsute: poczekaj dziesięć sekund, a system się uruchomi.
8. **Poczekaj na pulpit.**
   Pierwsze uruchomienie trwa kilka minut, ponieważ wszystko jest odczytywane z pendrive'a.

   ![Sesja live](images/beta1/live-desktop.jpg)

   **Jeśli tekst jest za mały do czytania:** kliknij prawym przyciskiem myszy pulpit, wybierz Configure Display Settings (Ustawienia wyświetlacza) i zwiększ Scale (Skala).
9. **Włącz 3D dla swojego ekranu.**
   Kliknij prawym przyciskiem myszy pulpit i wybierz Configure Display Settings (Ustawienia wyświetlacza).
   Z okularami czerwono-cyjanowymi na dowolnym monitorze: zaznacz Anaglyph (Anaglif, nazwa rodzaju 3D w kolorach czerwonym i cyjanowym), kliknij Apply (Zastosuj) i wybierz rozdzielczość oznaczoną "(anaglyph, modern screens)".
   Z telewizorem 3D, projektorem lub monitorem 3D: zaznacz "Other stereo formats" (Inne formaty stereoskopowe), kliknij Apply (Zastosuj) i wybierz format swojego ekranu na liście Refresh rate (Odświeżanie).
   Bez żadnego z nich pulpit pozostaje zwykłym pulpitem 2D.

   ![Ustawienia wyświetlania z dwoma przełącznikami](images/beta1/display-settings.jpg)

   **Sprawdź:** pojawi się pytanie "Keep display configuration?" (Zachować ustawienia wyświetlania?); kliknij Keep (Zachowaj), jeśli obraz jest poprawny, albo poczekaj dziesięć sekund, a ustawienie cofnie się samo.
10. **Rozejrzyj się, a potem wyłącz komputer i wyjmij pendrive.**
    Otwórz zdjęcie 3D w Gwenview albo film 3D w Bino lub mpv i przesuń jedno okno nad drugie, aby zobaczyć głębię samego pulpitu.
    Gdy wyłączysz komputer i wyjmiesz pendrive, Windows uruchomi się tak jak wcześniej.

**Co właśnie udało Ci się zrobić:** uruchomić pełny system z pendrive'a.
Na Twoich dyskach nic nie zostało zapisane, a pendrive nie zapamiętuje niczego z sesji.

<a id="when-you-want-more"></a>
## Gdy zechcesz więcej

Jedna strona naraz, każda w [obszernym przewodniku (po angielsku)](beta1-install-classic-linux.en.md):

- **Własne jądro tej edycji i sterownik NVIDIA, nadal przy włączonym Secure Boot:** [zarejestruj klucz Sparky Stereo OS](beta1-install-classic-linux.en.md#secure-boot-and-the-sparky-stereo-os-key), raz na komputer.
- **Każdy format 3D i dwa ekrany jako jedna para 3D:** [pulpit 3D w sesji live](beta1-install-classic-linux.en.md#5-the-3d-desktop-in-the-live-session).
- **Instalacja obok systemu Windows:** [co najpierw zrobić w Windows](beta1-install-classic-linux.en.md#7-installing-beside-windows), a następnie instalator.
- **Co jeszcze nie działa:** [znane problemy wersji beta 1](beta1-install-classic-linux.en.md#9-known-issues-of-beta-1).

<a id="why-step-1-comes-first"></a>
## Dlaczego krok 1 jest pierwszy

Szyfrowanie może być włączone, nawet jeśli nikt go nie wybierał: Microsoft opisuje szyfrowanie urządzenia słowami w oryginale angielskim "Device Encryption is a Windows feature that enables BitLocker encryption automatically for the Operating System drive and fixed drives" ([Device Encryption in Windows](https://support.microsoft.com/en-us/windows/device-encryption-in-windows-cf7e2b6f-3e70-4882-9532-18633605b7df)).
Windows przechowuje klucz zaszyfrowanego dysku w układzie na płycie głównej i udostępnia go tylko wtedy, gdy komputer uruchamia się tak samo jak w chwili zapisania klucza.
Microsoft, w oryginale angielskim: "By default, BitLocker provides integrity protection for Secure Boot by utilizing the TPM PCR[7] measurement" ([BitLocker countermeasures](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/countermeasures)).
Wśród zdarzeń wymienionych przez Microsoft jako wywołujące odzyskiwanie znajdują się "Changes to the boot manager" oraz "On devices with TPM 1.2, changing the BIOS or firmware boot device order" ([BitLocker recovery overview](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/recovery-overview)).
Z zapisanym kluczem ekran odzyskiwania kosztuje minutę wpisywania.
Bez niego pliki na tym dysku są utracone.

Sparky Stereo OS, edycja SparkyLinux autorstwa Daniela Ramosa (twórcą SparkyLinux jest Paweł "pavroo" Pijanowski).
