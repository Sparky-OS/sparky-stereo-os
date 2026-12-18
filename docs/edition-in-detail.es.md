# Sparky Stereo OS en detalle

[English](edition-in-detail.md) · [Português](edition-in-detail.pt-BR.md) · [Polski](edition-in-detail.pl.md) · [Français](edition-in-detail.fr.md) · [Deutsch](edition-in-detail.de.md) · [Español](edition-in-detail.es.md) · [日本語](edition-in-detail.ja.md) · [한국어](edition-in-detail.ko.md) · [简体中文](edition-in-detail.zh-CN.md) · [繁體中文](edition-in-detail.zh-TW.md)

**Para** quienes quieren la imagen completa: cada sección de la página principal por entero, con sus imágenes, mediciones, créditos y enlaces.
[Volver a la página principal](../README.es.md)

**Crear y explorar en 3D con la pantalla que ya tiene: pintar, editar fotos y vídeo, estudiar moléculas y globos terráqueos, y después ver películas y jugar.**
Un televisor 3D funciona, también cualquier monitor común, usando unas gafas rojo-cian económicas, y ahora un teléfono Android compatible en un visor económico: un [escritorio estéreo utilizable por USB](https://github.com/Sparky-OS/flat-headset/blob/main/docs/usb-desktop-2026-10-19.md), probado en hardware más antiguo.
Sparky Stereo OS, la edición de Daniel Ramos de SparkyLinux (de Paweł "pavroo" Pijanowski), es un sistema Linux con un nuevo escritorio Stereo KDE Plasma.

**Más ligero para su equipo y para el planeta:** cada paquete llega sin los comentarios y las notas que los programas nunca leen, de modo que el mismo trabajo lee menos del disco: menos E/S, menos energía y menos desgaste.
[Medido](lean-code-packages.md#why-it-matters): leer las cabeceras C++ requiere entre un 2 y un 4 % menos de trabajo que en Debian, sin perder nada.

**Lea la arquitectura:** [guía ilustrada y mapa de repositorios](architectural-synthesis.md), con una [infografía a tamaño completo y su versión en texto](architecture-infographic.md), adaptadas y verificadas a partir de la investigación de Daniel con Gemini / NotebookLM.

<a href="#seen-in-3d"><img src="screenshots/translucent-stereo-desktop-anaglyph.jpg" width="99%" alt="El escritorio estéreo en 3D con ventanas translúcidas: delante, el menú Preferencias de Dolphin con su lista de esquemas de color; detrás, las ventanas de cristal que retroceden una tras otra, y al fondo el monitor del sistema y el fondo de pantalla (anaglifo rojo-cian)"></a>

**Escritorio estéreo:** el escritorio mismo tiene profundidad.
Lo que está usando se sitúa en el plano de la pantalla y sus menús salen hacia delante, como el menú y el submenú de Marble aquí, mientras las ventanas de detrás retroceden una tras otra, como hojas en una pila, con el fondo de pantalla en lo más profundo.
Un programa 3D conserva su propia profundidad dentro de su ventana, como el globo terráqueo de Marble.
Unos pocos píxeles cada uno, dentro de los límites que usted elija.

<a href="#seen-in-3d"><img src="screenshots/doom-2016-in-a-window-anaglyph.jpg" width="32%" alt="DOOM (2016) en una ventana, en 3D, con el panel plano de Plasma debajo (anaglifo rojo-cian)"></a> <a href="#seen-in-3d"><img src="screenshots/marble-globe-anaglyph.jpg" width="32%" alt="El globo de Marble delante de las estrellas, en 3D (anaglifo rojo-cian)"></a> <a href="#seen-in-3d"><img src="screenshots/stereo-desktop-anaglyph.jpg" width="32%" alt="El escritorio estéreo en 3D: el panel en el plano de la pantalla, una ventana emergente de sonido delante de él y las ventanas de detrás que retroceden una tras otra (anaglifo rojo-cian)"></a>

*Con gafas rojo-cian, estas imágenes se ven en 3D ([más](#seen-in-3d)).*

**En desarrollo:** el [APK de desarrollo de Flat Headset y las instrucciones correspondientes para actualizar el PC](https://github.com/Sparky-OS/flat-headset/tree/main/apk) están disponibles, y una ISO de desarrollo para probadores arranca ya en PC nuevos con Secure Boot activado, en PC antiguos con BIOS y en equipos UEFI de 32 bits; la ISO final de la edición estéreo sigue en preparación ([hacia dónde va](#where-it-is-going)).

- **[Crear](#create):** pintar en 3D y en color profundo (16 bits por color en lugar de 8), y editar fotos y vídeo en 3D.
- **[Ciencia e ingeniería](#science-and-engineering):** el globo de Marble, las gráficas de KAlgebra y las moléculas de Kalzium en 3D; los modelos 3D y las placas de circuito están en desarrollo.
- **[Ver y jugar](#watch-and-play):** películas, fotos y juegos en 3D, en una ventana o a pantalla completa.
- **[Desarrollar](#for-developers):** haga que su programa sea 3D una sola vez; el escritorio lo adapta a cada pantalla.
- **[¿Otra distribución?](other-distributions.md)** Por qué no hacemos paquetes para ella y cómo sus mantenedores pueden adoptar nuestras correcciones.

**Siguiente paso: cuéntenos qué equipo 3D tiene** y entérese primero cuando esté listo.
<br>Inscríbase en su idioma: [🇨🇦](https://github.com/Sparky-OS/sparky-stereo-os/issues/26) [🇧🇷](https://github.com/Sparky-OS/sparky-stereo-os/issues/25) [🇵🇱](https://github.com/Sparky-OS/sparky-stereo-os/issues/27) [🇫🇷](https://github.com/Sparky-OS/sparky-stereo-os/issues/80) [🇩🇪](https://github.com/Sparky-OS/sparky-stereo-os/issues/153) [🇲🇽](https://github.com/Sparky-OS/sparky-stereo-os/issues/351) [🇯🇵](https://github.com/Sparky-OS/sparky-stereo-os/issues/81) [🇰🇷](https://github.com/Sparky-OS/sparky-stereo-os/issues/83) [🇨🇳](https://github.com/Sparky-OS/sparky-stereo-os/issues/84) [🇭🇰](https://github.com/Sparky-OS/sparky-stereo-os/issues/85)

<a id="vr-is-also-a-stereo-monitor"></a>
### La realidad virtual también es un monitor estéreo

**¿Su casco de realidad virtual está acumulando polvo en un armario?**
Sparky Stereo OS lo vuelve a convertir en una pantalla 3D: juegue a juegos 3D, vea películas 3D, edite contenido 3D, escriba correo electrónico y programe en todo el escritorio en 3D, y juegue a juegos de PCVR a través de SteamVR donde su casco funcione en Linux.
Un teléfono Android compatible en un visor económico ya funciona hoy; los cascos autónomos como el Quest son el siguiente paso, aún no probados.

La mayoría de los cascos son un par de pantallas pequeñas, una para cada ojo, y los demás dividen una pantalla en dos, igual que hace un televisor 3D, así que este mismo escritorio sirve para ambos.
- **La pantalla 3D que ya lleva en el bolsillo:** un visor económico de tipo Cardboard convierte un teléfono Android compatible en una pantalla para el escritorio estéreo, a todo color, con una vista separada para cada ojo. El 19 de octubre, Daniel aceptó como utilizable la configuración USB arriba y abajo a media altura en un Redmi Note 7 y un portátil A10 de 2016: el escritorio funciona y el ratón responde bien. El vídeo ha mejorado mucho pero sigue algo entrecortado; la primera prueba por Wi-Fi doméstica se siente más cerca del USB, mientras que Direct Wi-Fi tiene pausas más largas. La resolución completa y más dispositivos todavía necesitan pruebas ([mediciones y límites](https://github.com/Sparky-OS/flat-headset/blob/main/docs/usb-desktop-2026-10-19.md)). El PC dibuja la imagen y le da otro uso a un teléfono más antiguo. El [APK de desarrollo, el código fuente y las instrucciones correspondientes para actualizar el PC](https://github.com/Sparky-OS/flat-headset/tree/main/apk) están disponibles juntos; actualice primero la memoria USB en vivo de desarrollo o el PC instalado. El visor de Android sigue siendo una versión de prueba. Fotos de [la primera prueba](https://github.com/Sparky-OS/flat-headset#the-first-test-12-october-2026) y del [escritorio en el teléfono](https://github.com/Sparky-OS/flat-headset#the-desktop-on-the-phone-14-october-2026).
- **Películas en VR:** Bino reproduce películas de 360° y 180°, planas o en 3D, en cualquier pantalla 3D, y el ratón gira la vista.
- **Juegos en VR:** Half-Life 2 y DOOM (2016) llegan a una pantalla 3D a través de sus modos VR.

<a id="who-builds-it"></a>
## Quién la construye

Daniel, desde una favela en Brasilia, con tres colaboradores humanos hasta ahora: Jeromy Streets, cuyo fondo de pantalla de vídeo para Plasma ([org.kde.video](https://github.com/Sparky-OS/org.kde.video)) vive ahora en Sparky-OS con él como mantenedor, Eff (effcol), que mantiene vivo el código de iZ3D como [wiz3D](https://github.com/Sparky-OS/wiz3D) y lo mantiene aquí, y Pedro F. Albanese (pedroalbanese), que escribió la biblioteca de firmas Ed521 de la que depende [Sparky CA](https://github.com/Sparky-OS/sparky-ca) y mantiene Sparky CA aquí junto con Daniel.
El estéreo en Linux esperó años a que llegaran voluntarios: intentos anteriores se detuvieron porque los revisores no tenían una pantalla 3D, y el trabajo abarca el kernel, Mesa, KWin, FFmpeg, los reproductores y los estándares web.
Ningún otro desarrollador se presentó para sacarlo adelante, así que los demás socios que trabajan aquí son de IA, dirigidos y verificados por Daniel y nombrados en [Procedencia de la IA](ai-provenance.md).
Si prefiere verlo construido por manos humanas, es más que bienvenido: cada fork es público y cada tarea está abierta.
Todo se compila y se prueba en dos equipos comunes, un PC doméstico y un portátil de 2016: [el hardware](hardware.md).
En ese portátil, todos los casos del escritorio mantienen 24 fps en 2D y 3D: [cuánto cuesta el estéreo a KWin, medido](measurements/kwin-stereo-cost-a10-2026-10-23.md).

<a id="where-it-is-going"></a>
## Hacia dónde va

La edición es la prueba en funcionamiento, y lo que descubre vuelve a los estándares abiertos.
Daniel preside el [Procedural Memory Knowledge Representation Community Group (PM-KR)](https://www.w3.org/community/pm-kr/) del W3C junto con Milton Ponson.
Nuestro informe [Stereo 3D on Linux and the Web](https://www.w3.org/publications/spec-generator/?type=respec&url=https://raw.githubusercontent.com/w3c-cg/pm-kr/main/reports/source/stereo-3d-adoption-report.html) está allí como propuesta individual, aportación para que el grupo la debata: qué especificaciones establecidas ya transportan 3D, qué nunca adoptaron Linux y la web, y qué necesitaría un navegador.
También es el tema de nuestra charla en el Media and Entertainment Interest Group del W3C el 13 de octubre de 2026 ([diapositivas](talks/2026-10-13-w3c-me-ig.md)).
En el TPAC 2026 del W3C, Daniel llevó aportaciones por escrito a siete sesiones paralelas ([el informe](https://github.com/w3c-cg/pm-kr/blob/main/talks/2026-10-30-tpac-2026-report/README.md)); el seguimiento de la sesión Web of Worlds incluyó su [aportación para esa sesión](https://github.com/w3c-cg/pm-kr/blob/main/talks/2026-10-30-tpac-web-of-worlds/README.md) como un "in-depth analysis", y el siguiente paso de la sesión es un taller conjunto del W3C, el Metaverse Standards Forum y Khronos.
Tras el TPAC, nuestro segundo informe, [Stereo 3D after TPAC 2026: Closed Stacks Retreated, Open Standards Stayed](https://www.w3.org/publications/spec-generator/?type=respec&url=https://raw.githubusercontent.com/w3c-cg/pm-kr/main/reports/source/stereo-3d-closed-stacks-open-standards.html), mide los mercados de cascos y televisores 3D, muestra caso por caso por qué las capas cerradas retrocedieron mientras los estándares abiertos permanecieron, y enumera lo que hemos abierto desde entonces; es el informe individual de Daniel, no un informe del grupo.
Unirse al grupo es gratuito con una cuenta del W3C, y toda ayuda es bienvenida: pruebe en su pantalla, revise el informe o aporte su caso de uso.

<a id="create"></a>
## Crear

**Pintar, editar fotos y editar vídeo en 3D, y pintar en color profundo: 16 bits por color en lugar de 8.**

**En desarrollo: las aplicaciones Craft en 3D.**
Las aplicaciones Craft de [ArtCraft](https://github.com/storytold/artcraft) de storytold son la suite creativa que estamos llevando al 3D: una familia de programas, desde la edición de foto y vídeo hasta CAD, animación 2D, arte vectorial, pintura de texturas y materiales, escrita en Rust bajo la licencia MIT o Apache-2.0.
PhotoCraft y FilmCraft están publicadas con 3D; estamos trasladando ese trabajo, y el de LightCraft, a sus versiones actuales, y planificando el resto de aplicaciones.

- **Pintura:** Krita pinta en un lienzo de 16 bits, y en un lienzo 3D con 16 bits en cada ojo.
- **Fotos:** digiKam y Showfoto muestran fotos 3D en el álbum, la mesa de luz, la presentación de diapositivas y el editor; KolourPaint edita una imagen 3D y la guarda con su marca 3D.
- **Vídeo:** en Kdenlive un clip conoce su disposición 3D, los monitores pueden mostrarlo en 3D y el renderizado conserva la marca 3D.
- <a id="stories"></a>**Historias:** [StorySplat](https://storysplat.com) ("Convierta sus escaneos 3D en recorridos interactivos") crea recorridos dentro de escaneos 3D de lugares reales, directamente en el navegador, y su 3D View los muestra en 3D en cualquiera de las salidas registradas, probado primero en modo lado a lado en un televisor 3D de Sony.
- **Planeado, más adelante:** [Plasma Studio](https://invent.kde.org/niccolove/plasma-studio), la aplicación KDE de Niccolò Venerandi para vídeo, audio, fotos, arte vectorial y 3D en un solo lugar. Sus escenas 3D tendrían una vista por ojo, y su arte vectorial tendría profundidad mediante [SVGStereo](https://github.com/Sparky-OS/svgstereo), nuestra marca 3D para dibujos SVG; [nuestro fork](https://invent.kde.org/danielcamposramos/plasma-studio) se mantiene para ese estudio.

<a id="scan"></a>
**Escanear un objeto o un lugar para obtener un modelo 3D.**
Usted graba un vídeo alrededor de un objeto o recorriendo un lugar, por ejemplo con un teléfono, y el programa lo convierte en un modelo 3D que puede recorrer, en su propio equipo.
El programa es [Spirula Studio](https://github.com/harry7557558/spirula-studio), de Harry (J.X.) C., bajo licencia GPLv3; el modelo que crea se llama 3D Gaussian splat, y también puede generar a partir de él una malla texturizada.
La edición muestra el modelo en 3D, con una vista por ojo, en cada pantalla que admite; ese trabajo vive en [nuestro fork](https://github.com/Sparky-OS/spirula-studio).
Con un escaneo en mano, [StorySplat](#stories) puede contar su historia: construye recorridos a partir de escaneos 3D de este tipo y los muestra en 3D.

Cada programa al completo: [Programas](#programs-the-edition-changes-for-stereo-3d-and-deep-colour).

<a id="for-theme-designers-and-customizers"></a>
### Para quienes diseñan y personalizan temas

**En este escritorio, un tema decide qué emerge y qué se hunde:** [nuevas fronteras para el diseño de temas](#depth-on-the-desktop).

<a id="science-and-engineering"></a>
## Ciencia e ingeniería

**Estudiar y diseñar en 3D: un globo terráqueo, gráficas y moléculas funcionan hoy en 3D, y los modelos 3D y las placas de circuito están en desarrollo.**
- **Aprendizaje y ciencia:** el globo de Marble, las gráficas de KAlgebra, las moléculas de Kalzium y el cubo de Kubrick, en 3D de forma predeterminada en un escritorio 3D.
- **Modelos 3D y placas de circuito:** las vistas previas en 3D en OpenSCAD, KiCad y F3D están en desarrollo.
- **Escaneo 3D:** convertir un vídeo de una pieza, de un sitio o de un espécimen en un modelo 3D, con Spirula Studio ([Escanear](#scan)).
- **De la mesa de trabajo al cliente, a todo color:** el mismo modelo con profundidad en un monitor 3D sin gafas en la mesa de trabajo del ingeniero (con [DisplayXR](https://displayxr.org), en desarrollo), en un televisor o proyector 3D para un equipo o una clase de formación, y en el propio teléfono de cada trabajador y cliente en un visor de cartón ([Flat Headset](https://github.com/Sparky-OS/flat-headset)). Es abierto de principio a fin, así que nadie queda atado a un solo fabricante de pantallas.

Cada programa al completo: [Programas](#programs-the-edition-changes-for-stereo-3d-and-deep-colour).

<a id="watch-and-play"></a>
## Ver y jugar

**Las películas, fotos y juegos 3D se muestran en 3D en su propia ventana o a pantalla completa, y el resto del escritorio permanece igual.**
- **Pantallas:** un televisor, monitor o proyector 3D, incluidos los equipos [HDMI®](https://www.hdmi.org/resource/brand) 3D de 2010 a 2013, o cualquier monitor común, usando gafas rojo-cian; cada pantalla puede mostrar un tipo distinto de 3D al mismo tiempo, y los monitores 3D sin gafas están en desarrollo con el equipo de DisplayXR.
- **Películas:** los vídeos 3D se reproducen en 3D en Haruna, VLC, mpv, Bino, PlasmaTube y más.
- **Fotos:** Gwenview, digiKam y KolourPaint muestran fotos 3D (MPO, JPS y PNG estéreo) en 3D.
- **Juegos:** DOOM (2016) en una ventana y Half-Life 2, ambos a través de un modo VR ([la fórmula](formula.md)); [Slay the Tire](https://store.steampowered.com/app/5379690/Slay_the_Tire/?utm_source=web-github-com&utm_medium=press&utm_campaign=launch_2026), un juego de Windows, mediante su propio modo 3D lado a lado.
- **Un kernel afinado para jugar:** la edición ejecuta Linux 7.3 con nuestros parches estéreo. Su nuevo planificador elevó la tasa de fotogramas más baja de un juego de 4 a 29 fps en una CPU más antigua en la propia prueba de su autor ([las cifras](https://lore.kernel.org/all/20260511113104.563854162@infradead.org/)), y permite que las tarjetas AMD con poca memoria de vídeo mantengan la memoria de un juego en la tarjeta ([el cambio](https://pixelcluster.dev/VRAM-Mgmt-fixed/)).

Cada programa, qué gana y cómo se demostró: [Programas](#programs-the-edition-changes-for-stereo-3d-and-deep-colour).

<a id="seen-in-3d"></a>
### Visto en 3D

Las imágenes de esta página son capturas de pantalla tomadas con el Spectacle de la edición, que conserva ambos ojos.
Con gafas rojo-cian se ven en 3D aquí; los archivos MPO se abren en 3D en los programas de fotos de la edición, en cualquiera de las salidas registradas. Todas ellas, cada una con su versión rojo-cian y descarga directa en MPO: [la galería de capturas](screenshots/README.md). Las propias fotos 3D de Daniel de un teléfono LG Optimus 3D, de 2014 a 2016, con los originales: [la galería de fotos](photos/README.md).

- **Escritorio estéreo, translúcido** ([MPO](https://raw.githubusercontent.com/Sparky-OS/sparky-stereo-os/main/docs/screenshots/translucent-stereo-desktop.mpo)), en el televisor 3D, 15 de octubre de 2026. Las ventanas son de cristal, así que la pila se ve a través de ellas. Medido entre ambos ojos: Dolphin, la ventana activa, 0 px, y su menú Preferencias +5 px (delante, en el límite "Emergente" elegido por el usuario); la larga lista de esquemas de color 0 px, porque toca la parte superior de la pantalla y un elemento emergente que toca el borde se queda en el plano de la pantalla; Thunderbird detrás -3 px; el widget del monitor del sistema y el fondo de pantalla -10 px; el panel 0 px. Las dos direcciones de correo están difuminadas en ambos ojos.
- **Escritorio estéreo, un menú sobre un menú** ([MPO](screenshots/stereo-desktop-dialogs.mpo)), en un televisor 3D en empaquetado de fotogramas (frame packing), 13 de octubre de 2026. Medido entre ambos ojos: la ventana activa de Marble 0 px, su menú Preferencias +2 px y el submenú Paneles +4 px, las cuatro ventanas de detrás -3, -5, -8 y -10 px, los widgets y el fondo de pantalla -10 px; dentro de la ventana, el 3D propio de Marble: las etiquetas de la Tierra +12 px, las de las estrellas -13 px. Los mensajes del chat de Diolinux detrás están difuminados.
- **DOOM (2016) en una ventana común** ([MPO](screenshots/doom-2016-in-a-window.mpo)), basado en [KHARVOX](https://github.com/CactusVRStudios/KHARVOX), el mod de conversión a VR de DOOM (2016) de CactusVRStudios (MIT): el juego tiene profundidad mientras el panel y el marco de la ventana permanecen planos en ambos ojos. Medido entre ambos ojos: la roca más cercana separada 23 px, las montañas lejanas 1 px, el panel 0 px.
- **Slay the Tire, un juego con su propio modo 3D** ([MPO](screenshots/slay-the-tire-battle.mpo)), de [Save Point LLC](https://store.steampowered.com/app/5379690/Slay_the_Tire/?utm_source=web-github-com&utm_medium=press&utm_campaign=launch_2026), en un televisor 3D en empaquetado de fotogramas (frame packing), 24 de noviembre de 2026. Un juego de Windows que se ejecuta mediante Proton: su modo Full SBS dibuja una imagen completa de 1920x1080 para cada ojo y el escritorio entrega el par al televisor. Medido entre ambos ojos al 40 % de profundidad del juego: las cartas y los paneles propios del juego 0 px, el corredor delante hasta +6 px, los árboles de la orilla lejana -20 px. Capturado desde la ventana del juego.
- **El globo de Marble** ([MPO](screenshots/marble-globe.mpo)): la Tierra delante de la pantalla (+11 px) y las estrellas detrás de ella (-12 px), el panel lateral plano. Esta toma es anterior a las correcciones hechas desde entonces; la imagen del menú sobre menú muestra Marble hoy.
- **Escritorio estéreo, una ventana emergente** ([MPO](screenshots/stereo-desktop.mpo)), el mismo día. Medido entre ambos ojos: el panel 0 px (en el plano de la pantalla), la ventana emergente de sonido +4 px (delante), las tres ventanas de detrás -3, -7 y -10 px, y el widget del monitor del sistema -10 px, al fondo con el fondo de pantalla.

<a id="depth-on-the-desktop"></a>
<a id="the-stereo-desktop-new-frontiers-for-theme-design"></a>
## El escritorio estéreo: nuevas fronteras para el diseño de temas

**En el escritorio estéreo, un tema decide qué emerge y qué se hunde, no solo cómo se ven las cosas.**
Durante décadas, las sombras, los biseles y los botones en relieve solo lo fingían; en el escritorio estéreo es real y suave: unos pocos píxeles, dentro de los límites que usted elija (Preferencias del sistema, "Profundidad 3D").

- **Lo que usa emerge:** los menús, las descripciones emergentes, las notificaciones y los cuadros de diálogo salen hacia usted, y la ventana en la que trabaja se queda en el plano de la pantalla. *Construido, y visto en un televisor 3D el 13 de octubre de 2026 ([la imagen de arriba](#seen-in-3d)).*
- **El resto se hunde:** las ventanas de detrás retroceden una tras otra, como hojas en una pila, y el fondo de pantalla se hunde hasta lo más profundo. *Construido.*
- **Los elementos pequeños conservan su sitio:** el puntero toma el nivel de aquello sobre lo que está, una sombra se posa sobre aquello en lo que cae, y una ventana fijada, como una cámara web sobre sus diapositivas, sigue emergiendo por encima de todo. *Construido.*
- **Fondos de pantalla en 3D:** una foto 3D como fondo conserva lo que en ella emerge y lo que se hunde, muy por detrás de todas las ventanas. *Construido.* Los fondos de vídeo 3D vienen después, con el fondo de pantalla de vídeo de Jeromy Streets. *Próximamente.*
- **Salvapantallas en 3D:** el clásico campo de estrellas y los salvapantallas estéreo, en 3D real. *Construido.*
- **Imágenes e iconos en 3D:** las fotos 3D se muestran en 3D en las vistas previas de Dolphin y en los visores de imágenes. *Construido.* Los iconos dibujados como un par, uno para cada ojo, forman parte de Stereo Oxygen, el aspecto propio de la edición. *Próximamente.*
- **Efectos que de verdad emergen y se hunden:** una ventana al cerrarse puede volar en pedazos hacia usted, o hundirse tras la pantalla y rebotar en un suelo. *Construido en nuestra rama de KWin, llega en el próximo paquete.* Selectores de ventanas que se despliegan en abanico en 3D, y el Cubo de escritorio en 3D real. *Próximamente.*
- **3D desde el momento en que enciende el equipo:** la pantalla de arranque y la pantalla de inicio de sesión siguen el modo 3D que guardó para su pantalla principal. *Construido.*

**Y sigue siendo un escritorio 2D normal.**
En una pantalla común no cambia nada: el mismo tema, la misma disposición, los mismos efectos, dibujados una sola vez.
El 3D solo aparece donde una pantalla puede mostrarlo, o con gafas rojo-cian, y un tema hecho para 3D es también un tema 2D completo.

<a id="the-desktop-cube-what-one-format-makes-possible"></a>Los detalles: [Profundidad en el escritorio](depth-on-the-desktop.md) y [Para quienes diseñan y personalizan temas](for-theme-designers.md); las ideas, bocetos y maquetas 3D son bienvenidos en el [hilo de temas](https://github.com/Sparky-OS/sparky-stereo-os/issues/78).

<a id="for-developers"></a>
## Para desarrolladores

**Haga que un programa sea 3D una sola vez: entregue al escritorio ambos ojos y él se encarga de cada pantalla.**
Puede escribir y comprobar el trabajo en la pantalla que ya tiene.
- [Desarrollar 3D y XR en un monitor común](develop-3d-on-an-ordinary-monitor.md): empiece aquí.
- [Su escena 3D en estéreo, desde una página web](web-3d-in-stereo.md): three.js, WebGL y WebXR, desde gafas rojo y cian en cualquier navegador hasta cualquier pantalla 3D.
- [Formatos de la casa](house-formats.md) y [División del trabajo estéreo](stereo-labor-division.md): las reglas, vinculadas a las especificaciones.
- [Probar estéreo sin un televisor 3D](test-stereo-without-a-3d-tv.md) y [Una máquina virtual con pantalla 3D](stereo-vm.md): pruebe la salida 3D en una pantalla virtual o en una máquina virtual; un sistema de archivos raíz listo con Stereo KWin está en [nuestro servidor de repositorios](https://repo.sparkyos.org/bench/kwin-root/).
- [Habilidades](../skills/README.md): instrucciones para personas y asistentes de IA que trabajan en la edición.

<a id="how-it-works"></a>
## Cómo funciona

<a id="why-one-format-full-side-by-side-at-any-resolution"></a>**Los programas describen cada imagen; el escritorio la adapta a cada pantalla.** Para el estéreo, las dos vistas viajan juntas en un único búfer lado a lado completo (full side by side). La extensión HDR propuesta conserva la descripción del color de la imagen y la información para reconstruirla mediante esa misma división del trabajo.

**El contrato estéreo en tres líneas.**
- **Stereo KWin** (el compositor de KDE Plasma, con nuestros cambios estéreo) habla lado a lado completo (full side by side), a cualquier resolución.
- **Los programas** decodifican o generan estéreo en cualquier estándar, y entregan lado a lado completo (full side by side), a cualquier resolución, a Stereo KWin.
- **Las salidas** (los filtros de Stereo KWin al final, uno por tipo de pantalla) convierten eso en lo que cada pantalla necesita.

Por qué lado a lado completo, un escritorio en dos televisores 3D desde dos GPU y cómo el mismo principio se extiende a HDR: [Cómo funciona](how-it-works.md). La [declaración HDR](stereo-hdr-content.md) es un diseño pendiente de implementación y de pruebas en dispositivos con distintos formatos; la representación de intercambio HDR sigue siendo una elección de ingeniería por validar. Las pruebas existentes de estéreo y color profundo no validan esa ruta HDR.

<a id="stereo-in-the-open-stack-not-in-one-product"></a>
## Estéreo en las capas abiertas, no en un solo producto

En otros sitios, el estéreo está atado a un solo producto: un casco, el inyector de un fabricante, el kernel de un fabricante.
Aquí es una propiedad de las capas abiertas (KDE, el kernel, los formatos de archivo), de modo que llega a la pantalla que ya posee: [Estéreo en las capas abiertas](open-stack.md).

<a id="programs-the-edition-changes-for-stereo-3d-and-deep-colour"></a>
## Programas que la edición modifica para el 3D estéreo y el color profundo

Qué aporta el 3D a cada programa, de películas y fotos a globos terráqueos y moléculas: [Programas](programs.md).
Cómo se modificó y demostró cada uno, por área (la ruta de pantalla, vídeo, ciencia e ingeniería, imágenes, simuladores, el sistema y lo que aún no está hecho): [Programas en detalle](programs-in-detail.md).

<a id="our-branches-on-kdes-gitlab"></a>
## Nuestras ramas en el GitLab de KDE

Cada cambio en KDE es una rama de nuestro fork en [invent.kde.org](https://invent.kde.org/danielcamposramos), probada por la propia CI de KDE antes de proponerse al proyecto original: [las ramas y sus resultados de CI](kde-branches.md).

<a id="merged-outside-sparky-stereo"></a>
## Integrado fuera de Sparky Stereo

**26 de octubre de 2026: la IANA asignó los valores Matroska StereoMode 15 a 20** para disposiciones empaquetadas de imagen y profundidad, tras la asignación de los Track Plane Types 3 a 5 el 20 de octubre para pistas de profundidad separadas de ojo izquierdo, ojo derecho y fondo.
Ambos registros hacen referencia a nuestra especificación stereo-layer.
[Registro en vivo](https://www.iana.org/assignments/matroska) e [hito del registro e integraciones en proyectos originales](upstream-merges.md#registered-identifiers).

Cuando un programa rompe el estéreo o el color profundo de camino a la pantalla, la corrección va al proyecto propio de ese programa.
Proyectos como HandBrake, mpv, Qt Multimedia y PeerTube han integrado correcciones de nuestro trabajo; cada una, con el mantenedor que la integró y lo que está en revisión, se encuentra en [Integrado fuera de Sparky Stereo](upstream-merges.md).
Cada pieza se muestra funcionando antes de darla por hecha, con los números y una imagen en anaglifo y MPO: [Pruebas](proofs/README.md).
Lo que dijeron sobre ello personas que trabajan con estéreo, en público y con enlaces: [Lo que dijo la gente](what-people-said.md).

<a id="documents"></a>
## Documentos

[La fórmula del motor VR a pantalla 3D](formula.md), [las primeras ejecuciones de KWin en televisores reales](first-runs/kwin-2026-10-01/README.md) y [las diapositivas de la charla en el W3C](talks/2026-10-13-w3c-me-ig.md) del 13 de octubre de 2026; cada página está en [docs](./).
[El glosario](glossary.md): cada nombre que lleva la edición desde el archivo hasta la pantalla, cada uno con lo que significa aquí, la página que lo define y su nombre en cada formato e interfaz que también lo tiene.

<a id="tools"></a>
## Herramientas

[vkms-stereo-bench](../tools/vkms-stereo-bench/README.md) comprueba los modos 3D en una pantalla virtual, y [hibernate-bench](../tools/hibernate-bench/README.md) comprueba la hibernación con Secure Boot activado, ambos en una máquina virtual.

<a id="the-base-three-open-lists"></a>
## La base: tres listas abiertas

La investigación detrás de esta edición es pública, en tres listas curadas que cualquiera puede copiar (CC0): [awesome-stereoscopy](https://github.com/danielcamposramos/awesome-stereoscopy) para 3D estéreo, [awesome-linux-hdr](https://github.com/danielcamposramos/awesome-linux-hdr) para HDR y color profundo, y [awesome-vr](https://github.com/danielcamposramos/awesome-vr) para realidad virtual.

<a id="credit"></a>
## Créditos

Sparky Stereo OS, la edición de Daniel Ramos (Capitain Jack) de SparkyLinux (de Paweł "pavroo" Pijanowski).

**Mantenedores de paquetes**, cada uno con plenos derechos sobre su propio repositorio en [Sparky-OS](https://github.com/Sparky-OS):

| | |
| --- | --- |
| <a href="https://github.com/effcol"><img src="https://github.com/effcol.png?size=96" width="72" alt="Eff"></a> | **Eff (effcol)**<br>Mantiene [wiz3D](https://github.com/Stereopticon-Org/wiz3D), la capa universal de 3D estereoscópico para DirectX, OpenGL, AMD HD3D y NVIDIA 3D Vision, basada en iZ3D, para todos los sistemas, y su paquete aquí, [Sparky-OS/wiz3D](https://github.com/Sparky-OS/wiz3D).<br>[![Seguir a Eff](https://img.shields.io/badge/Follow-effcol-2777AD?style=flat-square&logo=github)](https://github.com/effcol) |
| <a href="https://github.com/halverneus"><img src="https://github.com/halverneus.png?size=96" width="72" alt="Jeromy Streets"></a> | **Jeromy Streets (halverneus)**<br>Creó y mantiene [org.kde.video](https://github.com/Sparky-OS/org.kde.video), el fondo de pantalla de vídeo y la pantalla de bloqueo para KDE Plasma.<br>[![Seguir a Jeromy](https://img.shields.io/badge/Follow-halverneus-2777AD?style=flat-square&logo=github)](https://github.com/halverneus) |
| <a href="https://github.com/pedroalbanese"><img src="https://github.com/pedroalbanese.png?size=96" width="72" alt="Pedro F. Albanese"></a> | **Pedro F. Albanese (pedroalbanese)**<br>Mantiene [Sparky CA](https://github.com/Sparky-OS/sparky-ca) junto con Daniel, la herramienta que instala los certificados de ICP-Brasil y los mantiene al día, y escribió [e521](https://github.com/pedroalbanese/e521), la biblioteca para las firmas Ed521 que utiliza una raíz de ICP-Brasil.<br>[![Seguir a Pedro](https://img.shields.io/badge/Follow-pedroalbanese-2777AD?style=flat-square&logo=github)](https://github.com/pedroalbanese) |

**Versión:** Sparky Stereo OS 9 "Mashtabba", basada en Debian 14 "Forky", solo KDE Plasma.

Todas las personas en cuyo trabajo se apoya esta edición, por su nombre: [ATTRIBUTIONS.md](../ATTRIBUTIONS.md).

**Agradecimiento especial:**
- **David Fattal**, cofundador de Leia y mantenedor de DisplayXR, por su aliento, su tiempo y su esfuerzo, y por probar nuestro escritorio en las pantallas 3D que construye.
- **Milton Ponson** y **Christoph Dorn**, los apoyos de Daniel en el grupo PM-KR del W3C, cada miembro de ese grupo, y **Dave Raggett**, **Ian Jacobs** y **Chris Needham** del W3C, que abrieron sus puertas a este trabajo.
- **Tim Berners-Lee** y todas las personas que construyeron Internet, capa a capa, y la regalaron al mundo.
- El equipo de **Foottroller**, por abrir la puerta a caminar en VR con los propios pies en Linux.
- **Eric Allard**, el ingeniero que dio vida a Johnny 5 en *Short Circuit*; los guionistas de la película, **S. S. Wilson** y **Brent Maddock**; y su música, de **El DeBarge**, **Peter Wolf**, **Ina Wolf** y **David Shire**, que sonó muchas veces mientras se construía esta edición.

**Cítelo:** [![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.23309024.svg)](https://doi.org/10.5281/zenodo.23309024)

**Dele una estrella:** [![GitHub stars](https://img.shields.io/github/stars/Sparky-OS/sparky-stereo-os?style=flat-square&logo=github&label=Stars)](https://github.com/Sparky-OS/sparky-stereo-os/stargazers) ⭐ Si Sparky Stereo OS le resulta útil, una estrella ayuda a otras personas a encontrarlo.

**Apóyelo:** [![Patrocinar a Daniel](https://img.shields.io/badge/Sponsor-danielcamposramos-EA4AAA?style=flat-square&logo=githubsponsors)](https://github.com/sponsors/danielcamposramos) [![Donar a SparkyLinux](https://img.shields.io/badge/Donate-SparkyLinux-2777AD?style=flat-square)](https://sparkylinux.org/donate/) Patrocinar a Daniel financia esta edición, y una donación a SparkyLinux apoya la distribución de Paweł, la base sobre la que está construida.

<a href="https://sourceforge.net/p/sparkyos/"><picture><source media="(prefers-color-scheme: dark)" srcset="https://sourceforge.net/sflogo.php?type=18&amp;group_id=3189517"><img alt="SparkyOS en SourceForge" src="https://sourceforge.net/sflogo.php?type=17&amp;group_id=3189517" width="200"></picture></a>

<a id="licence"></a>
## Licencia

Los documentos están bajo la [licencia Creative Commons Atribución 4.0 Internacional](https://creativecommons.org/licenses/by/4.0/) (CC BY 4.0): compártalos y adáptelos, dando crédito a Sparky Stereo OS.

> "La información es poder. Pero como todo poder, hay quienes quieren quedárselo para sí mismos."
> — Aaron Swartz, [*Guerilla Open Access Manifesto*](https://archive.org/details/GuerillaOpenAccessManifesto) (julio de 2008)

Los scripts bajo `docs/first-runs/` y las herramientas bajo `tools/` son código y están bajo la GNU General Public License, versión 2 o posterior (GPL-2.0-or-later); véase [LICENSE-GPL-2.0](../LICENSE-GPL-2.0).

HDMI®, HDMI® High-Definition Multimedia Interface and the HDMI® Logo are trademarks or registered trademarks of HDMI Licensing Administrator, Inc.
