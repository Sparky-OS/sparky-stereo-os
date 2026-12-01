# Stereo Werkkzeug: tekstury proceduralne, z partnerami AI

[English](stereo-werkkzeug.en.md) · [Polski](stereo-werkkzeug.pl.md) · [Português (Brasil)](stereo-werkkzeug.pt-BR.md) · [Français](stereo-werkkzeug.fr.md) · [Deutsch](stereo-werkkzeug.de.md) · [Español](stereo-werkkzeug.es.md) · [日本語](stereo-werkkzeug.ja.md) · [한국어](stereo-werkkzeug.ko.md) · [简体中文](stereo-werkkzeug.zh-CN.md) · [繁體中文](stereo-werkkzeug.zh-TW.md)

**W skrócie:** zainstaluj Stereo Werkkzeug ze Stereo APTus, uruchom go z menu programów w kategorii Grafika i zbuduj teksturę z operatorów albo pozwól programowi znaleźć operatory dla wybranego obrazu; potem zobacz relief tekstury na kuli, w 3D na ekranie 3D.

Stereo Werkkzeug to edytor tekstur Sparky Stereo OS, zbudowany na werkkzeug3, narzędziu, którym Farbrausch tworzył swoje dema i .kkrieger.
Tekstura to krótka procedura, kilka operatorów, które ją rysują, a nie obraz: pozostaje mała, nie ma własnego rozmiaru, a każdy krok można później zmienić.
Partnerzy AI mogą pracować z tobą nad tym samym projektem, w sposób, który wybierzesz.
Obrazy na tej stronie pokazują program po angielsku; nazwy pogrubione to te, które program pokazuje po polsku.

## Instalacja

1. Otwórz **Stereo APTus** w **Menu rozsuwane programów** (**System**). Prosi o hasło, a potem przed otwarciem okna czyta, co oferuje każde źródło pakietów, co może potrwać kilka minut.
2. W **Odtwarzacze, edytory i narzędzia stereo** znajdź **Stereo Werkkzeug**. Karta mówi przed instalacją, co zostanie pobrane i ile miejsca zajmie.
3. Kliknij **Zainstaluj**.

W terminalu: `sudo apt install stereo-werkkzeug`.

## Uruchomienie

Otwórz **Menu rozsuwane programów**, potem **Grafika** i **Stereo Werkkzeug**, albo wpisz „Werkkzeug” w polu wyszukiwania menu.

![Menu programów z otwartą Grafiką na Stereo Werkkzeug](images/stereo-werkkzeug/menu.jpg)

Gdy partner AI połączy się po raz pierwszy, program zapyta, jak partnerzy mają pracować nad twoimi projektami (poniżej); dopóki nie odpowiesz, partner może czytać i rysować projekt, ale nie może go zmieniać.

## Tworzenie tekstury

- **Plik > Nowy z przykładu** otwiera gotową teksturę do rozebrania, a **Plik > Otwórz…** otwiera projekt werkkzeug3 (`.k`).
- **Edycja > Dodaj operator…** dodaje krok; wartości każdego operatora są w panelu **Parametry**, a każdą zmianę można cofnąć.

## Program znajduje teksturę dla obrazu

1. **Edycja > Dopasuj obraz…**, potem wybierz obraz. Panel **Dopasuj obraz** podaje jego nazwę i rozmiar.
2. **Jak dopasować…** otwiera **Jak dopasować obraz**. W ostatnim wierszu, **Obraz przedstawia**, mówisz, co jest na obrazie: mur z cegieł (**Mur z cegieł: cegły wysunięte, zaokrąglony stopień do zaprawy**) albo kora (**Kora: szczeliny zapadnięte, sęki wysunięte**); rodzaj decyduje, jak odczytywany jest relief. Pozostałe wiersze mogą zostać bez zmian.
3. **OK**, potem **Dopasuj obraz**. Program czyta piksele obrazu i układa operatory, które rysują podobny obraz, na osobnej stronie (zdjęcie cegieł 512 × 512 zajęło około 10 sekund). Każdy operator można zmienić, a **Cofnij** wraca krok po kroku.

![Jak dopasować obraz, z wybranym „Mur z cegieł”](images/stereo-werkkzeug/how-to-fit.jpg)

![Dopasowany mur z cegieł: jego strona operatorów i dziennik dwóch kroków dopasowania](images/stereo-werkkzeug/fitted.jpg)

## Oglądanie w 3D

- **Widok > Pokaż obraz na > Kula** (albo płaszczyzna lub sześcian) pokazuje teksturę na oświetlonym obiekcie z jej reliefem.
- **3D > Pokaż w 3D**, zaznaczone od początku, pokazuje podgląd z osobnym obrazem dla każdego oka, wewnątrz okna; odznacz, by zobaczyć jeden obraz.
- **3D > Ustawienia ekranu…** otwiera ustawienia ekranu pulpitu, gdzie włącza się 3D każdego ekranu i ustawia jego format, kolejność oczu i głębię. Stereo Werkkzeug przekazuje oba oczy pulpitowi; format ekranu należy do pulpitu.
- **3D > Rozdzielczość renderowania na oko** ustala, iloma pikselami rysowane jest każde oko.
- **Plik > Eksportuj obraz stereo…** zapisuje oba oczy w stereoskopowym PNG (`.pns`).

![Tekstura cegieł na kuli w podglądzie](images/stereo-werkkzeug/sphere.jpg)

## Zapisywanie

**Plik > Zapisz** zachowuje projekt jako projekt werkkzeug3 (`.k`): jego strony i operatory, nie obraz, więc pozostaje mały, a każdy krok da się zmienić.
Jeśli zamkniesz okno z niezapisanymi zmianami, program zapyta, czy je zapisać.

## Praca z partnerem AI

Asystent mówiący protokołem Model Context Protocol łączy się z otwartym oknem przez własne narzędzie programu:

```sh
swz-mcp --attach "$XDG_RUNTIME_DIR/stereo-werkkzeug.sock"
```

Na przykład w Claude Code: `claude mcp add stereo-werkkzeug -- swz-mcp --attach "$XDG_RUNTIME_DIR/stereo-werkkzeug.sock"`; inni asystenci mają własny sposób dodawania serwera.

Za pierwszym razem program pyta: **Jak partnerzy AI mają pracować nad twoimi projektami?**

![Pytanie przy pierwszym połączeniu partnera, jeszcze nic nie wybrano](images/stereo-werkkzeug/partner-question.jpg)

- **Zastosuj i pokaż:** zmiana partnera jest wprowadzana od razu, pod imieniem partnera, i pokazywana; cofasz ją jak każdy inny krok.
- **Tylko proponuj:** zmiana partnera jest zachowana jako propozycja, dopóki jej nie przyjmiesz.
- **Pytaj za każdym razem:** jesteś pytany o każdą zmianę, a partner czeka na twoją odpowiedź.

Twój wybór zostaje zapamiętany i w każdej chwili możesz go zmienić w **Ustawienia > Ustawienia Stereo Werkkzeug…**, strona **Partnerzy AI**.

`wz --help` i `swz-mcp --help` mówią po polsku, jak używać poleceń programu; `man wz` zawiera podręcznik (po angielsku).

## Usuwanie

W Stereo APTus ta sama karta ma **Odinstaluj**; w terminalu: `sudo apt purge stereo-werkkzeug`.
Twoje projekty to twoje pliki i zostają tam, gdzie je zapisałeś.

## Autorzy

werkkzeug3 i jego operatory to dzieło Farbrausch i .theprodukkt (Dierk Ohlerich, Fabian Giesen, Thomas Mahlke, Christoph Muetze, Tammo Hinrichs i Bastian Zuehlke), licencja BSD; zasługi edycji są w [ATTRIBUTIONS.md](../../ATTRIBUTIONS.md).
