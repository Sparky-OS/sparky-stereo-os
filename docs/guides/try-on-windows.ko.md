# 사용 중인 Windows PC에서 사용해 보기

🇨🇦 [English](try-on-windows.en.md) · 🇧🇷 [Português](try-on-windows.pt-BR.md) · 🇵🇱 [Polski](try-on-windows.pl.md) · 🇫🇷 [Français](try-on-windows.fr.md) · 🇩🇪 [Deutsch](try-on-windows.de.md) · 🇲🇽 [Español](try-on-windows.es.md) · 🇯🇵 [日本語](try-on-windows.ja.md) · 🇰🇷 [한국어](try-on-windows.ko.md) · 🇨🇳 [简体中文](try-on-windows.zh-CN.md) · 🇭🇰 [繁體中文](try-on-windows.zh-TW.md)

**대상:** Windows PC와 USB 메모리가 있는 분이라면 누구나 아무것도 설치하지 않고 Windows를 바꾸지도 않으면서 열 단계로 자신의 화면에서 3D 데스크톱을 볼 수 있습니다.

Sparky Stereo OS는 USB 메모리에서 시작되며 USB 메모리와 메모리(RAM)에서 실행됩니다.
직접 설치 프로그램을 실행하지 않는 한 디스크의 어떤 것도 바꾸지 않으며, 세션에서 한 작업은 재시작 후 아무것도 남지 않습니다.
이 버전은 베타 1입니다: 누구나 사용해 볼 수 있으며, 다운로드 링크는 요청 시 제공합니다(3단계). 아래의 각 단계는 [자세한 가이드(영어)](beta1-install-classic-linux.en.md)에서 가져온 것으로, 모든 단계가 베타 1 이미지에서 실행되었습니다.

**먼저 안전한 방법. 그다음 3D.**

1. **BitLocker 복구 키를 저장하고 파일을 백업하세요.**
   많은 Windows PC는 사용자가 직접 켜지 않아도 디스크를 암호화하며, PC가 시작되는 방식이 바뀌면 Windows가 48자리 키를 요구할 수 있습니다.
   지금 바로 Microsoft 공식 페이지에서 키를 찾으세요: [BitLocker 복구 키 찾기](https://support.microsoft.com/ko-kr/windows/find-your-bitlocker-recovery-key-6b71ad27-0b89-ea08-f143-056f5ab347d6).
   **확인:** 이 PC뿐만 아니라 종이나 다른 기기에서도 키를 읽을 수 있어야 합니다.
2. **보안 부팅(Secure Boot)을 켜 둔 상태로 유지하세요.**
   보안 부팅(Secure Boot)은 서명된 시스템만 시작할 수 있도록 하는 PC 자체의 검사 기능입니다.
   펌웨어("BIOS") 설정은 아무것도 바꾸지 마세요: USB 메모리는 서명되어 있으며 보안 부팅이 켜진 상태에서 시작됩니다.
   보안 부팅을 끄면 다음 시작 시 Windows가 복구 키를 요구할 수 있습니다.
3. **다운로드를 요청하세요.**
   링크는 테스터에게 제공됩니다: [테스터 스레드](https://github.com/Sparky-OS/sparky-stereo-os/issues/83)에서 요청하고, 3D 화면이나 안경이 있다면 어떤 것을 가지고 있는지 알려 주세요.
4. **파일을 확인하세요.**
   이 과정으로 다운로드가 완전하고 변경되지 않았음을 확인할 수 있습니다.
   다운로드 폴더에서 명령 프롬프트(시작 메뉴에 `cmd` 입력)를 열고 `certutil -hashfile sparky-stereo-os-9-mashtabba-beta1-x86_64.iso SHA256`을 실행한 다음, 결과를 [자세한 가이드의 해시 값](beta1-install-classic-linux.en.md#1-download-and-check-the-image)과 비교하세요.
   **확인:** 모든 문자가 일치해야 합니다. 일치하지 않으면 다시 다운로드하세요.
5. **8 GB 이상의 USB 메모리에 기록하세요.**
   USB 메모리의 모든 내용이 지워집니다.
   USB 메모리에 이미지를 기록하는 무료 Windows 프로그램인 [Rufus](https://rufus.ie)에서 USB 메모리와 파일을 선택하고 시작(START)을 클릭한 뒤, 묻는 창이 나오면 "DD 이미지 모드로 쓰기"("Write in DD Image mode")를 선택하세요([Rufus 단계별 안내](beta1-install-classic-linux.en.md#rufus-in-dd-image-mode)).
   Rufus 자체는 저희 테스트에서 실행하지 않았습니다. DD 이미지 모드는 테스트한 도구와 똑같은 정확한 복사본을 만듭니다.
6. **다시 시작하고 USB 메모리를 선택하세요.**
   PC 전원을 켤 때 일회성 부팅 메뉴 키(많은 PC에서는 F12 또는 F11, ASUS 메인보드에서는 F8, 때로는 Esc)를 누르고, "UEFI:"로 시작하는 USB 메모리 항목을 선택하세요.
7. **"Sparky Stereo OS (live)"를 선택하세요.**

   ![USB 메모리의 부팅 메뉴](images/beta1/boot-menu-uefi.jpg)

   그러면 화면에 영어 두 줄, "error: bad shim loader signature."와 "The Sparky Stereo OS key is not enrolled: starting Debian's signed kernel instead."가 표시됩니다.
   두 줄 모두 첫 시도에서 예상되는 메시지이며 아무것도 고장 난 것이 아닙니다: 10초 기다리면 시스템이 시작됩니다.
8. **데스크톱을 기다리세요.**
   모든 내용을 USB 메모리에서 읽어 오므로 첫 시작에는 몇 분이 걸립니다.

   ![라이브 세션](images/beta1/live-desktop.jpg)

   **글자가 너무 작아서 읽기 어려우면:** 데스크톱을 마우스 오른쪽 버튼으로 클릭하고 Configure Display Settings(디스플레이 설정)를 선택한 다음 Scale(비율)을 높이세요.
9. **화면에 맞게 3D를 켜세요.**
   데스크톱을 마우스 오른쪽 버튼으로 클릭하고 Configure Display Settings(디스플레이 설정)를 선택하세요.
   모든 모니터에서 적청 안경을 쓰는 경우: Anaglyph(애너글리프, 적청 방식 3D의 이름)에 체크하고 Apply(적용)를 클릭한 뒤 "(anaglyph, modern screens)" 표시가 있는 해상도를 선택하세요.
   3D TV, 프로젝터 또는 3D 모니터를 쓰는 경우: "Other stereo formats"(기타 스테레오 형식)에 체크하고 Apply(적용)를 클릭한 뒤 Refresh rate(화면 주사율) 목록에서 화면의 형식을 선택하세요.
   둘 다 없으면 데스크톱은 일반 2D 데스크톱으로 유지됩니다.

   ![두 스위치가 있는 디스플레이 설정](images/beta1/display-settings.jpg)

   **확인:** "Keep display configuration?"(디스플레이 설정을 유지하시겠습니까?) 질문이 나타납니다. 화면이 올바르면 Keep(유지)을 클릭하고, 그렇지 않으면 10초 기다리면 자동으로 되돌아갑니다.
10. **둘러본 뒤 시스템을 종료하고 USB 메모리를 빼세요.**
    Gwenview에서 3D 사진을 열거나 Bino 또는 mpv에서 3D 영화를 열고, 한 창을 다른 창 위로 움직여 데스크톱 자체의 깊이를 확인해 보세요.
    시스템을 종료하고 USB 메모리를 빼면 Windows가 이전처럼 시작됩니다.

**방금 한 일:** USB 메모리에서 완전한 시스템을 실행했습니다.
디스크에는 아무것도 기록되지 않았고, USB 메모리도 세션의 내용을 기억하지 않습니다.

<a id="when-you-want-more"></a>
## 더 알고 싶을 때

한 페이지씩, 모두 [자세한 가이드(영어)](beta1-install-classic-linux.en.md)에 있습니다:

- **보안 부팅을 켠 채로 이 에디션 자체 커널과 NVIDIA 드라이버 사용하기:** [Sparky Stereo OS 키 등록](beta1-install-classic-linux.en.md#secure-boot-and-the-sparky-stereo-os-key), 컴퓨터당 한 번.
- **모든 3D 형식과 두 화면을 하나의 3D 쌍으로 사용하기:** [라이브 세션의 3D 데스크톱](beta1-install-classic-linux.en.md#5-the-3d-desktop-in-the-live-session).
- **Windows 옆에 설치하기:** [Windows에서 먼저 해야 할 일](beta1-install-classic-linux.en.md#7-installing-beside-windows), 그다음 설치 프로그램.
- **아직 작동하지 않는 점:** [베타 1의 알려진 문제](beta1-install-classic-linux.en.md#9-known-issues-of-beta-1).

<a id="why-step-1-comes-first"></a>
## 1단계가 먼저 오는 이유

아무도 선택하지 않았는데도 암호화가 켜져 있을 수 있습니다: Microsoft 영어 원문은 장치 암호화를 "Device Encryption is a Windows feature that enables BitLocker encryption automatically for the Operating System drive and fixed drives"라고 설명합니다([Device Encryption in Windows](https://support.microsoft.com/en-us/windows/device-encryption-in-windows-cf7e2b6f-3e70-4882-9532-18633605b7df)).
Windows는 암호화된 디스크의 키를 메인보드의 칩에 보관하며, 키가 저장될 때와 같은 방식으로 PC가 시작될 때만 그 키를 내어 줍니다.
Microsoft(영어 원문): "By default, BitLocker provides integrity protection for Secure Boot by utilizing the TPM PCR[7] measurement"([BitLocker countermeasures](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/countermeasures)).
Microsoft가 복구를 시작하는 사건으로 나열한 항목에는 "Changes to the boot manager"와 "On devices with TPM 1.2, changing the BIOS or firmware boot device order"가 포함됩니다([BitLocker recovery overview](https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/recovery-overview)).
키를 저장해 두었다면 복구 화면이 나와도 1분 입력하면 됩니다.
키가 없다면 그 디스크의 파일은 잃게 됩니다.

Sparky Stereo OS, Daniel Ramos의 SparkyLinux 에디션(Paweł "pavroo" Pijanowski 제작).
