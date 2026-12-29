# 공문 도우미 개인정보 안내

공문 도우미는 Windows PC에 설치해 쓰는 프로그램입니다. 개발자가 운영하는 서버가 없으며, 개발자는 사용자의 정보를 수집하지 않습니다.

## 캘린더 연동

[캘린더 연동]에서 사용자가 직접 연결한 경우에만 아래 정보를 사용자가 고른 캘린더로 보냅니다.

| 보내는 정보 | 용도 |
| --- | --- |
| 일정의 제목, 날짜와 시간, 반복, 알림, 완료 여부 | 제출기한과 행사 일정을 캘린더에 표시 |
| 장소([캘린더 연동]에서 보내지 않도록 바꿀 수 있음) | 일정의 위치로 표시 |
| 발신기관과 문서번호(사용자가 고른 경우에만) | 일정 설명에 표시 |

공문의 본문과 첨부파일은 보내지 않습니다.

## 구글 캘린더

- 사용하는 권한은 `https://www.googleapis.com/auth/calendar.app.created` 하나입니다. 공문 도우미가 만든 ‘공문 제출기한’ 캘린더와 그 안의 일정만 만들고, 확인하고, 바꾸고, 지울 수 있습니다. 사용자의 다른 캘린더와 일정은 볼 수 없습니다.
- 구글 비밀번호는 구글 로그인 화면에서만 입력하며 공문 도우미에 전달되지 않습니다.
- 로그인 정보(토큰)는 사용자의 PC에 Windows 암호화 기능으로 저장하고, 구글 이외의 곳으로 보내지 않습니다.
- 구글에서 받은 정보는 제출기한을 캘린더에 표시하는 데에만 씁니다. 판매하거나 광고에 쓰지 않고, 다른 사람에게 제공하지 않으며, 인공지능 학습에 쓰지 않습니다.
- 구글 API에서 받은 정보의 사용과 이전은 [Google API 서비스 사용자 데이터 정책](https://developers.google.com/terms/api-services-user-data-policy)과 그 안의 제한적 사용 요건을 따릅니다.

## GOE 메신저 보관함

- 사용자가 [백업 시작]을 누른 경우에만 GOE 메신저가 PC에 저장한 쪽지, 대화, 파일을 읽어 `%LOCALAPPDATA%\GongmunGoe`에 복사합니다. GOE 메신저의 원본은 바꾸지 않습니다.
- 보관한 기록은 PC 밖으로 보내지 않습니다. 브리티 메신저의 탭은 이 PC 안의 화면을 보여 줄 뿐이며, 기록이 브리티 메신저로 옮겨지지 않습니다.
- USB로 내보내는 파일은 사용자가 정한 암호로 암호화합니다.
- 자동 보관은 [GOE 메신저] 화면에서 끌 수 있습니다. 프로그램을 삭제해도 보관함은 남으므로, 필요 없으면 위 폴더를 직접 지우세요.

## 보관과 삭제

- 제출기한 목록과 연결 정보는 사용자의 PC에만 저장합니다.
- [캘린더 연동]에서 연동을 해제하면 저장한 연결 정보를 지우고 구글에 권한 취소를 요청합니다. 이미 보낸 일정도 함께 지울 수 있습니다.
- 구글 계정의 [서드 파티 앱 및 서비스 연결](https://myaccount.google.com/connections) 화면에서도 언제든지 권한을 취소할 수 있습니다.
- 프로그램을 삭제하면 PC에 저장한 연결 정보가 함께 지워집니다. 캘린더로 이미 보낸 일정은 남습니다.

## 문의

[문의 게시판](https://github.com/ZZombie04/gongmun-helper/issues)에 남겨 주세요. 게시판은 누구나 볼 수 있으니 개인정보와 공문 내용은 적지 마세요.

시행일: 2026년 12월 29일

---

## English summary

Gongmun Helper is a Windows desktop app that sends document due dates to a calendar the user chooses. It requests only `calendar.app.created`, so it can access only the calendar it creates. Google user data is used solely to show due dates in that calendar. Tokens are encrypted and stored on the user's PC. The developer runs no server and does not collect, sell or share user data, use it for advertising, or use it to train AI models. Use of information received from Google APIs adheres to the [Google API Services User Data Policy](https://developers.google.com/terms/api-services-user-data-policy), including the Limited Use requirements.
