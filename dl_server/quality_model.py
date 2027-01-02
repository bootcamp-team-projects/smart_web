"""사과 사진 한 장의 품질을 분석한다.

팀의 smart_dl 저장소에서 학습한 ResNet18 모델 4개를 쓴다.
촬영 방향(위, 중간, 옆)을 먼저 고르고 그 방향의 등급 모델로 A/B/C를 예측한다.
계산식과 기준값은 smart_dl의 Note/DL_apple_ngrok_serving.ipynb와 같다.
"""
from __future__ import annotations

from io import BytesIO
from pathlib import Path

import numpy as np
import torch
from PIL import Image, ImageFilter, ImageOps, UnidentifiedImageError
from torch import nn
from torchvision import models, transforms

CHECKPOINTS = {
    "angle": "apple_view_top_middle_side_balanced_resnet18_best.pt",
    "top": "apple_top_grade_resnet18_best.pt",
    "middle": "apple_middle_grade_resnet18_best.pt",
    "side": "apple_side_grade_resnet18_best.pt",
}
MODEL_VERSION = "apple-balanced-router-v1"
VIEW_CONFIDENCE_THRESHOLD = 0.60
GRADE_CONFIDENCE_THRESHOLD = 0.55
GRADE_SCORES = {"A": 90.0, "B": 70.0, "C": 45.0}
IMAGE_SIZE = 224
MAX_PIXELS = 50_000_000
# 단색에 가까운 사진은 물체가 없다고 보고 다시 찍게 한다.
MIN_CONTRAST = 0.02


class InvalidImage(ValueError):
    pass


def open_image(data: bytes) -> Image.Image:
    try:
        image = Image.open(BytesIO(data))
        if image.width * image.height > MAX_PIXELS:
            raise InvalidImage("사진이 너무 큽니다.")
        # 휴대폰 사진은 회전 정보를 따로 담고 있어 먼저 바로 세운다.
        return ImageOps.exif_transpose(image).convert("RGB")
    except (UnidentifiedImageError, OSError, Image.DecompressionBombError) as exc:
        raise InvalidImage("사진 파일을 읽을 수 없습니다.") from exc


def image_features(image: Image.Image) -> dict:
    """색, 둥근 정도, 어두운 부분을 세는 보조 점수. 학습한 모델이 아니라 계산식이다."""
    small = image.resize((IMAGE_SIZE, IMAGE_SIZE))
    hsv = np.asarray(small.convert("HSV"), dtype=np.float32)
    saturation, value = hsv[..., 1] / 255.0, hsv[..., 2] / 255.0
    gray = np.asarray(small.convert("L"), dtype=np.float32) / 255.0
    edges = np.asarray(small.convert("L").filter(ImageFilter.FIND_EDGES), dtype=np.float32) / 255.0

    arr = np.asarray(small, dtype=np.float32)
    border = np.concatenate([arr[:8].reshape(-1, 3), arr[-8:].reshape(-1, 3), arr[:, :8].reshape(-1, 3), arr[:, -8:].reshape(-1, 3)])
    distance = np.linalg.norm(arr - np.median(border, axis=0), axis=2)
    mask = distance > max(18.0, float(distance.mean()))
    ys, xs = np.where(mask)
    roundness = 50.0
    if len(xs) >= 50:
        width, height = int(xs.max() - xs.min() + 1), int(ys.max() - ys.min() + 1)
        fill = mask.sum() / float(width * height)
        roundness = (min(width, height) / max(width, height) * 0.65 + min(fill / 0.78, 1.0) * 0.35) * 100.0

    dark = np.logical_and(value < 0.33, saturation > 0.18).mean()
    return {
        "color_score": round(float(np.clip((saturation.mean() * 0.65 + value.mean() * 0.35) * 100.0, 0, 100)), 2),
        "roundness_score": round(float(np.clip(roundness, 0, 100)), 2),
        "bruise_probability": round(float(min(1.0, dark / 0.18)), 4),
        "contrast": float(gray.std()),
        "image_quality": {
            "brightness": round(float(value.mean()), 4),
            "underexposed_ratio": round(float((value < 0.18).mean()), 4),
            "overexposed_ratio": round(float((value > 0.95).mean()), 4),
            "saturation_mean": round(float(saturation.mean()), 4),
            "blur_score": round(float(edges.std()), 4),
        },
    }


def freshness_score(grade: str, color: float, roundness: float, bruise: float) -> float:
    score = GRADE_SCORES[grade] * 0.60 + color * 0.20 + roundness * 0.10 + (1.0 - bruise) * 100.0 * 0.10
    return round(max(0.0, min(100.0, score)), 2)


def decide(*, retake: bool, grade: str, grade_confidence: float, freshness: float, bruise: float) -> str:
    if retake:
        return "RETAKE"
    if grade_confidence < GRADE_CONFIDENCE_THRESHOLD:
        return "REVIEW"
    if freshness < 60.0 or bruise >= 0.5:
        return "HOLD"
    return "PASS" if freshness >= 80.0 and grade == "A" else "REVIEW"


class QualityModel:
    def __init__(self, model_dir: str | Path):
        self.transform = transforms.Compose([
            transforms.Resize((IMAGE_SIZE, IMAGE_SIZE)),
            transforms.ToTensor(),
            transforms.Normalize(mean=(0.485, 0.456, 0.406), std=(0.229, 0.224, 0.225)),
        ])
        self.models = {name: self._load(Path(model_dir) / file) for name, file in CHECKPOINTS.items()}

    @staticmethod
    def _load(path: Path) -> tuple[nn.Module, list[str]]:
        # weights_only: 모델 파일에 숨은 코드가 실행되지 않게 숫자만 읽는다.
        checkpoint = torch.load(path, map_location="cpu", weights_only=True)
        model = models.resnet18(weights=None)
        model.fc = nn.Linear(model.fc.in_features, len(checkpoint["labels"]))
        model.load_state_dict(checkpoint["model_state_dict"])
        return model.eval(), list(checkpoint["labels"])

    def _predict(self, name: str, tensor: torch.Tensor) -> tuple[str, float]:
        model, labels = self.models[name]
        with torch.inference_mode():
            confidence, index = torch.softmax(model(tensor), dim=1)[0].max(dim=0)
        return labels[int(index)], round(float(confidence), 4)

    def analyze(self, image: Image.Image) -> dict:
        features = image_features(image)
        contrast = features.pop("contrast")
        tensor = self.transform(image).unsqueeze(0)
        angle, angle_confidence = self._predict("angle", tensor)
        grade, grade_confidence = self._predict(angle, tensor)
        freshness = freshness_score(grade, features["color_score"], features["roundness_score"], features["bruise_probability"])

        retake_reason = None
        if contrast < MIN_CONTRAST:
            retake_reason = "IMAGE_TOO_PLAIN"
        elif angle_confidence < VIEW_CONFIDENCE_THRESHOLD:
            retake_reason = "VIEW_CONFIDENCE_LOW"
        decision = decide(retake=retake_reason is not None, grade=grade, grade_confidence=grade_confidence, freshness=freshness, bruise=features["bruise_probability"])
        return {
            "fruit_type": "apple",
            "angle_label": angle,
            "angle_confidence": angle_confidence,
            "view_confidence_threshold": VIEW_CONFIDENCE_THRESHOLD,
            "model_grade": grade,
            "grade_confidence": grade_confidence,
            "grade_confidence_threshold": GRADE_CONFIDENCE_THRESHOLD,
            "freshness_score": freshness,
            **features,
            "model_decision": decision,
            "action_required": {"RETAKE": "RETAKE", "PASS": "NONE"}.get(decision, "OWNER_REVIEW"),
            "retake_reason": retake_reason,
            "model_version": MODEL_VERSION,
        }
