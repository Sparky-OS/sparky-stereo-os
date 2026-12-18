# 在你的 Windows 电脑上试用

🇨🇦 [English](try-on-windows.en.md) · 🇧🇷 [Português](try-on-windows.pt-BR.md) · 🇵🇱 [Polski](try-on-windows.pl.md) · 🇫🇷 [Français](try-on-windows.fr.md) · 🇩🇪 [Deutsch](try-on-windows.de.md) · 🇲🇽 [Español](try-on-windows.es.md) · 🇯🇵 [日本語](try-on-windows.ja.md) · 🇰🇷 [한국어](try-on-windows.ko.md) · 🇨🇳 [简体中文](try-on-windows.zh-CN.md) · 🇭🇰 [繁體中文](try-on-windows.zh-TW.md)

**适合**所有拥有 Windows 电脑和 U 盘的人：十个步骤，在你自己的屏幕上看到 3D 桌面，无需安装任何东西，也不会改动 Windows。

Sparky Stereo OS 从 U 盘启动，并从 U 盘和内存中运行。
除非你自己启动安装程序，否则它不会改动你硬盘上的任何内容；你在会话中所做的一切在重启后都不会保留。
这是 beta 1：任何人都可以试用，下载链接可按请求获取（第 3 步）。下面的每一步都取自[完整指南（英文）](beta1-install-classic-linux.en.md)，每一步都在 beta 1 镜像上实际执行过。

**先走安全路径。再看 3D。**

1. **保存你的 BitLocker 恢复密钥，并备份你的文件。**
   许多 Windows 电脑会在没人手动开启的情况下自动加密磁盘，一旦电脑的启动方式发生变化，Windows 就可能要求输入 48 位密钥。
   现在就通过 Microsoft 的官方页面找到密钥：[查找 BitLocker 恢复密钥](https://support.microsoft.com/zh-cn/windows/find-your-bitlocker-recovery-key-6b71ad27-0b89-ea08-f143-056f5ab347d6)。
   **检查：**你能在纸上或另一台设备上读到这串密钥，而不仅仅是在这台电脑上。
2. **保持安全启动（Secure Boot）开启。**
   安全启动（Secure Boot）是电脑自带的检查机制，确保只有经过签名的系统才能启动。
   不要更改固件（“BIOS”）里的任何设置：这个 U 盘已经过签名，可以在安全启动开启的状态下启动。
   关闭安全启动可能导致 Windows 在下次启动时要求输入恢复密钥。
3. **索取下载链接。**
   下载链接发给测试者：在[测试者主题帖](https://github.com/Sparky-OS/sparky-stereo-os/issues/84)中提出请求，并说明你拥有哪款 3D 屏幕或眼镜（如果有的话）。
4. **校验文件。**
   这可以证明下载的文件完整且未被修改。
   在下载文件夹中打开命令提示符（在“开始”菜单中输入 `cmd`），运行 `certutil -hashfile sparky-stereo-os-9-mashtabba-beta1-x86_64.iso SHA256`，并将结果与[完整指南中的校验和](beta1-install-classic-linux.en.md#1-download-and-check-the-image)核对。
   **检查：**每一个字符都完全一致。如果不一致，请重新下载。
5. **写入一个容量至少 8 GB 的 U 盘。**
   U 盘上的所有内容都会被清除。
   在 [Rufus](https://rufus.ie)（一款用于写入 U 盘的免费 Windows 程序）中选择 U 盘和镜像文件，点击“开始”（START），在弹出询问时选择“以 DD 镜像模式写入”（Write in DD Image mode）（[Rufus 分步说明](beta1-install-classic-linux.en.md#rufus-in-dd-image-mode)）。
   我们的测试没有运行 Rufus 本身；DD 镜像模式写出的副本与我们测试过的工具写出的完全相同。
6. **重启并选择该 U 盘。**
   电脑开机时按下一次性启动菜单键（许多电脑是 F12 或 F11，华硕主板是 F8，有时是 Esc），选择以“UEFI:”开头的 U 盘启动项。
7. **选择“Sparky Stereo OS (live)”。**

   ![U 盘的启动菜单](images/beta1/boot-menu-uefi.jpg)

   随后屏幕会显示两行英文：“error: bad shim loader signature.”和“The Sparky Stereo OS key is not enrolled: starting Debian's signed kernel instead.”。
   这两行在首次试用时都在预期之内，没有任何故障：等待十秒，系统就会启动。
8. **等待进入桌面。**
   首次启动需要几分钟，因为所有内容都要从 U 盘读取。

   ![Live 会话](images/beta1/live-desktop.jpg)

   **如果文字太小看不清：**右键点击桌面，选择 Configure Display Settings（配置显示设置），然后调大 Scale（缩放率）。
9. **为你的屏幕开启 3D。**
   右键点击桌面并选择 Configure Display Settings（配置显示设置）。
   在任何显示器上使用红青眼镜：勾选 Anaglyph（红青立体，即红青方式 3D 的名称），点击 Apply（应用），然后选择标有“(anaglyph, modern screens)”的分辨率。
   使用 3D 电视、投影仪或 3D 显示器：勾选“Other stereo formats”（其他立体格式），点击 Apply（应用），然后在 Refresh rate（刷新率）列表中选择适合你屏幕的格式。
   如果两者都没有，桌面就保持为普通的 2D 桌面。

   ![带两个开关的显示配置](images/beta1/display-settings.jpg)

   **检查：**屏幕会出现“Keep display configuration?”（保留显示器配置吗？）的提示；如果画面正常，请点击 Keep（保留），或者等待十秒让它自动恢复原状。
10. **四处体验一下，然后关机并拔出 U 盘。**
    在 Gwenview 中打开一张 3D 照片，或在 Bino 或 mpv 中打开一部 3D 电影，把一个窗口拖到另一个窗口上方，看看桌面本身的深度效果。
    当你关机并拔出 U 盘后，Windows 会像之前一样启动。

**你刚刚完成的事：**你从 U 盘运行了一整套完整的系统。
你的硬盘没有被写入任何数据，U 盘也不会记住这次会话中的任何内容。

<a id="when-you-want-more"></a>
## 当你想了解更多

一次看一页，全部都在[完整指南（英文）](beta1-install-classic-linux.en.md)中：

- **在保持安全启动开启的同时使用本发行版自己的内核和 NVIDIA 驱动：**[注册 Sparky Stereo OS 密钥](beta1-install-classic-linux.en.md#secure-boot-and-the-sparky-stereo-os-key)，每台电脑只需一次。
- **所有 3D 格式，以及把两块屏幕组成一对 3D 输出：**[Live 会话中的 3D 桌面](beta1-install-classic-linux.en.md#5-the-3d-desktop-in-the-live-session)。
- **与 Windows 共存安装：**[先在 Windows 中要做的事](beta1-install-classic-linux.en.md#7-installing-beside-windows)，然后再运行安装程序。
- **目前还不能工作的部分：**[beta 1 的已知问题](beta1-install-classic-linux.en.md#9-known-issues-of-beta-1)。

<a id="why-step-1-comes-first"></a>
## 为什么第 1 步要放在最前面

即使没人主动开启，磁盘加密也可能已经处于开启状态：Microsoft 英文原文这样描述设备加密：“Device Encryption is a Windows feature that enables BitLocker encryption automatically for the Operating System drive and fixed drives”（[Device Encryption in Windows](https://support.microsoft.com/en-us/windows/device-encryption-in-windows-cf7e2b6f-3e70-4882-9532-18633605b7df)）。
Windows 会把加密磁盘的密钥保存在主板上的芯片里，并且只有在电脑按照保存密钥时的相同方式启动时才会释放它。
Microsoft（英文原文）：“By default, BitLocker provides integrity protection for Secure Boot by utilizing the TPM PCR[7] measurement”（[BitLocker countermeasures](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/countermeasures)）。
在 Microsoft 列出的触发恢复的事件中，包括“Changes to the boot manager”和“On devices with TPM 1.2, changing the BIOS or firmware boot device order”（[BitLocker recovery overview](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/recovery-overview)）。
保存了密钥的话，遇到恢复界面只需要花一分钟输入。
没有密钥的话，那块磁盘上的文件就会丢失。

Sparky Stereo OS，Daniel Ramos 的 SparkyLinux 发行版（SparkyLinux 由 Paweł "pavroo" Pijanowski 制作）。
