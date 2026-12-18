# 在你的 Windows PC 上試用

🇨🇦 [English](try-on-windows.en.md) · 🇧🇷 [Português](try-on-windows.pt-BR.md) · 🇵🇱 [Polski](try-on-windows.pl.md) · 🇫🇷 [Français](try-on-windows.fr.md) · 🇩🇪 [Deutsch](try-on-windows.de.md) · 🇲🇽 [Español](try-on-windows.es.md) · 🇯🇵 [日本語](try-on-windows.ja.md) · 🇰🇷 [한국어](try-on-windows.ko.md) · 🇨🇳 [简体中文](try-on-windows.zh-CN.md) · 🇭🇰 [繁體中文](try-on-windows.zh-TW.md)

**適合**任何擁有 Windows PC 與 USB 隨身碟的人：十個步驟，在你自己的螢幕上看到 3D 桌面，無需安裝任何東西，也不會更動 Windows。

Sparky Stereo OS 從 USB 隨身碟啟動，並從隨身碟與記憶體中執行。
除非你自己啟動安裝程式，否則它不會更動你硬碟上的任何內容；你在工作階段中所做的一切在重新開機後都不會保留。
這是 beta 1：任何人都可以試用，下載連結可依請求提供（步驟 3）。以下的每一步都取自[完整指南（英文）](beta1-install-classic-linux.en.md)，每一步都已在 beta 1 映像檔上實際執行過。

**先走安全路線。再看 3D。**

1. **保存你的 BitLocker 修復金鑰，並備份你的檔案。**
   許多 Windows PC 會在沒人手動開啟的情況下自動加密磁碟，一旦 PC 的啟動方式出現變更，Windows 就可能要求輸入 48 位數的金鑰。
   現在就透過 Microsoft 的官方頁面找到這組金鑰：[尋找您的 BitLocker 修復金鑰](https://support.microsoft.com/zh-tw/windows/find-your-bitlocker-recovery-key-6b71ad27-0b89-ea08-f143-056f5ab347d6)。
   **檢查：**你能在紙上或另一台裝置上讀到這組金鑰，而不只是在這台 PC 上。
2. **保持安全開機（Secure Boot）開啟。**
   安全開機（Secure Boot）是 PC 自身的檢查機制，確保只有經過簽署的系統才能啟動。
   不要更動韌體（「BIOS」）中的任何設定：這支 USB 隨身碟已簽署，可在安全開機開啟的情況下啟動。
   關閉安全開機可能會讓 Windows 在下次啟動時要求輸入修復金鑰。
3. **索取下載連結。**
   下載連結提供給測試者：在[測試者討論串](https://github.com/Sparky-OS/sparky-stereo-os/issues/85)中提出請求，並說明你擁有哪款 3D 螢幕或眼鏡（如果有的話）。
4. **檢查檔案。**
   這可以證明下載的檔案完整且未遭更動。
   在下載資料夾中開啟命令提示字元（在「開始」功能表輸入 `cmd`），執行 `certutil -hashfile sparky-stereo-os-9-mashtabba-beta1-x86_64.iso SHA256`，並將結果與[完整指南中的雜湊值](beta1-install-classic-linux.en.md#1-download-and-check-the-image)比對。
   **檢查：**每一個字元都完全相同。若不相同，請重新下載。
5. **寫入容量至少 8 GB 的 USB 隨身碟。**
   隨身碟上的所有資料都會被清除。
   在 [Rufus](https://rufus.ie)（一款可寫入 USB 隨身碟的免費 Windows 程式）中選擇隨身碟與檔案，點擊「執行」（START），並在詢問時選擇「以 DD 映像模式寫入」（Write in DD Image mode）（[Rufus 逐步說明](beta1-install-classic-linux.en.md#rufus-in-dd-image-mode)）。
   我們的測試中並未實際執行 Rufus；DD 映像模式會產生與我們所測試工具完全相同的精確複本。
6. **重新啟動並選擇這支隨身碟。**
   在 PC 開機時按下一次性開機選單按鍵（許多 PC 為 F12 或 F11，華碩主機板為 F8，有時為 Esc），選擇以「UEFI:」開頭的隨身碟項目。
7. **選擇「Sparky Stereo OS (live)」。**

   ![USB 隨身碟的開機選單](images/beta1/boot-menu-uefi.jpg)

   接著畫面會顯示兩行英文：「error: bad shim loader signature.」與「The Sparky Stereo OS key is not enrolled: starting Debian's signed kernel instead.」。
   這兩行在初次試用時都是預期中的訊息，沒有任何故障：等待十秒，系統就會啟動。
8. **等待桌面出現。**
   初次啟動需要幾分鐘，因為所有內容都要從隨身碟讀取。

   ![Live 工作階段](images/beta1/live-desktop.jpg)

   **如果文字太小不好閱讀：**在桌面按右鍵，選擇 Configure Display Settings（顯示設定），並調高 Scale（比例）。
9. **為你的螢幕開啟 3D。**
   在桌面按右鍵並選擇 Configure Display Settings（顯示設定）。
   在任何螢幕上配戴紅青眼鏡：勾選 Anaglyph（紅青立體，即紅青式 3D 的名稱），點擊 Apply（套用），並選擇標記「(anaglyph, modern screens)」的解析度。
   使用 3D 電視、投影機或 3D 螢幕：勾選「Other stereo formats」（其他立體格式），點擊 Apply（套用），並在 Refresh rate（更新頻率）清單中選擇你螢幕的格式。
   兩者都沒有的話，桌面會維持為一般的 2D 桌面。

   ![帶有兩個開關的顯示設定](images/beta1/display-settings.jpg)

   **檢查：**畫面會出現「Keep display configuration?」（保留顯示器設定嗎？）的詢問；如果畫面正確，請點擊 Keep（保留），或等待十秒讓它自動回復。
10. **四處看看，然後關機並拔出隨身碟。**
    在 Gwenview 中開啟一張 3D 照片，或在 Bino 或 mpv 中開啟一部 3D 電影，並將一個視窗移到另一個視窗上方，看看桌面本身的深度。
    關機並拔出隨身碟後，Windows 會和以前一樣啟動。

**你剛才做的事：**你從隨身碟執行了一整套完整的系統。
你的磁碟沒有被寫入任何資料，隨身碟也不會記住這次工作階段中的任何內容。

<a id="when-you-want-more"></a>
## 當你想要更多

一次一頁，都在[完整指南（英文）](beta1-install-classic-linux.en.md)中：

- **在安全開機仍開啟的情況下，使用本版本自己的核心與 NVIDIA 驅動程式：**[註冊 Sparky Stereo OS 金鑰](beta1-install-classic-linux.en.md#secure-boot-and-the-sparky-stereo-os-key)，每台電腦只需一次。
- **各種 3D 格式，以及將兩部螢幕合為一組 3D 配對：**[Live 工作階段中的 3D 桌面](beta1-install-classic-linux.en.md#5-the-3d-desktop-in-the-live-session)。
- **與 Windows 並存安裝：**[先在 Windows 中要做的事](beta1-install-classic-linux.en.md#7-installing-beside-windows)，再執行安裝程式。
- **目前尚未運作的功能：**[beta 1 的已知問題](beta1-install-classic-linux.en.md#9-known-issues-of-beta-1)。

<a id="why-step-1-comes-first"></a>
## 為什麼步驟 1 排在最前面

即使沒有人主動選擇，加密也可能已經開啟：Microsoft 英文原文如此說明裝置加密：「Device Encryption is a Windows feature that enables BitLocker encryption automatically for the Operating System drive and fixed drives」（[Device Encryption in Windows](https://support.microsoft.com/en-us/windows/device-encryption-in-windows-cf7e2b6f-3e70-4882-9532-18633605b7df)）。
Windows 會將已加密磁碟的金鑰保存在主機板的晶片中，只有在 PC 以儲存金鑰當時的相同方式啟動時才會釋放金鑰。
Microsoft（英文原文）：「By default, BitLocker provides integrity protection for Secure Boot by utilizing the TPM PCR[7] measurement」（[BitLocker countermeasures](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/countermeasures)）。
Microsoft 列出的觸發修復的事件包括「Changes to the boot manager」與「On devices with TPM 1.2, changing the BIOS or firmware boot device order」（[BitLocker recovery overview](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/recovery-overview)）。
只要保存了金鑰，遇到修復畫面只需要花一分鐘輸入。
沒有金鑰的話，該磁碟上的檔案就會遺失。

Sparky Stereo OS 是 Daniel Ramos 的 SparkyLinux 版本（SparkyLinux 由 Paweł "pavroo" Pijanowski 製作）。
