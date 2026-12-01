# 3w_log

2026.11.19 ~ 2026.11.25 (13주차)

- 목업 기준 기능 구현
    - 트래커, 플래너, 리마인더, 유저서비스 페이지
- 테스트

---

- 주거 문제땜시 2주차가 증발해서 주말까지 화면 정의 다시 완성해서 클로드로 뽑는것까지가 1차 목표
    - [화면정의서?](/spec/application_structure.md)

- 하단 네비게이션이 페이지가 아니라 세부페이지로 동작시켜봤는데 이건 좀 많이 아닌듯... 상단 앱 바의 =도 메뉴가 아니라 각 페이지의 설정으로 바꿔서 재구성하는게 옳은 듯

- 내가 원하는 동작과 뷰를 기준으로 앱 페이지가 이렇게 존재해야했음

- 페이지
    - scaffold
        - app bar
        - navigation bar
            - bottom
            - left
        - body
            - 유저 서비스
                - 프로필 페이지
                    - 프로필 edit 페이지
                - 로그인 페이지
                - 회원가입 페이지
            - ???
                - Dashboard (Main page)
                    - Dashboard edit page
                - Time Tracker
                    - Tracker edit page
                        - 시간 기록
                - Planner
                    - Planning page
                    - Logging page
                        - with plan
                        - without plan
                    - Review page
                    - History page
                - Reminder
                    - Routine page
                    - Revision page
                - Analytics
                    - 타임 트래커 기반 분석 페이지
                    - 플래너, 기록 기반 분석 페이지
            - 앱 설정 페이지

