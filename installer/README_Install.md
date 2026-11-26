# SPart 설치 패키지 — GstarCAD LISP 자동 등록

이 폴더를 통째로 복사하거나 압축해서 다른 컴퓨터에 배포하면, **관리자 권한 없이**
GstarCAD에 SPPIPE / SPPROFILE / SPBOLT / SPTAP / SPGEAR / SPSPROCKET / SPBEARING /
SPCHAIN / SPART 아홉 명령을 자동으로 등록합니다.

## 사용법 (받는 사람이 할 일)

1. **GstarCAD 를 모두 닫습니다.** 실행 중이면 스크립트가 경고를 띄우고 닫을 때까지
   기다립니다 (`C` = 그래도 진행, `Q` = 취소). 창이 없는 `gcad.exe` 가 작업 관리자에
   남아 있을 수도 있습니다.
2. 둘 중 하나로 설치합니다.
   - **`SPart_Setup.exe`** 더블클릭 — 압축 해제와 `install.bat` 실행까지 한 번에 됩니다.
   - 또는 `SPart-Installer.zip` 을 아무 위치에나 압축 해제(설치 폴더 `D:\설계자료\LISP` 안에 풀어도 됩니다) →
     **`install.bat`** 더블클릭
3. 검은 창에 `[OK]` 메시지들이 뜨고 "Done" 이 나오면 완료 (아무 키나 누르면 창이 닫힙니다)
4. GstarCAD 를 시작 → 명령줄에 `SPART` 또는 `SPPIPE` 입력해서 확인

설치 위치는 기본적으로 **`D:\설계자료\LISP`** 입니다 (D 드라이브가 있는 회사 PC 기준 —
GstarCAD Support File Search Path 에 이미 등록되어 있던 실제 검증된 경로).
D 드라이브가 없는 PC에서는 자동으로 `%LOCALAPPDATA%\SPart\LISP` 로 대체됩니다.

다른 위치를 직접 지정하려면 `install.bat` 대신 아래처럼 실행합니다.

```
powershell -ExecutionPolicy Bypass -File install.ps1 -InstallDir "D:\원하는폴더"
```

> ⚠️ 설치 후 `SPPIPE` 등 명령이 "알 수 없는 명령"으로 나오면, GstarCAD의
> **OPTIONS(옵션) > 파일 > 지원 파일 검색 경로**에 실제로 설치 폴더가
> 추가되어 있는지 먼저 확인하세요. 여러 GstarCAD 제품/프로파일이 설치된
> PC에서는 지금 실행 중인 프로파일과 스크립트가 등록한 프로파일이
> 다를 수 있습니다.

## install.ps1 이 하는 일 (자동)

1. 같은 폴더의 SPart 파일 19개(8개 모듈과 SPART 런처의 `.lsp`·`.dcl` 18개 + `SPPreview.lsp`)를 설치 폴더로 복사.
   `SPPreview.lsp`(View Type 미리보기)는 복사만 하고 자동 로드 목록에는 넣지 않습니다 — 각 모듈이 필요할 때 찾아 로드합니다
2. `gcaddoc.lsp` 준비 — **기존 파일을 덮어쓰지 않습니다.** 내용을 바꾸기 전에는
   `gcaddoc.lsp.bak-날짜-시각` 으로 사본을 남깁니다.
   - 아직 없으면: 설치 폴더에 새로 만듦
   - SPart 가 만든 gcaddoc.lsp 가 있으면: `*SPART-FILES*` 목록에 빠진 SPart 파일만
     채움. 다른 도구가 목록에 넣은 이름(예: `BOSSPLATE.lsp`)은 그대로 둠
   - 다른 프로그램의 gcaddoc.lsp 가 지원 경로에 있으면: 그 파일 끝에 시작·끝 표시가
     있는 SPart 블록을 덧붙임 (재설치해도 한 번만 들어감)
3. 이 PC에 설치된 **모든 GstarCAD 제품/버전/프로파일**의 레지스트리
   (`HKCU\...\Profiles\<프로파일>\General` 의 `GCAD` 값 = 지원 파일 검색 경로.
   예전 버전은 `ACAD` 값)에 설치 폴더를 맨 앞에 등록
4. `install-log.json` 에 변경 내역을 남김 (제거 시 이 기록만 되돌림).
   재설치하면 이전 기록에 합쳐짐

## 제거

`uninstall.bat` 더블클릭 → 설치가 레지스트리에 추가했던 경로만 빼고, `gcaddoc.lsp`
에서 SPart 부분만 뺍니다.

`SPart_Setup.exe` 로 설치했다면 `SPart-Installer.zip` 을 풀어 그 안의 `uninstall.bat` 을 실행하세요.
설치 기록(`install-log.json`)을 기본 설치 폴더(`D:\설계자료\LISP`, 없으면 `%LOCALAPPDATA%\SPart\LISP`)에서
찾으므로 zip 을 어디에 풀어도 됩니다.

- SPart 가 만든 `gcaddoc.lsp` 는 목록에 다른 이름이 남아 있으면 그 이름은 계속
  로드되도록 두고, 남는 이름이 없을 때만 지웁니다.
- 다른 프로그램의 `gcaddoc.lsp` 에서는 SPart 블록만 빼서 설치 전 내용으로 돌려 놓습니다.
- 사람이 직접 지원 경로에 넣었던 폴더는 빼지 않습니다.

SPart 파일까지 지우려면:
```
powershell -ExecutionPolicy Bypass -File uninstall.ps1 -RemoveFiles
```
`-RemoveFiles` 는 설치가 복사한 `SP*.lsp` / `SP*.dcl` 만 지우고, 설치 폴더는 **비어 있을
때만** 지웁니다. 같은 폴더의 다른 파일(다른 LISP, 매뉴얼, 백업)은 남습니다.
다른 위치에 설치했다면 `-InstallDir "그 폴더"` 를 함께 줍니다.

## 진짜 "설치파일(.exe)" — SPart_Setup.exe

v1.1 부터 **`SPart_Setup.exe`** 를 만들어 zip 과 함께 배포합니다. **Windows 에 기본 내장된 IExpress** 로
설치 파일 23개(설치 스크립트 4개 + SPart 파일 19개)를 하나의 `.exe` 로 묶은 것입니다.
받는 사람은 더블클릭 한 번으로 압축 해제 + `install.bat` 실행까지 끝납니다(내부 명령 `cmd /c install.bat`).
매뉴얼·README 는 exe 에 들어 있지 않으니 zip 으로 함께 전해 주세요.

다시 만들려면(파일을 고쳤을 때):

1. 이 폴더에서 **`build_exe.bat`** 더블클릭
2. 같은 폴더에 **`SPart_Setup.exe`** 가 생성됨

`build_exe.bat` 은 `SPart_Setup.SED`(IExpress 설정 파일)를 읽어서 빌드합니다.
파일 구성을 바꾸면(예: 모듈 추가) `SPart_Setup.SED` 의 `[Strings]`/`[SourceFiles0]`
목록에 파일명을 추가해야 합니다.

> IExpress 로 만든 exe 는 코드 서명이 없어서, 다른 PC의 백신·SmartScreen 이
> 경고를 띄울 수 있습니다. 사내 배포용으로는 문제없지만, 외부 배포 시에는
> 코드 서명 인증서가 있으면 더 좋습니다.

## 새 모듈을 추가하게 되면

1. 이 폴더에 새 `SPxxx.lsp` / `.dcl` 복사
2. `install.ps1` 의 `$patterns` 목록과 `uninstall.ps1` 의 `$SPartLsp` 목록에 파일명 추가
3. `SPart_Setup.SED` 에도 같은 파일명 추가 후 `build_exe.bat` 재실행

## 참고

- 레지스트리 변경은 **현재 로그인한 Windows 사용자(HKCU)** 범위입니다. 같은 PC를
  여러 계정으로 쓰는 경우, 계정마다 한 번씩 설치해야 합니다.
- 설치·제거는 **GstarCAD 를 닫고** 하세요. 실행 중인 GstarCAD 는 종료할 때 자신이
  기억하는 지원 경로를 레지스트리에 다시 써서 방금 한 변경을 되돌릴 수 있습니다.
  등록한 경로는 GstarCAD 를 **다음에 시작할 때부터** 적용됩니다.
- v1.1 (2026-11-13): GstarCAD 2026 의 `GCAD` 값을 인식하지 못해 경로를 등록하지 않던 문제,
  재설치 때 `gcaddoc.lsp` 를 덮어쓰던 문제, 설치 폴더 안에서 실행하면 실패하던 문제,
  `-RemoveFiles` 가 설치 폴더를 통째로 지우던 문제를 고쳤습니다.
  2026-11-14: `SPPreview.lsp`(View Type 미리보기)를 복사·제거 목록에 넣음(자동 로드 목록에는 넣지 않음).
  2026-11-15: `SPart_Setup.exe` 를 함께 배포, IExpress 실행 명령을 `cmd /c install.bat` 으로.
