# Stereo Werkkzeug: texturas procedurales, con compañeros de IA

[English](stereo-werkkzeug.en.md) · [Polski](stereo-werkkzeug.pl.md) · [Português (Brasil)](stereo-werkkzeug.pt-BR.md) · [Français](stereo-werkkzeug.fr.md) · [Deutsch](stereo-werkkzeug.de.md) · [Español](stereo-werkkzeug.es.md) · [日本語](stereo-werkkzeug.ja.md) · [한국어](stereo-werkkzeug.ko.md) · [简体中文](stereo-werkkzeug.zh-CN.md) · [繁體中文](stereo-werkkzeug.zh-TW.md)

**En pocas palabras:** instale Stereo Werkkzeug desde Stereo APTus, ábralo desde el Menú de aplicaciones, en Gráficos, y construya una textura con operadores o deje que el programa encuentre los operadores para una imagen que usted elija; después vea el relieve de la textura sobre una esfera, en 3D en una pantalla 3D.

Stereo Werkkzeug es el editor de texturas de Sparky Stereo OS, construido sobre werkkzeug3, la herramienta con la que Farbrausch hizo sus demos y .kkrieger.
Una textura es un procedimiento corto, unos pocos operadores que la dibujan, en lugar de una imagen: sigue siendo pequeña, no tiene tamaño propio y cada paso se puede cambiar después.
Los compañeros de IA pueden trabajar con usted en el mismo proyecto, de la forma que usted elija.
Las imágenes de esta página muestran el programa en inglés; los nombres en negrita son los que muestra en español.

## Instalarlo

1. Abra **Stereo APTus** desde el Menú de aplicaciones (**Sistema**). Pide su contraseña y luego lee lo que ofrece cada fuente de paquetes antes de abrir su ventana, lo que puede tardar unos minutos.
2. En **Reproductores, editores y herramientas estéreo**, busque **Stereo Werkkzeug**. La tarjeta dice qué se va a descargar y cuánto espacio ocupa antes de instalar.
3. Pulse **Instalar**.

Desde un terminal es `sudo apt install stereo-werkkzeug`.

## Abrirlo

Abra el **Menú de aplicaciones**, luego **Gráficos** y **Stereo Werkkzeug**, o escriba "Werkkzeug" en el campo de búsqueda del menú.

![El Menú de aplicaciones con Gráficos abierto en Stereo Werkkzeug](images/stereo-werkkzeug/menu.jpg)

La primera vez que se conecta un compañero de IA, el programa pregunta cómo deben trabajar los compañeros en sus proyectos (más abajo); hasta que usted responda, un compañero puede leer y dibujar su proyecto, pero no cambiarlo.

## Hacer una textura

- **Archivo > Nuevo a partir de un ejemplo** abre una textura terminada para desmontarla, o **Archivo > Abrir…** abre un proyecto de werkkzeug3 (`.k`).
- **Editar > Añadir un operador…** añade un paso; los valores de cada operador están en el panel **Parámetros**, y todo cambio se puede deshacer.

## Dejar que el programa encuentre una textura para una imagen

1. **Editar > Ajustar una imagen…** y elija una imagen. El panel **Ajustar una imagen** dice su nombre y su tamaño.
2. **Cómo ajustar…** abre **Cómo ajustar la imagen**. Su última fila, **La imagen muestra**, es donde usted dice qué hay en la imagen: un muro de ladrillos (**Un muro de ladrillos: los ladrillos salientes, un escalón redondeado hacia el mortero**) o corteza (**Corteza: fisuras hundidas, nudos salientes**); el tipo decide cómo se lee el relieve. Las otras filas pueden quedarse como están.
3. **Aceptar** y luego **Ajustar la imagen**. El programa lee los píxeles de la imagen y coloca operadores que dibujan una imagen como ella, en una página propia (una foto de ladrillos de 512 × 512 tardó unos 10 segundos). Cada operador se puede cambiar, y **Deshacer** vuelve atrás paso a paso.

![Cómo ajustar la imagen, con "Un muro de ladrillos" elegido](images/stereo-werkkzeug/how-to-fit.jpg)

![El muro de ladrillos ajustado: su página de operadores y el diario de los dos pasos del ajuste](images/stereo-werkkzeug/fitted.jpg)

## Verlo en 3D

- **Ver > Mostrar la imagen sobre > Una esfera** (o un plano o un cubo) muestra la textura sobre un objeto iluminado con su relieve.
- **3D > Mostrar en 3D**, marcado desde el principio, muestra la vista previa con una imagen para cada ojo, dentro de la ventana; desmárquelo para ver una sola imagen.
- **3D > Configuración de pantalla…** abre la configuración de pantalla del escritorio, donde se activa el 3D de cada pantalla y se fijan su formato, el orden de los ojos y la profundidad. Stereo Werkkzeug entrega los dos ojos al escritorio; el formato de la pantalla es cosa del escritorio.
- **3D > Resolución de renderizado por ojo** fija con cuántos píxeles se dibuja cada ojo.
- **Archivo > Exportar la imagen estéreo…** escribe los dos ojos en un PNG estéreo (`.pns`).

![La textura de ladrillos sobre una esfera en la vista previa](images/stereo-werkkzeug/sphere.jpg)

## Guardarlo

**Archivo > Guardar** guarda el proyecto como proyecto de werkkzeug3 (`.k`): sus páginas y operadores, no una imagen, así que sigue siendo pequeño y cada paso sigue siendo modificable.
Si cierra la ventana con cambios sin guardar, el programa pregunta si debe guardarlos.

## Trabajar con un compañero de IA

Un asistente que habla el Model Context Protocol se conecta a la ventana abierta mediante la herramienta del propio programa:

```sh
swz-mcp --attach "$XDG_RUNTIME_DIR/stereo-werkkzeug.sock"
```

En Claude Code, por ejemplo: `claude mcp add stereo-werkkzeug -- swz-mcp --attach "$XDG_RUNTIME_DIR/stereo-werkkzeug.sock"`; otros asistentes tienen su propia forma de añadir un servidor.

La primera vez, el programa pregunta **¿Cómo deben trabajar los compañeros de IA en sus proyectos?**

![La pregunta en la primera conexión de un compañero, sin nada elegido todavía](images/stereo-werkkzeug/partner-question.jpg)

- **Aplicar y mostrar:** el cambio de un compañero se hace al momento, con el nombre del compañero, y se muestra; usted lo deshace como cualquier otro paso.
- **Solo sugerir:** el cambio de un compañero se guarda como sugerencia hasta que usted lo acepte.
- **Preguntar cada vez:** se le pregunta por cada cambio, y el compañero espera su respuesta.

Su elección se guarda, y puede cambiarla en cualquier momento en **Preferencias > Configurar Stereo Werkkzeug…**, página **Compañeros de IA**.

`wz --help` y `swz-mcp --help` dicen en español cómo se usan las órdenes del programa; `man wz` tiene el manual (en inglés).

## Quitarlo

En Stereo APTus, la misma tarjeta tiene **Desinstalar**; desde un terminal, `sudo apt purge stereo-werkkzeug`.
Sus proyectos son archivos suyos y quedan donde los guardó.

## Créditos

werkkzeug3 y sus operadores son de Farbrausch y .theprodukkt (Dierk Ohlerich, Fabian Giesen, Thomas Mahlke, Christoph Muetze, Tammo Hinrichs y Bastian Zuehlke), licencia BSD; los créditos de la edición están en [ATTRIBUTIONS.md](../../ATTRIBUTIONS.md).
