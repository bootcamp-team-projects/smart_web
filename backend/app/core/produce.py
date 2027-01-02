from fastapi import HTTPException

from backend.app.models.product import Product

APPLE_CODES = {"apple", "사과"}


def require_apple(product: Product | None) -> None:
    """수확량 예측과 품질 분석 모델은 사과 자료로만 만들었다. 다른 작물에는 결과를 내지 않는다."""
    fruit_type = (product.fruit_type if product else "") or ""
    if fruit_type.strip().lower() not in APPLE_CODES:
        raise HTTPException(
            status_code=422,
            detail="AI 분석은 사과만 지원합니다. 다른 작물은 농가가 직접 확인해 입력해 주세요.",
        )
