#!/usr/bin/python3
"""catalogues.py PO_DIR: rows 677, 676, 980 in Stereo Variety's own catalogues (po/*.po and po/variety.pot).

Adds the new strings (the metered hold, the wallpaper type notice naming every type Variety can set, continuation 3)
in the nine translated languages, fixes pt_BR's
"Change wallpaper every " (it read "todo dia", every day, before a number and a unit), and gives zh_TW the interval
label and the "Filtering too strict?" notice it lacked. An entry already there is left alone; a fix replaces only the
msgstr it names. Translations are the lane's drafts (folder names on disk stay as they are: Downloaded, Fetched,
Favorites). Run twice, it changes nothing the second time.
"""
import os
import re
import sys

METERED_TITLE = "Downloads held"
METERED_BODY = ("The connection is metered, so Variety downloads nothing. The wallpaper keeps changing with pictures "
	"from your folders and the ones already saved (Downloaded, Fetched, Favorites). Downloads start again by themselves "
	"when the connection is no longer metered.")
TYPE_TITLE = "Wallpaper type"
TYPE_BODY = ("Variety can change the wallpaper only where the wallpaper type is %(types)s, and this desktop's wallpaper "
	"type is %(current)s.")
TYPE_USE = "Use %s"
TYPE_KEEP = "Keep %s"
TYPE_FAILED = "The wallpaper type could not be changed."
INTERVAL = "Change wallpaper every "
STRICT_TITLE = "Filtering too strict?"
STRICT_BODY = ('Variety is finding too few images that match your image filtering criteria. Please check if the settings '
	'in "Filtering" are correct.')

# continuation 3: the notice names every type Variety can set, joined as alternatives in the person's language
TYPE_OR = "%(first)s or %(second)s"
TYPE_LIST = "%(first)s, %(rest)s"
NEW = [METERED_TITLE, METERED_BODY, TYPE_TITLE, TYPE_BODY, TYPE_USE, TYPE_KEEP, TYPE_FAILED, TYPE_OR, TYPE_LIST]
JOIN = {
	"pl": ["%(first)s lub %(second)s", "%(first)s, %(rest)s"],
	"pt_BR": ["%(first)s ou %(second)s", "%(first)s, %(rest)s"],
	"fr": ["%(first)s ou %(second)s", "%(first)s, %(rest)s"],
	"de": ["%(first)s oder %(second)s", "%(first)s, %(rest)s"],
	"es": ["%(first)s o %(second)s", "%(first)s, %(rest)s"],
	"ja": ["%(first)s または %(second)s", "%(first)s、%(rest)s"],
	"ko": ["%(first)s 또는 %(second)s", "%(first)s, %(rest)s"],
	"zh_CN": ["%(first)s或%(second)s", "%(first)s、%(rest)s"],
	"zh_TW": ["%(first)s或%(second)s", "%(first)s、%(rest)s"],
}
T = {
	"pl": ["Pobieranie wstrzymane",
		"Połączenie jest taryfowe, więc Variety niczego nie pobiera. Tapeta nadal się zmienia, korzystając z obrazów z "
		"Twoich folderów i tych już zapisanych (Downloaded, Fetched, Favorites). Pobieranie wznowi się samo, gdy "
		"połączenie przestanie być taryfowe.",
		"Typ tapety",
		"Variety może zmieniać tapetę tylko tam, gdzie typ tapety to %(types)s, a typ tapety tego pulpitu to %(current)s.",
		"Użyj: %s", "Zachowaj: %s", "Nie udało się zmienić typu tapety."],
	"pt_BR": ["Downloads em espera",
		"A conexão é limitada, então o Variety não baixa nada. O papel de parede continua mudando com imagens das suas "
		"pastas e das que já foram salvas (Downloaded, Fetched, Favorites). Os downloads voltam sozinhos quando a conexão "
		"deixar de ser limitada.",
		"Tipo de papel de parede",
		"O Variety só consegue trocar o papel de parede onde o tipo de papel de parede é %(types)s, e o tipo de papel de "
		"parede desta área de trabalho é %(current)s.",
		"Usar %s", "Manter %s", "Não foi possível mudar o tipo de papel de parede."],
	"fr": ["Téléchargements suspendus",
		"La connexion est limitée, donc Variety ne télécharge rien. Le fond d'écran continue de changer avec les images de "
		"vos dossiers et celles déjà enregistrées (Downloaded, Fetched, Favorites). Les téléchargements reprennent "
		"d'eux-mêmes quand la connexion n'est plus limitée.",
		"Type de fond d'écran",
		"Variety ne peut changer le fond d'écran que là où le type de fond d'écran est %(types)s, et le type de fond "
		"d'écran de ce bureau est %(current)s.",
		"Utiliser %s", "Garder %s", "Le type de fond d'écran n'a pas pu être changé."],
	"de": ["Downloads angehalten",
		"Die Verbindung ist getaktet, daher lädt Variety nichts herunter. Das Hintergrundbild wechselt weiter mit Bildern "
		"aus Ihren Ordnern und den bereits gespeicherten (Downloaded, Fetched, Favorites). Die Downloads beginnen von "
		"selbst wieder, sobald die Verbindung nicht mehr getaktet ist.",
		"Hintergrundbildtyp",
		"Variety kann das Hintergrundbild nur dort wechseln, wo der Hintergrundbildtyp %(types)s ist, und der "
		"Hintergrundbildtyp dieser Arbeitsfläche ist %(current)s.",
		"%s verwenden", "%s behalten", "Der Hintergrundbildtyp konnte nicht geändert werden."],
	"es": ["Descargas en pausa",
		"La conexión es de uso medido, así que Variety no descarga nada. El fondo de pantalla sigue cambiando con imágenes "
		"de sus carpetas y de las ya guardadas (Downloaded, Fetched, Favorites). Las descargas vuelven a empezar por sí "
		"solas cuando la conexión deja de ser de uso medido.",
		"Tipo de fondo de pantalla",
		"Variety solo puede cambiar el fondo de pantalla donde el tipo de fondo de pantalla es %(types)s, y el tipo de "
		"fondo de pantalla de este escritorio es %(current)s.",
		"Usar %s", "Mantener %s", "No se pudo cambiar el tipo de fondo de pantalla."],
	"ja": ["ダウンロードを保留中",
		"従量制課金接続のため、Variety は何もダウンロードしません。壁紙はフォルダー内の画像と保存済みの画像 (Downloaded, "
		"Fetched, Favorites) で引き続き変わります。従量制課金接続でなくなると、ダウンロードは自動的に再開します。",
		"壁紙の種類",
		"Variety が壁紙を変更できるのは壁紙の種類が %(types)s の場合だけで、このデスクトップの壁紙の種類は %(current)s です。",
		"%s を使う", "%s のままにする", "壁紙の種類を変更できませんでした。"],
	"ko": ["다운로드 보류",
		"종량제 연결이므로 Variety는 아무것도 다운로드하지 않습니다. 배경화면은 폴더의 그림과 이미 저장된 그림(Downloaded, "
		"Fetched, Favorites)으로 계속 바뀝니다. 연결이 더 이상 종량제가 아니면 다운로드가 저절로 다시 시작됩니다.",
		"배경화면 종류",
		"Variety는 배경화면 종류가 %(types)s인 곳에서만 배경화면을 바꿀 수 있으며, 이 데스크톱의 배경화면 종류는 %(current)s입니다.",
		"%s 사용", "%s 유지", "배경화면 종류를 바꾸지 못했습니다."],
	"zh_CN": ["下载已暂停",
		"当前为按流量计费的连接，因此 Variety 不下载任何内容。壁纸会继续使用您文件夹中的图片和已保存的图片（Downloaded、Fetched、"
		"Favorites）更换。连接不再按流量计费时，下载会自动恢复。",
		"壁纸类型",
		"Variety 只能在壁纸类型为 %(types)s 的地方更换壁纸，而此桌面的壁纸类型为 %(current)s。",
		"使用 %s", "保留 %s", "无法更改壁纸类型。"],
	"zh_TW": ["下載已暫停",
		"目前為計量付費連線，因此 Variety 不會下載任何內容。桌布會繼續使用您資料夾中的圖片和已儲存的圖片（Downloaded、Fetched、"
		"Favorites）更換。連線不再計量付費時，下載會自動恢復。",
		"桌布類型",
		"Variety 只能在桌布類型為 %(types)s 的地方更換桌布，而此桌面的桌布類型為 %(current)s。",
		"使用 %s", "保留 %s", "無法變更桌布類型。"],
}
FIXES = {
	"pt_BR": {INTERVAL: "Troque o papel de parede a cada "},
}
ADDS = {
	"zh_TW": {INTERVAL: "更換桌布，每隔 ", STRICT_TITLE: "篩選條件太嚴格？",
		STRICT_BODY: "Variety 找到的符合您圖片篩選條件的圖片太少。請檢查「篩選」中的設定是否正確。"},
}


def q(text):
	return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


def entries(text):
	"""msgid -> (start, end) of its msgstr block, for single (non-plural) entries."""
	found = {}
	for m in re.finditer(r'(?m)^msgid ((?:"[^\n]*"\n)+)msgstr ((?:"[^\n]*"\n)+)', text):
		mid = "".join(re.findall(r'"((?:[^"\\]|\\.)*)"', m.group(1)))
		mid = mid.replace('\\"', '"').replace("\\\\", "\\")
		found[mid] = (m.start(2), m.end(2))
	return found


def block(mid, mstr):
	flag = "#, python-format\n" if "%" in mid else ""
	return "\n%smsgid %s\nmsgstr %s\n" % (flag, q(mid), q(mstr))


def main(po_dir):
	for lang, strs in T.items():
		path = os.path.join(po_dir, lang + ".po")
		text = open(path, encoding="utf8").read()
		have = entries(text)
		for mid, mstr in FIXES.get(lang, {}).items():
			if mid in have:
				a, b = have[mid]
				text = text[:a] + q(mstr) + "\n" + text[b:]
				have = entries(text)
		add = list(zip(NEW, strs + JOIN[lang])) + list(ADDS.get(lang, {}).items())
		for mid, mstr in add:
			if mid in have:
				a, b = have[mid]
				if "".join(re.findall(r'"(.*)"', text[a:b])) == "":
					text = text[:a] + q(mstr) + "\n" + text[b:]
					have = entries(text)
				continue
			text = text.rstrip("\n") + "\n" + block(mid, mstr)
			have = entries(text)
		open(path, "w", encoding="utf8").write(text)
	pot = os.path.join(po_dir, "variety.pot")
	text = open(pot, encoding="utf8").read()
	have = entries(text)
	for mid in NEW:
		if mid not in have:
			text = text.rstrip("\n") + "\n" + block(mid, "")
	open(pot, "w", encoding="utf8").write(text)


if __name__ == "__main__":
	main(sys.argv[1])
