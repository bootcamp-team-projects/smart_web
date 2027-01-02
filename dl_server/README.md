# 사과 품질 분석 서버

사과 사진 한 장으로 촬영 방향과 A/B/C 등급을 예측한다. 팀의 [smart_dl](https://github.com/bootcamp-team-projects/smart_dl)에서 학습한 ResNet18 모델 4개를 불러와 쓴다. 학습은 팀 작업이고, 이 폴더는 그 모델을 서비스에 연결하는 부분이다.

## 실행
GitHub Codespaces 터미널에서 차례로 실행한다.

```bash
git clone --depth 1 https://github.com/bootcamp-team-projects/smart_dl ../smart_dl
pip install --extra-index-url https://download.pytorch.org/whl/cpu -r dl_server/requirements.txt
DL_MODEL_DIR=../smart_dl/models/apple_balanced uvicorn dl_server.main:app --port 8100
```

백엔드의 `.env`에 아래를 넣고 다시 켠다.

```text
DL_QUALITY_ENABLED=true
DL_QUALITY_API_URL=http://localhost:8100/owner/quality-inspections
```

인터넷에 공개할 때는 분석 서버의 `DL_API_KEY`와 백엔드의 `DL_QUALITY_API_KEY`에 같은 긴 값을 넣는다. 저장소에는 올리지 않는다.

연결하지 않으면 백엔드는 고정된 예시 점수를 돌려주며, 응답에 `is_mock: true`가 붙는다.

## 성능
smart_dl의 `models/apple_balanced/report.md`에 적힌 팀 측정값이다. 이 폴더에서 다시 재지 않았다.

| 모델 | 정확도 |
| --- | --- |
| 촬영 방향 | 91.8% |
| 위에서 찍은 사과 등급 | 86.0% |
| 중간 각도 등급 | 90.7% |
| 옆에서 찍은 사과 등급 | 91.4% |

등급 정확도는 방향을 맞게 골랐을 때의 값이다. 방향을 먼저 예측하는 전체 과정의 정확도는 이보다 낮을 수 있다.

원래 노트북 코드와 이 코드를 그림 30장에 돌려 결과가 모두 같은 것을 확인했다(2027-01-02).

## 한계
- **사과인지 확인하지 못한다.** 아무 무늬나 넣어도 'B등급, 확신 100%'처럼 답했다. 최종 등급은 반드시 농가가 정한다.
- 정돈된 촬영 환경의 부사와 양광으로 학습했다. 휴대폰으로 찍은 현장 사진의 정확도는 재지 않았다.
- 신선도, 색, 둥근 정도, 멍 점수는 학습한 모델이 아니라 계산식이다. 둥근 정도는 사진의 가로세로 비율에 따라 달라지므로 정사각형으로 찍는 것이 좋다.
- 학습 자료는 AI-Hub 계열로 기록돼 있다. 상업적으로 쓰기 전에 자료 이용 조건을 확인해야 한다.
