"""배, 복숭아, 방울토마토 시험 상품과 수확 일정을 등록한다.

기본은 미리 보기이며 DB를 바꾸지 않는다.

    python scripts/add_produce_samples.py --farm-id 1
    python scripts/add_produce_samples.py --farm-id 1 --apply          # 작성 중(DRAFT)으로 등록
    python scripts/add_produce_samples.py --farm-id 1 --apply --open   # 고객이 바로 예약할 수 있게 등록

가격과 수량은 시험용으로 지어낸 값이다. 같은 농가에 같은 이름의 상품이 있으면 건너뛴다.
"""
from __future__ import annotations

import argparse
from datetime import date, datetime
from pathlib import Path
import sys

PROJECT_ROOT = Path(__file__).resolve().parents[1]
if str(PROJECT_ROOT) not in sys.path:
    sys.path.insert(0, str(PROJECT_ROOT))

from sqlalchemy import select
from sqlalchemy.orm import Session

from backend.app.core.status import HarvestSlotStatus, ProductStatus
from backend.app.models import Farm, HarvestSlot, Product

SAMPLES = [
    {"name": "신고 배 5kg", "fruit_type": "PEAR", "variety": "신고", "unit": 5, "price": 42000, "kg": 200, "start": (9, 25), "end": (10, 10)},
    {"name": "백도 복숭아 4kg", "fruit_type": "PEACH", "variety": "백도", "unit": 4, "price": 36000, "kg": 120, "start": (8, 1), "end": (8, 14)},
    {"name": "대추방울토마토 2kg", "fruit_type": "CHERRY_TOMATO", "variety": "대추방울토마토", "unit": 2, "price": 18000, "kg": 80, "start": (5, 10), "end": (5, 20)},
]
NOTICE = "수확 예정 범위는 기상과 생육 상황에 따라 조정될 수 있습니다."


def next_season(start: tuple[int, int], end: tuple[int, int], today: date) -> tuple[date, date]:
    """아직 시작하지 않은 가장 가까운 수확 기간."""
    year = today.year if date(today.year, *start) > today else today.year + 1
    return date(year, *start), date(year, *end)


def add_samples(session: Session, farm_id: int, *, today: date, open_slots: bool = False) -> list[str]:
    if session.get(Farm, farm_id) is None:
        raise SystemExit(f"농가 {farm_id}번을 찾을 수 없습니다.")
    messages = []
    for item in SAMPLES:
        exists = session.scalar(select(Product).where(Product.farm_id == farm_id, Product.product_name == item["name"]))
        if exists:
            messages.append(f"건너뜀: {item['name']} (이미 있음)")
            continue
        start, end = next_season(item["start"], item["end"], today)
        product = Product(
            farm_id=farm_id,
            product_name=item["name"],
            fruit_type=item["fruit_type"],
            variety=item["variety"],
            package_unit_kg=item["unit"],
            base_price=item["price"],
            product_status=ProductStatus.ACTIVE if open_slots else ProductStatus.HIDDEN,
        )
        session.add(product)
        session.flush()
        now = datetime.utcnow() if open_slots else None
        session.add(
            HarvestSlot(
                farm_id=farm_id,
                product_id=product.product_id,
                confirmed_harvest_start=start,
                confirmed_harvest_end=end,
                confirmed_reservable_kg=item["kg"],
                confirmed_price=item["price"],
                customer_notice=NOTICE,
                slot_status=HarvestSlotStatus.OPEN if open_slots else HarvestSlotStatus.DRAFT,
                owner_confirmed_at=now,
                opened_at=now,
            )
        )
        messages.append(f"등록: {item['name']}, 수확 {start}~{end}, {item['price']:,}원")
    return messages


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--farm-id", type=int, required=True)
    parser.add_argument("--apply", action="store_true", help="DB에 실제로 저장")
    parser.add_argument("--open", action="store_true", help="고객이 바로 예약할 수 있게 공개")
    args = parser.parse_args()

    from backend.app.core.database import SessionLocal

    with SessionLocal() as session:
        messages = add_samples(session, args.farm_id, today=date.today(), open_slots=args.open)
        if args.apply:
            session.commit()
        else:
            session.rollback()
    print("\n".join(messages))
    print("DB에 저장했습니다." if args.apply else "미리 보기입니다. 저장하려면 --apply를 붙이세요.")


if __name__ == "__main__":
    main()
