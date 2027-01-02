# 저장소 맨 위에서 실행: docker build -f dl_server/Dockerfile -t apple-quality .
FROM python:3.12-slim
WORKDIR /app
COPY dl_server/requirements.txt dl_server/requirements.txt
RUN pip install --no-cache-dir --extra-index-url https://download.pytorch.org/whl/cpu -r dl_server/requirements.txt
COPY dl_server dl_server
# 모델 파일은 이미지에 넣지 않고 실행할 때 연결한다.
ENV DL_MODEL_DIR=/models
USER nobody
CMD ["uvicorn", "dl_server.main:app", "--host", "0.0.0.0", "--port", "8100"]
