# Stereo Werkkzeug：与 AI 伙伴一起制作程序化纹理

[English](stereo-werkkzeug.en.md) · [Polski](stereo-werkkzeug.pl.md) · [Português (Brasil)](stereo-werkkzeug.pt-BR.md) · [Français](stereo-werkkzeug.fr.md) · [Deutsch](stereo-werkkzeug.de.md) · [Español](stereo-werkkzeug.es.md) · [日本語](stereo-werkkzeug.ja.md) · [한국어](stereo-werkkzeug.ko.md) · [简体中文](stereo-werkkzeug.zh-CN.md) · [繁體中文](stereo-werkkzeug.zh-TW.md)

**简而言之：**从 Stereo APTus 安装 Stereo Werkkzeug，在应用程序菜单的“图像处理”中启动它，然后用操作符搭建纹理，或让程序为您选的图像找出操作符；之后在球体上查看纹理的浮雕，在 3D 屏幕上以 3D 显示。

Stereo Werkkzeug 是 Sparky Stereo OS 的纹理编辑器，建立在 werkkzeug3 之上，Farbrausch 曾用这个工具制作其演示作品和 .kkrieger。
纹理不是一张图像，而是一段简短的过程，即绘制它的几个操作符：它保持很小，没有固定尺寸，每一步之后都能修改。
AI 伙伴可以按您选择的方式，与您在同一个项目上工作。
本页的图片显示的是英文界面；粗体的名称是程序在中文中显示的名称。

## 安装

1. 从应用程序菜单（**系统**）打开 **Stereo APTus**。它会询问您的密码，并在打开窗口之前读取每个软件源提供的内容，这可能需要几分钟。
2. 在 **立体播放器、编辑器和工具** 中找到 **Stereo Werkkzeug**。卡片会在安装前说明将下载什么以及占用多少空间。
3. 点击 **安装**。

在终端中为 `sudo apt install stereo-werkkzeug`。

## 启动

打开 **应用程序菜单**，然后依次选择 **图像处理** 和 **Stereo Werkkzeug**，或在菜单的搜索框中输入“Werkkzeug”。

![应用程序菜单打开“图像处理”，显示 Stereo Werkkzeug](images/stereo-werkkzeug/menu.jpg)

AI 伙伴第一次连接时，程序会询问伙伴应如何处理您的项目（见下文）；在您回答之前，伙伴可以读取和绘制您的项目，但不能修改它。

## 制作纹理

- **文件 > 从示例新建** 打开一个现成的纹理供拆解学习，**文件 > 打开…** 打开一个 werkkzeug3 项目（`.k`）。
- **编辑 > 添加操作符…** 添加一个步骤；每个操作符的值在 **参数** 面板中，每处更改都可以撤销。

## 让程序为图像找出纹理

1. 选择 **编辑 > 拟合图像…**，然后选一张图像。**拟合图像** 面板会显示它的名称和尺寸。
2. **如何拟合…** 打开 **如何拟合图像**。最后一行 **图像所示** 用来说明图像中是什么：砖墙（**砖墙：砖块凸出，以圆角台阶落入砂浆**）或树皮（**树皮：裂缝下沉，木节凸出**）；这一类别决定浮雕如何读取。其他行可以保持不变。
3. 先点 **确定**，再点 **拟合这张图像**。程序读取图像的像素，在单独的页面上放置能画出相似图像的操作符（一张 512 × 512 的砖墙照片约用 10 秒）。每个操作符都可以修改，**撤销** 会一步一步往回走。

![如何拟合图像，选中“砖墙”](images/stereo-werkkzeug/how-to-fit.jpg)

![拟合好的砖墙：它的操作符页面，以及拟合两个步骤的日志](images/stereo-werkkzeug/fitted.jpg)

## 以 3D 查看

- **视图 > 把图像显示在 > 球体**（或平面、立方体）把纹理连同浮雕显示在受光照的物体上。
- **3D > 以 3D 显示** 一开始就已勾选，它在窗口中以每只眼各一张图像显示预览；取消勾选则看到一张图像。
- **3D > 显示设置…** 打开桌面的显示设置，在那里打开每个屏幕的 3D，并设置其格式、眼睛顺序和深度。Stereo Werkkzeug 把两只眼交给桌面；屏幕的格式由桌面负责。
- **3D > 每眼渲染分辨率** 设置每只眼用多少像素绘制。
- **文件 > 导出立体图像…** 把两只眼写入立体 PNG（`.pns`）。

![预览中贴在球体上的砖墙纹理](images/stereo-werkkzeug/sphere.jpg)

## 保存

**文件 > 保存** 把项目保存为 werkkzeug3 项目（`.k`）：保存的是页面和操作符，而不是图像，因此文件很小，每一步都仍可修改。
如果关闭窗口时还有未保存的更改，程序会询问是否保存。

## 与 AI 伙伴一起工作

使用 Model Context Protocol 的助手通过程序自带的工具连接到打开的窗口：

```sh
swz-mcp --attach "$XDG_RUNTIME_DIR/stereo-werkkzeug.sock"
```

例如在 Claude Code 中：`claude mcp add stereo-werkkzeug -- swz-mcp --attach "$XDG_RUNTIME_DIR/stereo-werkkzeug.sock"`；其他助手有各自添加服务器的方法。

第一次连接时，程序会问 **AI 伙伴应如何在您的项目上工作？**

![伙伴第一次连接时的问题，尚未选择任何方式](images/stereo-werkkzeug/partner-question.jpg)

- **应用并显示：**伙伴的更改会立即以伙伴的名字进行并显示出来；您可以像撤销其他步骤一样撤销它。
- **仅建议：**伙伴的更改作为建议保留，直到您接受为止。
- **每次询问：**每处更改都会询问您，伙伴会等待您的答复。

您的选择会被保存，随时可以在 **设置 > 配置 Stereo Werkkzeug…** 的 **AI 伙伴** 页面中更改。

`wz --help` 和 `swz-mcp --help` 会用中文说明程序命令的用法；`man wz` 中有手册（英文）。

## 移除

在 Stereo APTus 中，同一张卡片上有 **卸载**；在终端中为 `sudo apt purge stereo-werkkzeug`。
您的项目是您自己的文件，会留在您保存的位置。

## 致谢

werkkzeug3 及其操作符出自 Farbrausch 和 .theprodukkt（Dierk Ohlerich、Fabian Giesen、Thomas Mahlke、Christoph Muetze、Tammo Hinrichs 和 Bastian Zuehlke），采用 BSD 许可证；本版本的致谢见 [ATTRIBUTIONS.md](../../ATTRIBUTIONS.md)。
