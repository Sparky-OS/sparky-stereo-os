# Stereo Werkkzeug：與 AI 夥伴一起製作程序化紋理

[English](stereo-werkkzeug.en.md) · [Polski](stereo-werkkzeug.pl.md) · [Português (Brasil)](stereo-werkkzeug.pt-BR.md) · [Français](stereo-werkkzeug.fr.md) · [Deutsch](stereo-werkkzeug.de.md) · [Español](stereo-werkkzeug.es.md) · [日本語](stereo-werkkzeug.ja.md) · [한국어](stereo-werkkzeug.ko.md) · [简体中文](stereo-werkkzeug.zh-CN.md) · [繁體中文](stereo-werkkzeug.zh-TW.md)

**簡而言之：**從 Stereo APTus 安裝 Stereo Werkkzeug，在應用程式選單的「圖形」中啟動它，然後用運算子搭建紋理，或讓程式為您選的影像找出運算子；之後在球體上檢視紋理的浮雕，在 3D 螢幕上以 3D 顯示。

Stereo Werkkzeug 是 Sparky Stereo OS 的紋理編輯器，建立在 werkkzeug3 之上，Farbrausch 曾用這個工具製作其展示作品和 .kkrieger。
紋理不是一張影像，而是一段簡短的程序，也就是繪製它的幾個運算子：它保持很小，沒有固定尺寸，每一步之後都能修改。
AI 夥伴可以依您選擇的方式，與您在同一個專案上工作。
本頁的圖片顯示的是英文介面；粗體的名稱是程式在中文中顯示的名稱。

## 安裝

1. 從應用程式選單（**系統**）開啟 **Stereo APTus**。它會詢問您的密碼，並在開啟視窗之前讀取每個套件來源提供的內容，這可能需要幾分鐘。
2. 在 **立體播放器、編輯器和工具** 中找到 **Stereo Werkkzeug**。卡片會在安裝前說明將下載什麼以及佔用多少空間。
3. 按下 **安裝**。

在終端機中為 `sudo apt install stereo-werkkzeug`。

## 啟動

開啟 **應用程式選單**，然後依序選擇 **圖形** 和 **Stereo Werkkzeug**，或在選單的搜尋欄中輸入「Werkkzeug」。

![應用程式選單開啟「圖形」，顯示 Stereo Werkkzeug](images/stereo-werkkzeug/menu.jpg)

AI 夥伴第一次連線時，程式會詢問夥伴應如何處理您的專案（見下文）；在您回答之前，夥伴可以讀取和繪製您的專案，但不能修改它。

## 製作紋理

- **檔案 > 從範例新增** 開啟一個現成的紋理供拆解學習，**檔案 > 開啟…** 開啟一個 werkkzeug3 專案（`.k`）。
- **編輯 > 加入運算子…** 加入一個步驟；每個運算子的值在 **參數** 面板中，每處變更都可以復原。

## 讓程式為影像找出紋理

1. 選擇 **編輯 > 擬合影像…**，然後選一張影像。**擬合影像** 面板會顯示它的名稱和尺寸。
2. **如何擬合…** 開啟 **如何擬合影像**。最後一行 **影像所示** 用來說明影像中是什麼：磚牆（**磚牆：磚塊凸出，以圓角台階落入砂漿**）或樹皮（**樹皮：裂縫下沉，木節凸出**）；這個類別決定浮雕如何讀取。其他行可以保持不變。
3. 先按 **確定**，再按 **擬合這張影像**。程式讀取影像的像素，在獨立的頁面上放置能畫出相似影像的運算子（一張 512 × 512 的磚牆照片約用 10 秒）。每個運算子都可以修改，**復原** 會一步一步往回走。

![如何擬合影像，選取「磚牆」](images/stereo-werkkzeug/how-to-fit.jpg)

![擬合好的磚牆：它的運算子頁面，以及擬合兩個步驟的日誌](images/stereo-werkkzeug/fitted.jpg)

## 以 3D 檢視

- **檢視 > 把影像顯示在 > 球體**（或平面、立方體）把紋理連同浮雕顯示在受光照的物體上。
- **3D > 以 3D 顯示** 一開始就已勾選，它在視窗中以每隻眼各一張影像顯示預覽；取消勾選則看到一張影像。
- **3D > 顯示設定…** 開啟桌面的顯示設定，在那裡開啟每個螢幕的 3D，並設定其格式、眼睛順序和深度。Stereo Werkkzeug 把兩隻眼交給桌面；螢幕的格式由桌面負責。
- **3D > 每眼算繪解析度** 設定每隻眼用多少像素繪製。
- **檔案 > 匯出立體影像…** 把兩隻眼寫入立體 PNG（`.pns`）。

![預覽中貼在球體上的磚牆紋理](images/stereo-werkkzeug/sphere.jpg)

## 儲存

**檔案 > 儲存** 把專案儲存為 werkkzeug3 專案（`.k`）：儲存的是頁面和運算子，而不是影像，因此檔案很小，每一步都仍可修改。
如果關閉視窗時還有未儲存的變更，程式會詢問是否儲存。

## 與 AI 夥伴一起工作

使用 Model Context Protocol 的助理透過程式內建的工具連線到開啟的視窗：

```sh
swz-mcp --attach "$XDG_RUNTIME_DIR/stereo-werkkzeug.sock"
```

例如在 Claude Code 中：`claude mcp add stereo-werkkzeug -- swz-mcp --attach "$XDG_RUNTIME_DIR/stereo-werkkzeug.sock"`；其他助理有各自加入伺服器的方法。

第一次連線時，程式會問 **AI 夥伴應如何在您的專案上工作？**

![夥伴第一次連線時的問題，尚未選擇任何方式](images/stereo-werkkzeug/partner-question.jpg)

- **套用並顯示：**夥伴的變更會立即以夥伴的名字進行並顯示出來；您可以像復原其他步驟一樣復原它。
- **僅建議：**夥伴的變更作為建議保留，直到您接受為止。
- **每次詢問：**每處變更都會詢問您，夥伴會等待您的答覆。

您的選擇會被保存，隨時可以在 **設定 > 設定 Stereo Werkkzeug…** 的 **AI 夥伴** 頁面中變更。

`wz --help` 和 `swz-mcp --help` 會用中文說明程式指令的用法；`man wz` 中有手冊（英文）。

## 移除

在 Stereo APTus 中，同一張卡片上有 **解除安裝**；在終端機中為 `sudo apt purge stereo-werkkzeug`。
您的專案是您自己的檔案，會留在您儲存的位置。

## 致謝

werkkzeug3 及其運算子出自 Farbrausch 和 .theprodukkt（Dierk Ohlerich、Fabian Giesen、Thomas Mahlke、Christoph Muetze、Tammo Hinrichs 和 Bastian Zuehlke），採用 BSD 授權；本版本的致謝見 [ATTRIBUTIONS.md](../../ATTRIBUTIONS.md)。
