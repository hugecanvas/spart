# SPart 설치 패키지 — GstarCAD LISP 자동 등록

이 폴더를 통째로 복사하거나 압축해서 다른 컴퓨터에 배포하면, **관리자 권한 없이**
GstarCAD에 SPPIPE / SPPROFILE / SPBOLT / SPTAP / SPGEAR / SPSPROCKET / SPBEARING /
SPCHAIN / SPART 아홉 명령을 자동으로 등록합니다.

## 사용법 (받는 사람이 할 일)

1. 이 폴더를 아무 위치에나 압축 해제
2. **`install.bat`** 더블클릭
3. 검은 창에 `[OK]` 메시지들이 뜨고 "Done" 이 나오면 완료
4. GstarCAD 를 재시작(또는 새 도면 열기) → 명령줄에 `SPPIPE` 입력해서 확인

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

1. 같은 폴더의 `SP*.lsp` / `SP*.dcl` 파일을 설치 폴더로 복사
2. `gcaddoc.lsp` 생성 (다른 gcaddoc.lsp 가 이미 지원 경로에 있으면, 그 파일 끝에
   SPart 로드 구문만 추가 — 표시 마커로 중복 추가 방지)
3. 이 PC에 설치된 **모든 GstarCAD 제품/버전/프로파일**의 레지스트리
   (`HKCU\...\General` 의 `ACAD` 값 = 지원 파일 검색 경로)에 설치 폴더를 자동 등록
4. `install-log.json` 에 변경 내역을 남김 (제거 시 이 기록만 되돌림)

## 제거

`uninstall.bat` 더블클릭 → 레지스트리에 추가했던 경로만 제거합니다.
파일까지 지우려면:
```
powershell -ExecutionPolicy Bypass -File uninstall.ps1 -RemoveFiles
```

## 진짜 "설치파일(.exe)" 하나로 만들기 — 선택사항

이 스크립트 묶음(.ps1/.bat) 자체가 "실행 파일"은 아니지만, **Windows에 기본 내장된
IExpress** 로 위 파일들을 하나의 `.exe` 로 묶을 수 있습니다 (별도 프로그램 설치 불필요).

1. 이 폴더에서 **`build_exe.bat`** 더블클릭
2. 같은 폴더에 **`SPart_Setup.exe`** 가 생성됨
3. 이 파일 하나만 배포하면, 받는 사람은 더블클릭 한 번으로 압축 해제 + `install.bat`
   실행까지 자동으로 끝남

`build_exe.bat` 은 `SPart_Setup.SED`(IExpress 설정 파일)를 읽어서 빌드합니다.
파일 구성을 바꾸면(예: 모듈 추가) `SPart_Setup.SED` 의 `[Strings]`/`[SourceFiles0]`
목록에 파일명을 추가해야 합니다.

> IExpress 로 만든 exe 는 코드 서명이 없어서, 다른 PC의 백신·SmartScreen 이
> 경고를 띄울 수 있습니다. 사내 배포용으로는 문제없지만, 외부 배포 시에는
> 코드 서명 인증서가 있으면 더 좋습니다.

## 새 모듈을 추가하게 되면

1. 이 폴더에 새 `SPxxx.lsp` / `.dcl` 복사
2. `install.ps1` 의 `$patterns` 목록에 파일명 추가
3. (exe 로 배포 중이면) `SPart_Setup.SED` 에도 같은 파일명 추가 후 `build_exe.bat` 재실행

## 참고

- 레지스트리 변경은 **현재 로그인한 Windows 사용자(HKCU)** 범위입니다. 같은 PC를
  여러 계정으로 쓰는 경우, 계정마다 한 번씩 설치해야 합니다.
- GstarCAD 가 실행 중일 때 설치해도 무방하지만, 등록한 경로는 **다음 실행부터** 적용됩니다.
