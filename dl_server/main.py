from contextlib import asynccontextmanager
import os
import secrets

from fastapi import FastAPI, File, Header, HTTPException, Request, UploadFile

from dl_server.quality_model import InvalidImage, QualityModel, open_image

MAX_BYTES = 10 * 1024 * 1024


@asynccontextmanager
async def lifespan(app: FastAPI):
    # 요청마다 읽으면 느리므로 시작할 때 한 번만 읽는다. 파일이 없으면 서버가 켜지지 않는다.
    app.state.model = QualityModel(os.environ.get("DL_MODEL_DIR", "models/apple_balanced"))
    yield


app = FastAPI(title="Harvest Slot 사과 품질 분석", lifespan=lifespan)


@app.get("/health")
def health() -> dict:
    return {"status": "ok"}


@app.post("/owner/quality-inspections")
def analyze(request: Request, image: UploadFile = File(...), x_api_key: str = Header(default="")) -> dict:
    expected = os.environ.get("DL_API_KEY", "")
    if expected and not secrets.compare_digest(x_api_key.encode(), expected.encode()):
        raise HTTPException(status_code=401, detail="인증 키가 맞지 않습니다.")
    data = image.file.read(MAX_BYTES + 1)
    if len(data) > MAX_BYTES:
        raise HTTPException(status_code=413, detail="사진은 10MB까지 보낼 수 있습니다.")
    try:
        result = request.app.state.model.analyze(open_image(data))
    except InvalidImage as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc
    return {"data": result, "message": "success", "error": None}
