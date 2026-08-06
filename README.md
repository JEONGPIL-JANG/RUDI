# RUDI Flutter

운동·휴식 자유 시퀀스, 반복 구간, 활동 메모, BPM·1~4박 메트로놈, 음성 안내와 운동 기록을 포함한 Flutter 개발용 프로토타입입니다.

## Android 개발 환경

이 프로젝트는 Android를 주 실행 플랫폼으로 사용합니다. Windows에서 처음 준비할 때 `setup_android.bat`을 실행하면 Android 도구 확인, 패키지 설치, TTS 설정, 포맷, 분석, 테스트, 디버그 APK 빌드까지 수행합니다.

필수 환경:

- Flutter stable 및 PATH 등록
- Android Studio와 Android SDK
- Android SDK 라이선스 승인
- Android Studio Device Manager의 에뮬레이터 또는 USB 디버깅을 활성화한 실제 기기

환경 확인과 실행:

```powershell
flutter doctor -v
flutter devices
.\run_android.bat
```

`run_android.bat`은 연결된 실제 Android 기기를 우선 선택하고, 없으면 실행 중인 에뮬레이터를 선택합니다. 추가 Flutter 인수도 전달할 수 있습니다.

```powershell
.\run_android.bat --verbose
```

APK와 Play Store용 App Bundle 빌드:

```powershell
flutter build apk --debug
flutter build apk --release
flutter build appbundle --release
```

릴리스 빌드 전에는 `android/key.properties.example`을 `android/key.properties`로 복사하여 업로드 키 정보를 입력해야 합니다. 실제 `key.properties`와 `.jks` 키 파일은 Git에서 제외됩니다. 현재 개발용 application ID는 `com.example.rudi`이며, Play Store 등록 전에 영구 패키지 ID를 먼저 확정해야 합니다. 등록 후에는 같은 앱의 패키지 ID를 변경할 수 없습니다.

## 전체 플랫폼 초기화 — Windows

1. 압축을 해제합니다.
2. `setup_windows.bat`을 실행합니다.
3. 완료 후 폴더를 VS Code로 엽니다.
4. 우측 하단에서 실행 기기를 선택한 뒤 `F5`를 누릅니다.

`setup_windows.bat`은 현재 설치된 Flutter SDK를 사용하여 Android·Web·Windows 플랫폼 폴더를 생성하고, Android 11 TTS 설정을 반영하고 패키지 설치·포맷·정적 분석·테스트를 수행합니다.

## 직접 명령어로 실행

```powershell
cd C:\Users\jjp93\develop\projects\rudi
flutter create . --project-name rudi --org kr.co.rudi --platforms=android,web,windows
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

Android 기기 또는 에뮬레이터 실행:

```powershell
flutter devices
flutter run -d emulator-5554
```

### Galaxy S26 Ultra 에뮬레이터

이 개발 PC의 Android Studio Device Manager에는 실제 Galaxy S26 Ultra 화면과 출고 운영체제를 기준으로 한 `Galaxy S26 Ultra - Android 16 (1440x3120)` 가상 기기가 등록되어 있습니다.

- 화면: 1440 × 3120, 480dpi, 120Hz
- 운영체제: Android 16(API 36)
- 실행: Android Studio의 **Tools > Device Manager**에서 해당 기기의 실행 버튼을 누릅니다.
- 명령줄 실행: `flutter emulators --launch Galaxy_S26_Ultra_API_36`

에뮬레이터의 고해상도는 실제 기기와 같은 화면 비율·논리 화면 크기를 확인하기 위한 값입니다. 사용자가 One UI의 화면 크게 보기나 글자 크기를 변경하는 상황은 `test/responsive_layout_test.dart`의 축소 논리 화면 및 확대 글자 테스트로 별도 검증합니다.

Windows 데스크톱 실행:

```powershell
flutter run -d windows
```

## 포함 기능

- 루틴 생성·수정·복제·삭제
- 사용자 관리형 활동 유형·색상과 자유 시퀀스
- 준비 시간과 정리 시간
- 서로 겹치지 않는 복수 구간 반복과 반복 내·외부 드래그 정렬
- 활동별 메모와 개별 메모 음성 읽기
- 활동별 메트로놈: BPM 1~240 직접 입력·슬라이더, 1~4박, 타이머 동시 미리듣기
- 개별 설정하는 3초 전 알림, 전환음, 활동명 음성 안내
- 시작·일시정지·이전·건너뛰기·시간 증감·중단·완료
- 운동 블록 저장 및 루틴 변환
- 달력형 완료·중단 기록과 실제 운동·휴식 시간
- 기록 메모와 기록 기반 루틴 재추가
- 화면 꺼짐·다른 앱 사용 중 Foreground Service 타이머 유지
- 안내음·활동명·메모 음성 재생 중 다른 앱 오디오 일시 낮춤
- 화면 꺼짐 방지, 진동, 음량 설정
- SharedPreferences 기반 로컬 저장
- JSON 클립보드 백업·복원
- Android·Web·Windows 반응형 UI

## 프로젝트 구조

```text
lib/
  main.dart          앱 진입점
  app.dart           화면, 탐색, 타이머 UI
  editors.dart       루틴·블록·활동 편집기
  models.dart        데이터 모델 및 반복 구간 계산
  app_store.dart     로컬 저장과 앱 상태
  cue_service.dart   알림음, 메트로놈, TTS, Wake Lock
  timer_engine.dart  실제 타이머 상태 및 기록 계산
assets/audio/        앱 내장 알림음과 메트로놈 음원
test/                반복 구간 및 JSON 저장 테스트
docs/                기존 단일 HTML 프로토타입
AGENTS.md             Codex 작업 지침
PROJECT_STATUS.md     현재 구현 범위와 다음 작업
```

## 주의사항

- Flutter SDK와 Dart SDK는 이 압축 파일에 포함되지 않습니다.
- 플랫폼 폴더는 설치된 Flutter 버전과 맞아야 하므로 `setup_windows.bat` 또는 `flutter create .`로 생성합니다.
- 브라우저는 사용자 조작 전 자동 오디오 재생을 제한할 수 있습니다. 시작 버튼을 누른 뒤 알림음과 메트로놈이 정상 동작합니다.
- 한국어 TTS 음성 품질은 운영체제와 설치된 음성 엔진에 따라 달라집니다.
- Windows 빌드는 Visual Studio의 **Desktop development with C++** 워크로드가 필요합니다.

## Codex 사용

VS Code에서 프로젝트 폴더 전체를 열고 Codex에 다음처럼 요청하면 됩니다.

```text
AGENTS.md와 PROJECT_STATUS.md를 먼저 읽고, 현재 구조를 유지하면서
루틴 편집기의 드래그 정렬 기능을 구현해줘.
수정 후 dart format, flutter analyze, flutter test를 실행하고
변경 파일과 검증 결과를 요약해줘.
```
