# 개인정보처리방침

공문이음은 Windows PC에 설치해 사용하는 프로그램입니다. 개발자가 운영하는 서버가 없으며, 개발자는 사용자의 정보를 수집하지 않습니다.

## 1. 구글 캘린더에서 접근하는 정보

사용자가 [캘린더 연동]에서 구글 계정으로 로그인하고 권한을 허용한 경우에만 접근합니다. 요청하는 권한은 사용자가 고른 연동 방식에 따라 다릅니다.

| 권한 | 접근하는 정보 | 이용 목적 |
| --- | --- | --- |
| **업무용** `calendar.app.created` | 공문이음이 만든 캘린더와 그 안의 일정 | 제출기한과 행사 일정을 넣고 고치고 지웁니다. 다른 캘린더는 볼 수 없습니다. |
| **양방향** `calendar.events` | 사용자가 고른 캘린더의 일정 제목, 날짜와 시간, 장소, 설명, 반복 | 업무 캘린더에 함께 표시하고, 사용자가 공문이음에서 추가하거나 고치거나 지운 일정을 반영합니다. |
| **양방향** `calendar.calendarlist.readonly` | 캘린더의 이름, 색, 권한 종류 | 표시할 캘린더를 고르는 목록을 만듭니다. |

## 2. 구글 사용자 데이터의 이용 제한

- 구글에서 받은 정보는 일정을 표시하고, 사용자가 고친 내용을 반영하고, 사용자가 비서에게 시킨 일을 처리하는 데에만 사용합니다.
- 판매하거나 광고에 사용하지 않습니다.
- 개발자에게 전달되지 않습니다. 아래 ‘AI 비서에서 일정 사용’에 동의한 경우를 제외하고 다른 곳에 제공하지 않습니다.
- 인공지능과 기계학습 모델을 개발하거나 개선하거나 학습시키는 데 사용하지 않습니다.

### AI 비서에서 일정 사용(선택)

기본값은 꺼짐입니다. 사용자가 비서에게 일정을 묻거나 맡기면 보내는 정보와 받는 곳을 화면에 먼저 알리고, 사용자가 동의 단추를 누른 경우에만 보냅니다. 동의하지 않아도 비서와 캘린더를 사용할 수 있습니다.

- **보내는 정보**: 일정의 제목, 날짜와 시간, 장소, 캘린더 이름. 일정의 설명과 참석자는 보내지 않습니다.
- **이용 목적**: 일정 확인, 등록, 변경, 빈 시간 찾기처럼 사용자가 시킨 일의 처리
- **받는 곳**: 사용자가 직접 연결한 AI 서비스. 다른 AI로 바꾸면 다시 동의를 받습니다. 받은 정보의 보관과 이용은 그 서비스의 약관을 따르므로, 입력한 내용을 AI 학습에 사용하지 않도록 설정한 계정에서 사용해야 합니다.
- **동의 취소**: [환경설정]의 [AI]에서 언제든지 끌 수 있습니다. 끄면 구글 일정과 그 일정을 보고 작성한 답변을 더 이상 보내지 않습니다.

공문이음이 Google API에서 받은 정보를 사용하고 다른 앱으로 이전하는 행위는 제한적 사용 요건을 포함한 [Google API 서비스 사용자 데이터 정책](https://developers.google.com/terms/api-services-user-data-policy)을 준수합니다.

## 3. 캘린더로 보내는 정보

사용자가 연결한 캘린더에 일정의 제목, 날짜와 시간, 반복, 알림, 완료 여부를 보냅니다. 장소는 보내지 않도록 바꿀 수 있고, 발신기관과 문서번호는 사용자가 고른 경우에만 보냅니다. 공문의 본문과 첨부파일은 보내지 않습니다.

## 4. 보관과 보호

- 구글 로그인 정보(토큰)와 구글에서 받은 일정은 사용자의 PC에만 저장하고 Windows 암호화 기능(DPAPI)으로 암호화합니다.
- 구글 비밀번호는 구글 로그인 화면에서만 입력하며 공문이음에 전달되지 않습니다.
- 구글과 주고받는 통신은 HTTPS로 암호화합니다.

## 5. 보관 기간과 삭제

- [캘린더 연동]에서 연동을 해제하면 저장한 로그인 정보와 구글 일정을 바로 지우고 구글에 권한 취소를 요청합니다.
- 양방향에서 업무용으로 바꾸면 저장한 구글 일정을 지웁니다.
- 프로그램을 삭제하면 PC에 저장한 연결 정보를 함께 지웁니다. 캘린더로 이미 보낸 일정은 구글 캘린더에 남으며, 연동을 해제할 때 함께 지울 수 있습니다.
- 구글 계정의 [서드 파티 앱 및 서비스 연결](https://myaccount.google.com/connections) 화면에서도 언제든지 권한을 취소할 수 있습니다.

## 6. 사용자가 켠 경우에만 동작하는 기능

| 기능 | PC 밖으로 보내는 정보 | 받는 곳 |
| --- | --- | --- |
| AI 연결 | 사용자가 요청한 내용과 그 일에 필요한 공문·문서·제출기한 내용의 일부. 연동한 캘린더의 일정은 2번의 동의를 받은 경우에만 보냅니다. 개인정보를 가린 뒤 보내는 것이 기본값이며, 찾지 못한 개인정보가 남을 수 있습니다. | 사용자가 고른 AI 서비스. 보관과 이용은 그 서비스의 약관을 따릅니다. PC에서 실행하는 AI를 고르면 보내지 않습니다. |
| 법령·누리집 검색 | 검색할 낱말 | 국가법령정보센터, 사용자가 연결한 AI 서비스의 웹 검색 |
| 음성 인식 | 없음. 음성은 PC 안에서 글로 바꾸고 저장하지 않습니다. 설치할 때 인식 프로그램과 모델 파일을 내려받습니다. | 내려받는 곳: GitHub, Hugging Face |
| 아이클라우드·네이버 캘린더 | 3번과 같은 일정 정보 | 사용자가 연결한 캘린더 서비스 |

## 7. PC에만 저장하는 정보

제출기한 목록, 문서 검색 목록, 작성한 문서, 인수인계 자료, 대화 기록, 프로그램 설정, 사용자가 저장한 인증서 비밀번호는 사용자의 PC에만 저장합니다. 비밀번호와 API 키는 Windows 암호화 기능으로 암호화합니다. GOE 메신저 보관함은 사용자가 [백업 시작]을 누른 경우에만 만들며, 프로그램을 삭제해도 남으므로 필요 없으면 `%LOCALAPPDATA%\GongmunGoe` 폴더를 직접 지웁니다.

## 8. 업데이트 확인

새 버전이 있는지 확인하기 위해 GitHub의 버전 안내 파일을 내려받습니다. 이때 문서, 설정, 이름을 보내지 않습니다. 접속 기록(IP 주소 등)은 GitHub의 정책에 따라 처리됩니다. 이 누리집은 쿠키와 방문 분석 도구를 사용하지 않습니다.

## 9. 문의와 변경

문의는 [문의 게시판](https://github.com/ZZombie04/gongmun-helper/issues)에 남겨 주세요. 누구나 볼 수 있는 곳이므로 개인정보와 공문 내용은 적지 마세요. 내용을 바꾸면 이 화면에 시행일과 함께 알립니다.

시행일: 2027. 1. 1.

---

# Privacy Policy

Gongmun-Ieum (공문이음) is a desktop application installed on a Windows PC. The developer operates no server and does not collect any user information.

## Google user data we access

Access happens only after the user signs in with a Google account in Calendar sync and grants permission. The scopes depend on the sync mode the user chooses.

| Scope | Data accessed | Why it is needed |
| --- | --- | --- |
| **Work mode** `calendar.app.created` | Only the calendar created by the app and the events in it | To create, update and delete due dates and work events. The user’s other calendars cannot be seen. |
| **Two-way mode** `calendar.events` | Title, date and time, location, description and recurrence of events in the calendars the user selects | To show the user’s Google events next to work due dates, and to save the events the user adds, edits or deletes in the app. |
| **Two-way mode** `calendar.calendarlist.readonly` | Calendar names, colors and access roles | To let the user choose which calendars to show. |

## How Google user data is used and shared

- It is used only to display events, to save the user’s own changes, and to carry out requests the user gives to the in-app assistant.
- It is never sold or used for advertising, and it is never transferred to the developer. It is not shared with any third party except as described in “Using events with the AI assistant” below.
- Google Workspace APIs are not used to develop, improve, or train generalized or non-personalized AI and/or ML models.

### Using events with the AI assistant (optional)

This feature is off by default. When the user asks the assistant about events, the app first shows what will be sent and to whom, and sends data only after the user presses the consent button. The calendar and the assistant remain usable without consent.

- **Data sent**: event title, date and time, location, and calendar name. Event descriptions and attendees are not sent.
- **Purpose**: to complete the user’s own request, such as checking, adding or changing events, or finding free time.
- **Recipient**: the AI service the user has connected with their own account. Consent is requested again if the user switches to another AI service. That service’s terms govern retention and use, so users are told to use an account that does not use their input for AI training.
- **Withdrawing consent**: the user can turn this off at any time in Settings > AI. The app then stops sending Google events and any answers that were based on them.

Gongmun-Ieum’s use and transfer to any other app of information received from Google APIs will adhere to the [Google API Services User Data Policy](https://developers.google.com/terms/api-services-user-data-policy), including the Limited Use requirements.

## Storage and protection

OAuth tokens and events received from Google are stored only on the user’s PC and encrypted with the Windows Data Protection API (DPAPI). All communication with Google uses HTTPS. The Google password is entered only on Google’s own sign-in page and is never passed to the app.

## Retention and deletion

When the user disconnects the calendar, the app immediately deletes the stored tokens and Google events and asks Google to revoke access. Switching from two-way mode to work mode also deletes the stored Google events. Uninstalling the app deletes the connection data. Access can be revoked at any time at [myaccount.google.com/connections](https://myaccount.google.com/connections).

## Contact

Please use the [issue board on GitHub](https://github.com/ZZombie04/gongmun-helper/issues). It is public, so do not post personal information.

Effective date: January 1, 2027
