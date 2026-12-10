#!/usr/bin/python3
"""welcome-page.py RECIPE: the Welcome's wallpaper page (extra-pages/03-ChangingWallpaper.qml) says what Stereo Variety
0.9.2-1+stereo3d3 does (rows 677, 676, 980): three minutes, online sources on, no question at first start, a metered
connection holds downloads. The page's English text and its nine translations (po/*.po, the .pot) are replaced; each
translation quotes Variety's own labels as Variety's catalogues have them (pt_BR's new "a cada", zh_TW's new label)."""
import os
import re
import sys

R = sys.argv[1]
QML = os.path.join(R, "extra-pages/03-ChangingWallpaper.qml")
OLD_START = "Stereo Variety changes the wallpaper by itself while it runs, every five minutes."
NEW = ("Stereo Variety changes the wallpaper by itself, every three minutes, and starts by itself at every login. The first "
	"time, it asks nothing: its online sources are already ticked in its Preferences, beside the folders of this computer "
	"where wallpapers are kept.<nl/><nl/>On a metered connection it downloads nothing: it keeps changing with the pictures "
	"of this computer and the ones it already saved, and downloads again by itself once the connection is no longer "
	"metered.<nl/><nl/>To keep the picture you have, untick “Change wallpaper every” in its Preferences. To stop Variety, "
	"untick “Start Variety when the computer starts” there too: it does not start again at the next login.")
T = {
	"pl": "Stereo Variety samo zmienia tapetę co trzy minuty i samo uruchamia się przy każdym logowaniu. Za pierwszym razem o nic nie pyta: jego źródła internetowe są już zaznaczone w jego Preferencjach, obok folderów tego komputera, w których są tapety.<nl/><nl/>Przy połączeniu taryfowym niczego nie pobiera: dalej zmienia tapetę obrazami z tego komputera i tymi, które już zapisało, a pobieranie wznawia samo, gdy połączenie przestanie być taryfowe.<nl/><nl/>Aby zachować obecny obraz, odznacz „Zmieniaj tapetę co” w jego Preferencjach. Aby zatrzymać Variety, odznacz tam także „Uruchom Variety wraz z systemem”: przy następnym logowaniu już się nie uruchomi.",
	"pt_BR": "O Stereo Variety muda o papel de parede sozinho a cada três minutos e abre sozinho a cada login. Na primeira vez ele não pergunta nada: suas fontes on-line já vêm marcadas nas Preferências do Variety, ao lado das pastas deste computador onde ficam os papéis de parede.<nl/><nl/>Em uma conexão limitada ele não baixa nada: continua mudando com as imagens deste computador e as que já salvou, e volta a baixar sozinho quando a conexão deixa de ser limitada.<nl/><nl/>Para ficar com a imagem atual, desmarque “Troque o papel de parede a cada” nas Preferências. Para parar o Variety, desmarque também ali “Inicie Variety em conjunto com o computador”: ele não abre de novo no próximo login.",
	"fr": "Stereo Variety change le fond d'écran de lui-même toutes les trois minutes et démarre de lui-même à chaque connexion. La première fois, il ne demande rien : ses sources en ligne sont déjà cochées dans ses Préférences, à côté des dossiers de cet ordinateur où se trouvent les fonds d'écran.<nl/><nl/>Sur une connexion limitée, il ne télécharge rien : il continue de changer avec les images de cet ordinateur et celles qu'il a déjà enregistrées, et télécharge de nouveau de lui-même dès que la connexion n'est plus limitée.<nl/><nl/>Pour garder l'image actuelle, décochez « Changer le fond d'écran toutes les » dans ses Préférences. Pour arrêter Variety, décochez aussi « Lancer Variety au démarrage » : il ne démarre plus à la connexion suivante.",
	"de": "Stereo Variety wechselt das Hintergrundbild von selbst alle drei Minuten und startet bei jeder Anmeldung von selbst. Beim ersten Mal fragt es nichts: Seine Online-Quellen sind in seinen Einstellungen bereits angekreuzt, neben den Ordnern dieses Rechners, in denen Hintergrundbilder liegen.<nl/><nl/>Bei einer getakteten Verbindung lädt es nichts herunter: Es wechselt weiter mit den Bildern dieses Rechners und den bereits gespeicherten und lädt von selbst wieder herunter, sobald die Verbindung nicht mehr getaktet ist.<nl/><nl/>Um das aktuelle Bild zu behalten, entfernen Sie in seinen Einstellungen das Häkchen bei „Wechsel des Hintergrundbildes alle“. Um Variety zu beenden, entfernen Sie dort auch das Häkchen bei „Variety mit dem Rechner starten“: Bei der nächsten Anmeldung startet es nicht mehr.",
	"es": "Stereo Variety cambia el fondo de pantalla por sí solo cada tres minutos y se inicia por sí solo en cada inicio de sesión. La primera vez no pregunta nada: sus fuentes en línea ya están marcadas en sus Preferencias, junto a las carpetas de este equipo donde se guardan los fondos de pantalla.<nl/><nl/>En una conexión de uso medido no descarga nada: sigue cambiando con las imágenes de este equipo y las que ya guardó, y vuelve a descargar por sí solo cuando la conexión deja de ser de uso medido.<nl/><nl/>Para conservar la imagen actual, desmarque «Cambiar el fondo de pantalla cada» en sus Preferencias. Para detener Variety, desmarque también allí «Iniciar Variety cuando arranque el equipo»: no volverá a iniciarse en el siguiente inicio de sesión.",
	"ja": "Stereo Variety は 3 分ごとに壁紙をひとりでに変え、ログインのたびにひとりでに起動します。初回は何も尋ねません。オンラインのソースは、壁紙が置かれているこのコンピューター上のフォルダーと並んで、Variety の「設定」ですでにチェックが入っています。<nl/><nl/>従量制の接続では何もダウンロードしません。このコンピューターの画像と保存済みの画像で壁紙を変え続け、接続が従量制でなくなると、ひとりでにダウンロードを再開します。<nl/><nl/>今の画像のままにするには、「設定」で「壁紙を次の間隔で更新」のチェックを外します。Variety を止めるには、そこで「Variety を自動的に起動」のチェックも外します。次のログインからは起動しません。",
	"ko": "Stereo Variety는 3분마다 배경화면을 스스로 바꾸고, 로그인할 때마다 스스로 시작합니다. 처음에는 아무것도 묻지 않습니다. 온라인 소스는 배경화면이 있는 이 컴퓨터의 폴더와 함께 Variety의 기본 설정에 이미 체크되어 있습니다.<nl/><nl/>종량제 연결에서는 아무것도 다운로드하지 않습니다. 이 컴퓨터의 그림과 이미 저장한 그림으로 계속 바꾸고, 연결이 더 이상 종량제가 아니면 스스로 다시 다운로드합니다.<nl/><nl/>지금 그림을 유지하려면 기본 설정에서 “배경화면을 바꾸는 주기”의 체크를 해제하십시오. Variety를 멈추려면 그곳에서 “컴퓨터를 시작할 때 버라이어티 실행하기”의 체크도 해제하십시오. 다음 로그인부터는 시작하지 않습니다.",
	"zh_CN": "Stereo Variety 每三分钟自动更换一次壁纸，并在每次登录时自动启动。第一次启动时它不会询问任何问题：它的在线来源已在其“首选项”中勾选，与这台计算机上存放壁纸的文件夹并列。<nl/><nl/>在按流量计费的连接上，它不下载任何内容：它会继续使用这台计算机上的图片和已保存的图片更换壁纸，连接不再按流量计费时会自动恢复下载。<nl/><nl/>要保留当前的图片，请在“首选项”中取消勾选“切换壁纸每”。要停止 Variety，也请在那里取消勾选“启动时同时启动Variety”：下次登录时它就不会再启动。",
	"zh_TW": "Stereo Variety 每三分鐘自動更換一次桌布，並在每次登入時自動啟動。第一次啟動時它不會詢問任何問題：它的線上來源已在其「Preferences」中勾選，與這台電腦上存放桌布的資料夾並列。<nl/><nl/>在計量付費的連線上，它不下載任何內容：它會繼續使用這台電腦上的圖片和已儲存的圖片更換桌布，連線不再計量付費時會自動恢復下載。<nl/><nl/>要保留目前的圖片，請在「Preferences」中取消勾選「更換桌布，每隔」。要停止 Variety，也請在那裡取消勾選「Start Variety when the computer starts」：下次登入時它就不會再啟動。",
}


def esc(t):
	return t.replace("\\", "\\\\").replace('"', '\\"')


HEADER = """// Stereo Variety, written only from what the package does (variety 0.9.2-1+stereo3d3+lc1, rows 677, 676, 980):
// - a new account starts it at its first login (/etc/skel/.config/autostart/variety.desktop) and its first start asks
//   nothing (data/config/variety.conf: first_run_dialogs = False); it changes the wallpaper at start and every 180 s;
// - its sources: the folders where Debian and KDE put wallpapers, and every online source that needs no setting, ticked;
// - while NetworkManager says the connection is metered it downloads nothing and says so once; afterwards it downloads
//   again by itself (VarietyWindow.watch_metered);
// - "Change wallpaper every" and "Start Variety when the computer starts" are in its Preferences, the window the button
//   opens (variety --preferences). Its own words are quoted as its catalogues have them in each language.
"""
q = open(QML, encoding="utf8").read()
m = re.search(r'"(' + re.escape(OLD_START) + r'[^"]*)"\)', q)
if m:
	old = m.group(1)
	q = q.replace(old, NEW)
	start = q.index("// Stereo Variety, written only")
	end = q.index("// The page's condition")
	q = q[:start] + HEADER + q[end:]
	open(QML, "w", encoding="utf8").write(q)
ENTRY = re.compile(r'(?m)^msgid ((?:"[^\n]*"\n)+)msgstr ((?:"[^\n]*"\n)+)')


def joined(block):
	return "".join(re.findall(r'"((?:[^"\\]|\\.)*)"', block)).replace('\\"', '"').replace("\\\\", "\\")


changed = 0
for name in sorted(os.listdir(os.path.join(R, "po"))):
	path = os.path.join(R, "po", name)
	s = open(path, encoding="utf8").read()
	for m in ENTRY.finditer(s):
		mid = joined(m.group(1))
		if mid.startswith(OLD_START) or mid == NEW:
			tr = "" if name.endswith(".pot") else T[name[:-3]]
			s = s[:m.start()] + 'msgid "%s"\nmsgstr "%s"\n' % (esc(NEW), esc(tr)) + s[m.end():]
			changed += 1
			break
	else:
		raise SystemExit("entry not found in " + name)
	open(path, "w", encoding="utf8").write(s)
print("page and", changed, "catalogues set")
