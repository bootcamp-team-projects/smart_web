from io import BytesIO
from types import SimpleNamespace

from fastapi import HTTPException, UploadFile
import httpx
import pytest

from backend.app.core.config import settings
from backend.app.services import quality_analysis_service as module
from backend.app.services.quality_analysis_service import QualityAnalysisService
from backend.app.services.quality_service import QualityService

RESULT = {"model_grade": "C", "freshness_score": 51.0, "color_score": 40.0, "roundness_score": 80.0, "bruise_probability": 0.3, "model_decision": "HOLD", "action_required": "OWNER_REVIEW", "model_version": "apple-balanced-router-v1", "angle_confidence": 0.9, "grade_confidence": 0.8}
STORED = "https://files.example.test/apple.jpg"


@pytest.fixture
def server(monkeypatch):
    """분석 서버와 사진 저장소를 흉내 낸다."""
    state = SimpleNamespace(result=dict(RESULT), requests=[])

    def handle(request):
        state.requests.append(request)
        if request.url.host == "files.example.test":
            return httpx.Response(200, content=b"photo", headers={"content-type": "image/jpeg"})
        return httpx.Response(200, json={"data": state.result})

    client = httpx.Client
    monkeypatch.setattr(module.httpx, "Client", lambda **kw: client(transport=httpx.MockTransport(handle), **kw))
    monkeypatch.setattr(settings, "dl_quality_enabled", True)
    monkeypatch.setattr(settings, "dl_quality_api_url", "http://dl.test/owner/quality-inspections")
    monkeypatch.setattr(settings, "dl_quality_api_key", "k")
    monkeypatch.setattr(settings, "image_upload_url", "https://files.example.test/upload.php")
    return state


def test_uploaded_photo_uses_the_real_server(server):
    data = QualityAnalysisService().analyze(image=UploadFile(BytesIO(b"photo"), filename="a.jpg"))
    assert (data["model_grade"], data["model_decision"], data["is_mock"]) == ("C", "HOLD", False)
    assert server.requests[0].headers["x-api-key"] == "k"


def test_stored_photo_is_analyzed_instead_of_returning_fixed_scores(server):
    data = QualityAnalysisService().analyze(image_url=STORED)
    assert data["freshness_score"] == 51.0 and data["is_mock"] is False
    assert b"photo" in server.requests[1].content


@pytest.mark.parametrize("url", ["http://127.0.0.1/a.jpg", "http://169.254.169.254/", "file:///etc/passwd", "https://files.example.test.evil.test/a", None])
def test_other_addresses_are_never_opened(server, url):
    with pytest.raises(HTTPException) as error:
        QualityAnalysisService().analyze(image_url=url)
    assert error.value.status_code == 400 and server.requests == []


@pytest.mark.parametrize("missing", ["model_grade", "freshness_score", "bruise_probability", "model_version"])
def test_incomplete_answer_is_an_error_not_a_pass(server, missing):
    del server.result[missing]
    with pytest.raises(HTTPException) as error:
        QualityAnalysisService().analyze(image_url=STORED)
    assert error.value.status_code == 502


def test_unclear_photo_is_not_saved_as_an_inspection(server, monkeypatch):
    server.result["model_decision"] = "RETAKE"
    service = QualityService(SimpleNamespace())
    monkeypatch.setattr(service, "_get_procurement_item", lambda *_: None)
    monkeypatch.setattr(service, "_require_apple_item", lambda *_: None)
    with pytest.raises(HTTPException) as error:
        service.create_inspection(1, {"procurement_item_id": 1, "image_url": STORED})
    assert error.value.status_code == 422


def test_sample_scores_are_labelled_when_no_server_is_connected(monkeypatch):
    monkeypatch.setattr(settings, "dl_quality_enabled", False)
    assert QualityAnalysisService().analyze(image_url=STORED)["is_mock"] is True
