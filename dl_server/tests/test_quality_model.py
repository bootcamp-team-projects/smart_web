from io import BytesIO
import os

from fastapi.testclient import TestClient
import numpy as np
from PIL import Image, ImageDraw
import pytest

from dl_server.main import app
from dl_server.quality_model import decide, freshness_score, image_features, open_image, InvalidImage


def drawn_apple(color=(190, 30, 35), size=(640, 480)):
    image = Image.new("RGB", size, (235, 235, 232))
    draw = ImageDraw.Draw(image)
    draw.ellipse((170, 90, 470, 390), fill=color)
    draw.ellipse((300, 110, 340, 140), fill=(90, 50, 30))
    return image


def encode(image, **options):
    buffer = BytesIO()
    image.save(buffer, options.pop("format", "PNG"), **options)
    return buffer.getvalue()


def test_decision_rules():
    base = dict(retake=False, grade="A", grade_confidence=0.9, freshness=85.0, bruise=0.1)
    assert decide(**base) == "PASS"
    assert decide(**{**base, "retake": True}) == "RETAKE"
    assert decide(**{**base, "grade_confidence": 0.54}) == "REVIEW"
    assert decide(**{**base, "bruise": 0.5}) == "HOLD"
    assert decide(**{**base, "freshness": 59.9}) == "HOLD"
    assert decide(**{**base, "grade": "B"}) == "REVIEW"


def test_score_formula_and_features():
    assert freshness_score("A", 100, 100, 0) == 94.0
    # 정사각형으로 줄이므로 둥근 정도는 정사각형 사진에서만 원을 원으로 본다.
    features = image_features(drawn_apple().crop((80, 0, 560, 480)))
    assert features["roundness_score"] > 90
    assert features["bruise_probability"] < 0.1


def test_phone_rotation_is_applied_and_broken_files_are_rejected():
    exif = Image.Exif()
    exif[0x0112] = 6
    assert open_image(encode(drawn_apple(), format="JPEG", exif=exif)).size == (480, 640)
    with pytest.raises(InvalidImage):
        open_image(b"not an image")


needs_model = pytest.mark.skipif(not os.environ.get("DL_MODEL_DIR"), reason="DL_MODEL_DIR에 학습된 모델이 필요하다")


@needs_model
def test_real_model_answers_through_the_api(monkeypatch):
    with TestClient(app) as client:
        send = lambda data, **kw: client.post("/owner/quality-inspections", files={"image": ("a.png", data, "image/png")}, **kw)
        data = send(encode(drawn_apple())).json()["data"]
        assert data["model_grade"] in {"A", "B", "C"} and data["angle_label"] in {"top", "middle", "side"}
        assert send(encode(Image.new("RGB", (300, 300), "white"))).json()["data"]["model_decision"] == "RETAKE"
        assert send(b"broken").status_code == 400
        monkeypatch.setenv("DL_API_KEY", "secret")
        assert send(encode(drawn_apple())).status_code == 401
        assert send(encode(drawn_apple()), headers={"X-API-Key": "secret"}).status_code == 200


@needs_model
def test_result_depends_on_the_photo():
    """고정된 예시 점수가 아니라 사진마다 다른 결과가 나와야 한다."""
    with TestClient(app) as client:
        results = set()
        for color in [(190, 30, 35), (90, 60, 30), (210, 190, 60), (60, 120, 50)]:
            data = client.post("/owner/quality-inspections", files={"image": ("a.png", encode(drawn_apple(color)), "image/png")}).json()["data"]
            results.add((data["model_grade"], data["grade_confidence"], data["freshness_score"]))
        assert len(results) == 4
