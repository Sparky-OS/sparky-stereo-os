# Stereo Werkkzeug: procedural textures, with AI partners

[English](stereo-werkkzeug.en.md) · [Polski](stereo-werkkzeug.pl.md) · [Português (Brasil)](stereo-werkkzeug.pt-BR.md) · [Français](stereo-werkkzeug.fr.md) · [Deutsch](stereo-werkkzeug.de.md) · [Español](stereo-werkkzeug.es.md) · [日本語](stereo-werkkzeug.ja.md) · [한국어](stereo-werkkzeug.ko.md) · [简体中文](stereo-werkkzeug.zh-CN.md) · [繁體中文](stereo-werkkzeug.zh-TW.md)

**Short version:** install Stereo Werkkzeug from Stereo APTus, start it from the Application Menu under Graphics, and either build a texture from operators or let the program find the operators for a picture you choose; then see the texture's relief on a sphere, in 3D on a 3D screen.

Stereo Werkkzeug is Sparky Stereo OS's texture editor, built on werkkzeug3, the tool Farbrausch made their demos and .kkrieger with.
A texture is a short procedure, a few operators that draw it, instead of a picture: it stays small, it has no size of its own, and every step can be changed later.
AI partners can work on the same project with you, in the way you choose.

## Install it

1. Open **Stereo APTus** from the Application Menu (System). It asks for your password, then reads what every package source offers before its window opens, which can take some minutes.
2. In **Stereo players, editors and tools**, find **Stereo Werkkzeug**. The card says what will be downloaded and how much room it takes before you install.
3. Click **Install**.

From a terminal it is `sudo apt install stereo-werkkzeug`.

## Start it

Open the Application Menu, then **Graphics**, then **Stereo Werkkzeug**, or type "Werkkzeug" in the menu's search field.

![The Application Menu with Graphics open on Stereo Werkkzeug](images/stereo-werkkzeug/menu.jpg)

The first time an AI partner connects, the program asks how partners should work on your projects (below); until you answer, a partner can read and draw your project but not change it.

## Make a texture

- **File > New from an Example** opens a finished texture to take apart, or **File > Open** opens a werkkzeug3 project (`.k`).
- **Edit > Add an Operator…** adds a step; each operator's values are in the parameters panel, and every change can be undone.

## Let the program find a texture for a picture

1. **Edit > Fit a Picture…**, then choose a picture. The **Fit a Picture** panel says its name and size.
2. **How to Fit…** opens **How to Fit the Picture**. Its last row, **The picture shows**, is where you say what is in the picture: a brick wall (the bricks popped, a rounded step into the mortar) or bark (fissures sunk, knots popped); the kind decides how the relief is read. The other rows can stay as they are.
3. **OK**, then **Fit the Picture**. The program reads the picture's pixels and lays operators that draw a picture like it, on a page of its own (a 512 × 512 brick photograph took about 10 seconds). Every operator can be changed, and **Undo** walks back step by step.

![How to Fit the Picture, with "A brick wall" chosen](images/stereo-werkkzeug/how-to-fit.jpg)

![The fitted brick wall: its page of operators and the journal of the two fit steps](images/stereo-werkkzeug/fitted.jpg)

## See it in 3D

- **View > Show the Picture On > A Sphere** (or a plane or a cube) shows the texture on a lit object with its relief.
- **3D > Show in 3D**, marked from the start, shows the preview with a picture for each eye, inside the window; unmark it to see one picture.
- **3D > Display Settings…** opens the desktop's Display Settings, where each screen's 3D is turned on and its format, eye order and depth are set. Stereo Werkkzeug hands both eyes to the desktop; the screen's format is the desktop's.
- **3D > Render Resolution per Eye** sets how many pixels each eye is drawn with.
- **File > Export the Stereo Picture…** writes both eyes to a stereo PNG (`.pns`).

![The brick texture on a sphere in the preview](images/stereo-werkkzeug/sphere.jpg)

## Save it

**File > Save** keeps the project as a werkkzeug3 project (`.k`): its pages and operators, not a picture, so it stays small and every step stays changeable.
When you close the window with changes not saved, the program asks whether to save them.

## Work with an AI partner

An assistant that speaks the Model Context Protocol connects to the open window through the program's own tool:

```sh
swz-mcp --attach "$XDG_RUNTIME_DIR/stereo-werkkzeug.sock"
```

For Claude Code, for example: `claude mcp add stereo-werkkzeug -- swz-mcp --attach "$XDG_RUNTIME_DIR/stereo-werkkzeug.sock"`; other assistants have their own way of adding a server.

The first time, the program asks **How should AI partners work on your projects?**

![The question at a partner's first connection, with nothing chosen yet](images/stereo-werkkzeug/partner-question.jpg)

- **Apply and show:** a partner's change is made at once, under the partner's name, and shown; you undo it like any other step.
- **Suggest only:** a partner's change is kept as a suggestion until you take it.
- **Ask each time:** you are asked about each change, and the partner waits for your answer.

Your choice is kept, and you can change it at any time in **Settings > Configure Stereo Werkkzeug…**, page **AI Partners**.

`wz --help` and `swz-mcp --help` say how the program's commands are used, in your language; `man wz` has the manual (in English).

## Remove it

In Stereo APTus, the same card has **Uninstall**; from a terminal, `sudo apt purge stereo-werkkzeug`.
Your projects are your files and stay where you saved them.

## Credits

werkkzeug3 and its operators are by Farbrausch and .theprodukkt (Dierk Ohlerich, Fabian Giesen, Thomas Mahlke, Christoph Muetze, Tammo Hinrichs and Bastian Zuehlke), BSD licence; the edition's credits are in [ATTRIBUTIONS.md](../../ATTRIBUTIONS.md).
