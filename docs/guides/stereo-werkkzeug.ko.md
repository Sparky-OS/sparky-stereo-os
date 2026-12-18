# Stereo Werkkzeug: AI 파트너와 함께 만드는 절차적 텍스처

[English](stereo-werkkzeug.en.md) · [Polski](stereo-werkkzeug.pl.md) · [Português (Brasil)](stereo-werkkzeug.pt-BR.md) · [Français](stereo-werkkzeug.fr.md) · [Deutsch](stereo-werkkzeug.de.md) · [Español](stereo-werkkzeug.es.md) · [日本語](stereo-werkkzeug.ja.md) · [한국어](stereo-werkkzeug.ko.md) · [简体中文](stereo-werkkzeug.zh-CN.md) · [繁體中文](stereo-werkkzeug.zh-TW.md)

**요약:** Stereo APTus에서 Stereo Werkkzeug를 설치하고, 앱 메뉴의 그래픽에서 실행한 뒤, 연산자로 텍스처를 만들거나 고른 그림에 맞는 연산자를 프로그램이 찾게 합니다. 그다음 텍스처의 릴리프를 구 위에서, 3D 화면에서는 3D로 봅니다.

Stereo Werkkzeug는 Sparky Stereo OS의 텍스처 편집기로, Farbrausch가 데모와 .kkrieger를 만든 도구인 werkkzeug3 위에 만들어졌습니다.
텍스처는 그림이 아니라 짧은 절차, 즉 그것을 그리는 몇 개의 연산자입니다. 작게 유지되고, 정해진 크기가 없으며, 모든 단계를 나중에 바꿀 수 있습니다.
AI 파트너는 여러분이 고른 방식으로 같은 프로젝트에서 함께 작업할 수 있습니다.
이 페이지의 그림은 영어 화면입니다. 굵게 표시한 이름은 프로그램이 한국어로 보여 주는 이름입니다.

## 설치

1. 앱 메뉴(**시스템**)에서 **Stereo APTus**를 엽니다. 비밀번호를 묻고, 창을 열기 전에 각 패키지 소스가 제공하는 것을 읽으므로 몇 분 걸릴 수 있습니다.
2. **스테레오 플레이어, 편집기 및 도구**에서 **Stereo Werkkzeug**를 찾습니다. 카드에는 설치하기 전에 무엇을 내려받고 공간을 얼마나 쓰는지가 적혀 있습니다.
3. **설치**를 누릅니다.

터미널에서는 `sudo apt install stereo-werkkzeug`입니다.

## 실행

**앱 메뉴**를 열고 **그래픽**, **Stereo Werkkzeug**를 차례로 고르거나, 메뉴의 검색 칸에 "Werkkzeug"를 입력합니다.

![그래픽이 열려 Stereo Werkkzeug가 보이는 앱 메뉴](images/stereo-werkkzeug/menu.jpg)

AI 파트너가 처음 연결되면, 프로그램은 파트너가 여러분의 프로젝트에서 어떻게 작업할지 묻습니다(아래 참고). 답하기 전까지 파트너는 프로젝트를 읽고 그릴 수는 있지만 바꿀 수는 없습니다.

## 텍스처 만들기

- **파일 > 예제에서 새로 만들기**는 뜯어볼 수 있는 완성된 텍스처를 열고, <strong>파일 > 열기…</strong>는 werkkzeug3 프로젝트(`.k`)를 엽니다.
- <strong>편집 > 연산자 추가…</strong>는 단계를 하나 더합니다. 각 연산자의 값은 **매개변수** 패널에 있고, 모든 변경은 실행 취소할 수 있습니다.

## 그림에 맞는 텍스처를 프로그램이 찾게 하기

1. <strong>편집 > 그림 맞추기…</strong>를 고르고 그림을 고릅니다. **그림 맞추기** 패널에 그림의 이름과 크기가 나옵니다.
2. <strong>맞추는 방법…</strong>을 누르면 **그림을 맞추는 방법**이 열립니다. 마지막 줄 **그림이 보여 주는 것**에서 그림에 무엇이 있는지 알려 줍니다: 벽돌 벽(**벽돌 벽: 벽돌은 튀어나오고 모르타르로 둥근 단**) 또는 나무껍질(**나무껍질: 틈은 가라앉고 옹이는 튀어나옴**)입니다. 이 종류가 릴리프를 읽는 방법을 정합니다. 다른 줄은 그대로 두어도 됩니다.
3. **확인**, 이어서 **그림 맞추기 시작**을 누릅니다. 프로그램은 그림의 픽셀을 읽고, 비슷한 그림을 그리는 연산자를 별도의 페이지에 놓습니다(512 × 512 벽돌 사진에 약 10초). 모든 연산자를 바꿀 수 있고, **실행 취소**로 한 단계씩 되돌아갈 수 있습니다.

!["벽돌 벽"을 고른 그림을 맞추는 방법](images/stereo-werkkzeug/how-to-fit.jpg)

![맞춘 벽돌 벽: 연산자 페이지와 맞춤 두 단계의 저널](images/stereo-werkkzeug/fitted.jpg)

## 3D로 보기

- **보기 > 그림을 보여 줄 대상 > 구**(또는 평면, 정육면체)는 텍스처를 조명된 물체 위에 릴리프와 함께 보여 줍니다.
- **3D > 3D로 표시**는 처음부터 표시되어 있으며, 창 안의 미리 보기를 눈마다 다른 그림으로 보여 줍니다. 표시를 지우면 그림 하나로 보입니다.
- <strong>3D > 디스플레이 설정…</strong>은 데스크톱의 디스플레이 설정을 엽니다. 여기서 각 화면의 3D를 켜고, 형식, 눈의 순서, 깊이를 정합니다. Stereo Werkkzeug는 두 눈을 데스크톱에 넘기고, 화면의 형식은 데스크톱이 맡습니다.
- **3D > 눈마다의 렌더링 해상도**는 각 눈을 몇 픽셀로 그릴지 정합니다.
- <strong>파일 > 스테레오 그림 내보내기…</strong>는 두 눈을 스테레오 PNG(`.pns`)로 기록합니다.

![미리 보기에서 구에 입힌 벽돌 텍스처](images/stereo-werkkzeug/sphere.jpg)

## 저장

**파일 > 저장**은 프로젝트를 werkkzeug3 프로젝트(`.k`)로 저장합니다. 그림이 아니라 페이지와 연산자를 저장하므로 작게 유지되고, 모든 단계를 계속 바꿀 수 있습니다.
저장하지 않은 변경이 있는 채로 창을 닫으면, 프로그램이 저장할지 묻습니다.

## AI 파트너와 작업하기

Model Context Protocol을 쓰는 어시스턴트는 프로그램 자체의 도구로 열린 창에 연결합니다:

```sh
swz-mcp --attach "$XDG_RUNTIME_DIR/stereo-werkkzeug.sock"
```

예를 들어 Claude Code에서는 `claude mcp add stereo-werkkzeug -- swz-mcp --attach "$XDG_RUNTIME_DIR/stereo-werkkzeug.sock"`입니다. 다른 어시스턴트에는 서버를 추가하는 각자의 방법이 있습니다.

처음에 프로그램은 <strong>AI 파트너가 프로젝트에서 어떻게 작업해야 합니까?</strong>라고 묻습니다.

![파트너가 처음 연결될 때의 질문, 아직 아무것도 고르지 않은 상태](images/stereo-werkkzeug/partner-question.jpg)

- **적용하고 표시:** 파트너의 변경은 파트너의 이름으로 바로 적용되고 표시됩니다. 다른 단계처럼 실행 취소할 수 있습니다.
- **제안만:** 파트너의 변경은 여러분이 받아들일 때까지 제안으로 보관됩니다.
- **매번 묻기:** 변경마다 여러분에게 묻고, 파트너는 답을 기다립니다.

고른 방식은 기록되며, 언제든 <strong>설정 > Stereo Werkkzeug 설정…</strong>의 **AI 파트너** 페이지에서 바꿀 수 있습니다.

`wz --help`와 `swz-mcp --help`는 프로그램 명령의 사용법을 한국어로 보여 줍니다. `man wz`에는 설명서(영어)가 있습니다.

## 제거

Stereo APTus의 같은 카드에 **제거**가 있습니다. 터미널에서는 `sudo apt purge stereo-werkkzeug`입니다.
프로젝트는 여러분의 파일이므로 저장한 곳에 그대로 남습니다.

## 만든 사람들

werkkzeug3와 그 연산자는 Farbrausch와 .theprodukkt(Dierk Ohlerich, Fabian Giesen, Thomas Mahlke, Christoph Muetze, Tammo Hinrichs, Bastian Zuehlke)의 작품이며 BSD 라이선스입니다. 에디션의 크레딧은 [ATTRIBUTIONS.md](../../ATTRIBUTIONS.md)에 있습니다.
