# SPart — GstarCAD 표준부품 블록 LISP

GstarCAD Mechanical 2026 용 표준부품(배관·형강·볼트·탭·기어·스프로킷·베어링·체인) 블록 생성 AutoLISP 묶음.

| 모듈 | 판 | 명령 |
|---|---|---|
| SPPipe | v3.5 | SPPIPE |
| SPProfile | v1.6 | SPPROFILE |
| SPBolt | v1.4 | SPBOLT (중길이볼트 포함) |
| SPTap | v1.4 | SPTAP |
| SPGear | v1.3 | SPGEAR |
| SPSprocket | v1.3 | SPSPROCKET |
| SPBearing | v3.7 | SPBEARING |
| SPChain | v1.3 | SPCHAIN |
| SPart | v1.1 | SPART (통합 메뉴) |
| SPPreview | v1.1 | View Type 미리보기 공통 |

## 폴더
- `src/` 원본 (UTF-8). 여기서 고친다.
- `build/` 배포용 CP949 (`iconv -f utf-8 -t cp949`). `D:\설계자료\LISP` 에 복사한다.
- `orig/` 처음 받은 원본.
- `installer/`, `package/` 설치 스크립트·IExpress SED·문서(`package/docs`).
- `tools/` 빌드(`build_package.py`)·설치 시험(`test_package.ps1`)·GstarCAD 실기 시험(`gcad_*.ps1`)·미리보기 하네스(`preview/`).
- `.moai/` 작업 이슈 기록.

설치파일(`SPart_Setup.exe`, `SPart-Installer.zip`)은 Releases 에 있다.
