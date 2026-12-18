# お使いの Windows PC で試す

🇨🇦 [English](try-on-windows.en.md) · 🇧🇷 [Português](try-on-windows.pt-BR.md) · 🇵🇱 [Polski](try-on-windows.pl.md) · 🇫🇷 [Français](try-on-windows.fr.md) · 🇩🇪 [Deutsch](try-on-windows.de.md) · 🇲🇽 [Español](try-on-windows.es.md) · 🇯🇵 [日本語](try-on-windows.ja.md) · 🇰🇷 [한국어](try-on-windows.ko.md) · 🇨🇳 [简体中文](try-on-windows.zh-CN.md) · 🇭🇰 [繁體中文](try-on-windows.zh-TW.md)

**対象：** Windows PC と USB メモリをお持ちの方。何もインストールせず、Windows も変更せずに、10 ステップでご自分の画面に 3D デスクトップを表示できます。

Sparky Stereo OS は USB メモリから起動し、USB メモリとメモリ（RAM）上で動作します。
ご自分でインストーラーを起動しない限りディスクには何も書き込まれず、セッション中に行った操作は再起動後に残りません。
これはベータ 1 です。どなたでもお試しいただけ、ダウンロードリンクはご依頼によりご案内します（ステップ 3）。以下の各手順は[詳細ガイド（英語）](beta1-install-classic-linux.en.md)から抜粋しており、同ガイドではすべての手順をベータ 1 のイメージで実行して確認しています。

**まず安全な準備。それから 3D。**

1. **BitLocker 回復キーを保存し、ファイルのバックアップを取ってください。**
   多くの Windows PC では誰かが有効にした覚えがなくてもディスクが暗号化されており、PC の起動方法が変わると Windows が 48 桁のキーを求めることがあります。
   今すぐ Microsoft の公式ページでキーを見つけてください：[BitLocker 回復キーの検索](https://support.microsoft.com/ja-jp/windows/find-your-bitlocker-recovery-key-6b71ad27-0b89-ea08-f143-056f5ab347d6)。
   **確認：** この PC の画面上だけでなく、紙または別の機器でキーを読める状態にしてください。
2. **セキュア ブート（Secure Boot）を有効のままにしてください。**
   セキュア ブート（Secure Boot）は、署名されたシステムのみを起動できるようにする PC 自身の検証機能です。
   ファームウェア（「BIOS」）の設定は何も変更しないでください。USB メモリは署名されており、セキュア ブートが有効のまま起動します。
   セキュア ブートを無効にすると、次回起動時に Windows が回復キーを求めることがあります。
3. **ダウンロードを依頼してください。**
   リンクはテスター向けにご案内しています。[テスター用スレッド](https://github.com/Sparky-OS/sparky-stereo-os/issues/81)で依頼し、お持ちの 3D 画面や眼鏡があればお知らせください。
4. **ファイルを確認してください。**
   これにより、ダウンロードが完全で改変されていないことを確認できます。
   ダウンロードしたフォルダーでコマンド プロンプト（スタート メニューで `cmd` と入力）を開き、`certutil -hashfile sparky-stereo-os-9-mashtabba-beta1-x86_64.iso SHA256` を実行して、[詳細ガイドのハッシュ値](beta1-install-classic-linux.en.md#1-download-and-check-the-image)と結果を比べてください。
   **確認：** すべての文字が一致することを確認します。一致しない場合は、もう一度ダウンロードしてください。
5. **容量 8 GB 以上の USB メモリに書き込んでください。**
   USB メモリ内のデータはすべて消去されます。
   USB メモリへの書き込みを行う無料の Windows プログラム [Rufus](https://rufus.ie) で USB メモリとファイルを選び、「スタート」（START）をクリックして、確認画面が出たら「DD イメージ モードで書き込む」（Write in DD Image mode）を選んでください（[Rufus の手順](beta1-install-classic-linux.en.md#rufus-in-dd-image-mode)）。
   Rufus 自体は私たちのテストでは実行していませんが、DD イメージ モードはテスト済みのツールとまったく同じ正確なコピーを作成します。
6. **再起動して USB メモリを選んでください。**
   PC の電源を入れた直後に一時起動メニューのキー（多くの PC では F12 または F11、ASUS 製マザーボードでは F8、機種によっては Esc）を押し、「UEFI:」で始まる USB メモリの項目を選んでください。
7. **「Sparky Stereo OS (live)」を選んでください。**

   ![USB メモリの起動メニュー](images/beta1/boot-menu-uefi.jpg)

   画面には続いて英語で 2 行、「error: bad shim loader signature.」と「The Sparky Stereo OS key is not enrolled: starting Debian's signed kernel instead.」が表示されます。
   どちらも初回起動時に想定された表示であり、故障ではありません。10 秒待つとシステムが起動します。
8. **デスクトップが表示されるまで待ってください。**
   すべてを USB メモリから読み込むため、初回起動には数分かかります。

   ![ライブセッション](images/beta1/live-desktop.jpg)

   **文字が小さすぎて読みにくい場合：** デスクトップを右クリックし、Configure Display Settings（ディスプレイを設定）を選んで Scale（スケール）を上げてください。
9. **お使いの画面で 3D を有効にしてください。**
   デスクトップを右クリックし、Configure Display Settings（ディスプレイを設定）を選びます。
   普通のモニターと赤・シアンの眼鏡を使う場合：Anaglyph（アナグリフ、赤・シアン方式の 3D の名称）にチェックを入れ、Apply（適用）をクリックして、「(anaglyph, modern screens)」と付いた解像度を選びます。
   3D テレビ、プロジェクター、または 3D モニターを使う場合：「Other stereo formats」（その他のステレオ形式）にチェックを入れ、Apply（適用）をクリックして、Refresh rate（リフレッシュレート）の一覧から画面の形式を選びます。
   どちらもない場合は、デスクトップは通常の 2D デスクトップのままです。

   ![2 つのスイッチがあるディスプレイ設定](images/beta1/display-settings.jpg)

   **確認：** 「Keep display configuration?」（ディスプレイの設定を保持しますか？）という確認が表示されます。表示が正しければ Keep（保持）をクリックします。正しくなければ、そのまま 10 秒待つと自動で元に戻ります。
10. **ひと通り試したら、シャットダウンして USB メモリを抜いてください。**
    Gwenview で 3D 写真を開いたり、Bino や mpv で 3D 映画を開いたりし、ウィンドウを別のウィンドウの上に動かしてデスクトップ自体の奥行きを見てみてください。
    シャットダウンして USB メモリを抜くと、Windows が以前と同じように起動します。

**いま行ったこと：** USB メモリから完全なシステムを実行しました。
ディスクには何も書き込まれておらず、USB メモリにもセッションの内容は一切残りません。

<a id="when-you-want-more"></a>
## さらに試したいとき

1 ページずつ、すべて[詳細ガイド（英語）](beta1-install-classic-linux.en.md)にあります：

- **セキュア ブートを有効のまま、このエディション独自のカーネルと NVIDIA ドライバーを使う：** [Sparky Stereo OS のキーを登録する](beta1-install-classic-linux.en.md#secure-boot-and-the-sparky-stereo-os-key)（コンピューターごとに 1 回）。
- **あらゆる 3D 形式と、2 台の画面を 1 組の 3D ペアとして使う方法：** [ライブセッションでの 3D デスクトップ](beta1-install-classic-linux.en.md#5-the-3d-desktop-in-the-live-session)。
- **Windows と並べてインストールする：** [まず Windows で行うこと](beta1-install-classic-linux.en.md#7-installing-beside-windows)、その後にインストーラーを実行します。
- **まだ動作しない点：** [ベータ 1 の既知の問題](beta1-install-classic-linux.en.md#9-known-issues-of-beta-1)。

<a id="why-step-1-comes-first"></a>
## なぜステップ 1 が最初なのか

誰も選んでいなくても暗号化が有効になっていることがあります。Microsoft は英語の原文で「Device Encryption is a Windows feature that enables BitLocker encryption automatically for the Operating System drive and fixed drives」と説明しています（[Device Encryption in Windows](https://support.microsoft.com/en-us/windows/device-encryption-in-windows-cf7e2b6f-3e70-4882-9532-18633605b7df)）。
Windows は暗号化されたディスクのキーをマザーボード上のチップに保存しており、キーを保存したときと同じ方法で PC が起動した場合にのみそのキーを解放します。
Microsoft（英語原文）：「By default, BitLocker provides integrity protection for Secure Boot by utilizing the TPM PCR[7] measurement」（[BitLocker countermeasures](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/countermeasures)）。
Microsoft が回復を起動する事象として挙げているものには、「Changes to the boot manager」および「On devices with TPM 1.2, changing the BIOS or firmware boot device order」が含まれます（[BitLocker recovery overview](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/recovery-overview)）。
キーを保存してあれば、回復画面が出ても 1 分ほど入力するだけで済みます。
キーがなければ、そのディスク上のファイルは失われます。

Sparky Stereo OS は、Paweł "pavroo" Pijanowski による SparkyLinux を基に Daniel Ramos が制作するエディションです。
