#!/usr/bin/python3
"""make-po-online.py PO_DIR: the Online Accounts strings of DriveSync in the edition's ten languages (English in the code).

Appends each entry a catalogue lacks to po/LANG.po for pl, pt_BR, fr, de, es, ja, ko, zh_CN and zh_TW. "Online Accounts"
is KDE's own name of the System Settings page in each language (kcm_kaccounts.desktop of kaccounts-integration 26.08.2).
Every {placeholder} of the English sentence must be in each translation; the script stops otherwise.
"""
import os
import re
import sys

LANGS = ['pl', 'pt_BR', 'fr', 'de', 'es', 'ja', 'ko', 'zh_CN', 'zh_TW']
T = {
'Your Google accounts in Online Accounts': ['Twoje konta Google w Kontach sieciowych', 'Suas contas Google em Contas online', 'Vos comptes Google dans Comptes en ligne', 'Ihre Google-Konten in Online-Konten', 'Tus cuentas de Google en Cuentas en línea', 'オンラインアカウントにある Google アカウント', '온라인 계정의 Google 계정', '在线账户中的 Google 账户', '線上帳號中的 Google 帳號'],
'No Google account in Online Accounts has DriveSync switched on.': ['Żadne konto Google w Kontach sieciowych nie ma włączonego DriveSync.', 'Nenhuma conta Google em Contas online está com o DriveSync ativado.', "Aucun compte Google dans Comptes en ligne n'a DriveSync activé.", 'Für kein Google-Konto in Online-Konten ist DriveSync eingeschaltet.', 'Ninguna cuenta de Google en Cuentas en línea tiene DriveSync activado.', 'オンラインアカウントに DriveSync がオンになっている Google アカウントはありません。', '온라인 계정에 DriveSync가 켜진 Google 계정이 없습니다.', '在线账户中没有启用 DriveSync 的 Google 账户。', '線上帳號中沒有啟用 DriveSync 的 Google 帳號。'],
'Open Online Accounts': ['Otwórz Konta sieciowe', 'Abrir Contas online', 'Ouvrir Comptes en ligne', 'Online-Konten öffnen', 'Abrir Cuentas en línea', 'オンラインアカウントを開く', '온라인 계정 열기', '打开在线账户', '開啟線上帳號'],
'Or sign in to DriveSync alone, in your browser:': ['Albo zaloguj się tylko w DriveSync, w przeglądarce:', 'Ou entre só no DriveSync, pelo navegador:', 'Ou connectez-vous à DriveSync seul, dans votre navigateur :', 'Oder melden Sie sich nur bei DriveSync an, im Browser:', 'O inicia sesión solo en DriveSync, en tu navegador:', 'または、ブラウザーで DriveSync だけにサインイン:', '또는 브라우저에서 DriveSync에만 로그인:', '或者在浏览器中仅为 DriveSync 登录：', '或在瀏覽器中僅為 DriveSync 登入：'],
'Online Accounts could not be opened.': ['Nie udało się otworzyć Kont sieciowych.', 'Não foi possível abrir Contas online.', "Impossible d'ouvrir Comptes en ligne.", 'Online-Konten konnten nicht geöffnet werden.', 'No se pudo abrir Cuentas en línea.', 'オンラインアカウントを開けませんでした。', '온라인 계정을 열 수 없습니다.', '无法打开在线账户。', '無法開啟線上帳號。'],
'Google refused the sign-in kept in Online Accounts. Remove the account there and add it again.': ['Google odrzuciło logowanie zapisane w Kontach sieciowych. Usuń tam konto i dodaj je ponownie.', 'O Google recusou a entrada guardada em Contas online. Remova a conta lá e adicione-a de novo.', 'Google a refusé la connexion conservée dans Comptes en ligne. Supprimez-y le compte puis ajoutez-le à nouveau.', 'Google hat die in Online-Konten gespeicherte Anmeldung abgelehnt. Entfernen Sie das Konto dort und fügen Sie es erneut hinzu.', 'Google rechazó el inicio de sesión guardado en Cuentas en línea. Quita la cuenta allí y vuelve a añadirla.', 'オンラインアカウントに保存されたサインインを Google が拒否しました。そこでアカウントを削除し、もう一度追加してください。', 'Google이 온라인 계정에 저장된 로그인을 거부했습니다. 그곳에서 계정을 제거한 다음 다시 추가하세요.', 'Google 拒绝了在线账户中保存的登录。请在那里移除该账户并重新添加。', 'Google 拒絕了線上帳號中保存的登入。請在那裡移除該帳號並重新新增。'],
'This Google account is no longer available to DriveSync in Online Accounts.': ['To konto Google nie jest już dostępne dla DriveSync w Kontach sieciowych.', 'Esta conta Google não está mais disponível para o DriveSync em Contas online.', "Ce compte Google n'est plus disponible pour DriveSync dans Comptes en ligne.", 'Dieses Google-Konto steht DriveSync in Online-Konten nicht mehr zur Verfügung.', 'Esta cuenta de Google ya no está disponible para DriveSync en Cuentas en línea.', 'この Google アカウントは、オンラインアカウントで DriveSync から利用できなくなりました。', '이 Google 계정은 더 이상 온라인 계정에서 DriveSync가 사용할 수 없습니다.', '此 Google 账户在在线账户中已不再供 DriveSync 使用。', '此 Google 帳號在線上帳號中已不再供 DriveSync 使用。'],
'This Google account is already connected in DriveSync.': ['To konto Google jest już połączone w DriveSync.', 'Esta conta Google já está conectada no DriveSync.', 'Ce compte Google est déjà connecté dans DriveSync.', 'Dieses Google-Konto ist in DriveSync bereits verbunden.', 'Esta cuenta de Google ya está conectada en DriveSync.', 'この Google アカウントはすでに DriveSync に接続されています。', '이 Google 계정은 이미 DriveSync에 연결되어 있습니다.', '此 Google 账户已在 DriveSync 中连接。', '此 Google 帳號已在 DriveSync 中連線。'],
'This account signs in through Online Accounts.': ['To konto loguje się przez Konta sieciowe.', 'Esta conta entra por meio de Contas online.', 'Ce compte se connecte par Comptes en ligne.', 'Dieses Konto meldet sich über Online-Konten an.', 'Esta cuenta inicia sesión a través de Cuentas en línea.', 'このアカウントはオンラインアカウント経由でサインインします。', '이 계정은 온라인 계정을 통해 로그인합니다.', '此账户通过在线账户登录。', '此帳號透過線上帳號登入。'],
'Google account no longer available': ['Konto Google nie jest już dostępne', 'Conta Google não está mais disponível', 'Compte Google plus disponible', 'Google-Konto nicht mehr verfügbar', 'Cuenta de Google ya no disponible', 'Google アカウントは利用できなくなりました', 'Google 계정을 더 이상 사용할 수 없음', 'Google 账户不再可用', 'Google 帳號已無法使用'],
'{account} is no longer available to DriveSync in Online Accounts. Its synchronization was stopped and removed; your local files were not changed.': ['Konto {account} nie jest już dostępne dla DriveSync w Kontach sieciowych. Jego synchronizacja została zatrzymana i usunięta; Twoje pliki lokalne nie zostały zmienione.', '{account} não está mais disponível para o DriveSync em Contas online. A sincronização dela foi parada e removida; seus arquivos locais não foram alterados.', "{account} n'est plus disponible pour DriveSync dans Comptes en ligne. Sa synchronisation a été arrêtée et supprimée ; vos fichiers locaux n'ont pas été modifiés.", '{account} steht DriveSync in Online-Konten nicht mehr zur Verfügung. Die Synchronisation wurde beendet und entfernt; Ihre lokalen Dateien wurden nicht verändert.', '{account} ya no está disponible para DriveSync en Cuentas en línea. Su sincronización se detuvo y se quitó; tus archivos locales no se modificaron.', '{account} は、オンラインアカウントで DriveSync から利用できなくなりました。同期は停止して削除しました。ローカルのファイルは変更していません。', '{account}은(는) 더 이상 온라인 계정에서 DriveSync가 사용할 수 없습니다. 동기화를 중지하고 제거했습니다. 로컬 파일은 변경되지 않았습니다.', '{account} 在在线账户中已不再供 DriveSync 使用。其同步已停止并移除；你的本地文件未被更改。', '{account} 在線上帳號中已不再供 DriveSync 使用。其同步已停止並移除；您的本機檔案未被變更。'],
'Synchronize folders with Google Drive': ['Synchronizuj foldery z Dyskiem Google', 'Sincronizar pastas com o Google Drive', 'Synchroniser des dossiers avec Google Drive', 'Ordner mit Google Drive synchronisieren', 'Sincronizar carpetas con Google Drive', 'フォルダーを Google ドライブと同期', 'Google 드라이브와 폴더 동기화', '将文件夹与 Google 云端硬盘同步', '將資料夾與 Google 雲端硬碟同步'],
}


def quote(text):
	return '"' + text.replace('\\', '\\\\').replace('"', '\\"') + '"'


def present(po, msgid):
	return re.search(r'^msgid ' + re.escape(quote(msgid)) + r'$', po, re.M) is not None


def main():
	root = sys.argv[1]
	for english, values in T.items():
		if len(values) != len(LANGS):
			sys.exit(f'{english!r}: {len(values)} translations')
		holes = set(re.findall(r'\{\w+\}', english))
		for lang, value in zip(LANGS, values):
			if set(re.findall(r'\{\w+\}', value)) != holes:
				sys.exit(f'{lang} {english!r}: placeholders differ')
	for i, lang in enumerate(LANGS):
		path = os.path.join(root, lang + '.po')
		po = open(path, encoding='utf-8').read()
		added = 0
		for english, values in T.items():
			if present(po, english):
				continue
			po = po.rstrip('\n') + '\n\nmsgid ' + quote(english) + '\nmsgstr ' + quote(values[i]) + '\n'
			added += 1
		open(path, 'w', encoding='utf-8').write(po)
		print(f'{lang}: {added} added')


main()
