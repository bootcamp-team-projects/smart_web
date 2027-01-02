from datetime import date
from types import SimpleNamespace

import pytest
from fastapi import HTTPException
from sqlalchemy import create_engine
from sqlalchemy.orm import Session

from backend.app.models import Account, Base, Farm, HarvestSlot, MLPrediction, OwnerProfile, Product
from backend.app.services.ml_service import MLService
from backend.app.services.product_service import ProductService
from backend.app.services.quality_service import QualityService
from scripts.add_produce_samples import add_samples, next_season

FEATURES = {"past_yield_kg": 3000, "market_price": 5000, "variety": "부사", "mar_avg_temp": 8.5, "aug_sunshine": 210.0, "oct_rainfall": 65.0, "aug_humidity": 72.0}
TODAY = date(2027, 1, 2)


@pytest.fixture
def db():
    engine = create_engine("sqlite://")
    Base.metadata.create_all(engine)
    with Session(engine) as session:
        session.add(Account(account_id=1, email="o@example.test", password_hash="x", role="OWNER"))
        session.add(OwnerProfile(owner_id=1, account_id=1, owner_name="농장주", owner_phone="010-0000-0000"))
        session.add(Farm(farm_id=1, owner_id=1, farm_name="시험 농장", farm_region="시흥", farm_address="주소"))
        session.commit()
        yield session


def add_product(db, fruit_type):
    product = Product(farm_id=1, product_name="상품", fruit_type=fruit_type, variety="품종", package_unit_kg=5, base_price=1000)
    db.add(product)
    db.commit()
    return product


def predict(db, product):
    return MLService(db).create_prediction(1, {"farm_id": 1, "product_id": product.product_id, "features": FEATURES})


@pytest.mark.parametrize("fruit_type", ["PEAR", "PEACH", "CHERRY_TOMATO", "배", ""])
def test_prediction_is_refused_and_not_saved_for_other_produce(db, fruit_type):
    with pytest.raises(HTTPException) as error:
        predict(db, add_product(db, fruit_type))
    assert error.value.status_code == 422
    assert db.query(MLPrediction).count() == 0


@pytest.mark.parametrize("fruit_type", ["APPLE", "apple", "사과"])
def test_prediction_still_works_for_apples(db, monkeypatch, fruit_type):
    monkeypatch.setattr("backend.app.services.ml_service.get_ml_model", lambda: SimpleNamespace(predict=lambda _: [1500.0]))
    assert predict(db, add_product(db, fruit_type))["estimated_yield_kg"] == 3300.0


def fake_item(fruit_type):
    slot = SimpleNamespace(product=SimpleNamespace(fruit_type=fruit_type))
    return SimpleNamespace(order_item=SimpleNamespace(reservation_item=SimpleNamespace(slot=slot)))


def test_quality_analysis_is_apple_only(db, monkeypatch):
    service = QualityService(db)
    monkeypatch.setattr(service, "_get_procurement_item", lambda *_: fake_item("PEACH"))
    for call in (
        lambda: service.analyze_inspection_image(1, 1, image_url="x"),
        lambda: service.create_inspection(1, {"procurement_item_id": 1, "image_url": "x"}),
    ):
        with pytest.raises(HTTPException) as error:
            call()
        assert error.value.status_code == 422
    monkeypatch.setattr(service, "_get_procurement_item", lambda *_: fake_item("APPLE"))
    assert service.analyze_inspection_image(1, 1, image_url="x")["fruit_type"] == "apple"


def test_samples_are_reservable_when_opened_and_not_duplicated(db):
    assert len(add_samples(db, 1, today=TODAY, open_slots=True)) == 3
    db.commit()
    products = ProductService(db).list_public_products(featured=True)
    assert {p["fruit_type"] for p in products} == {"PEAR", "PEACH", "CHERRY_TOMATO"}
    assert all(message.startswith("건너뜀") for message in add_samples(db, 1, today=TODAY, open_slots=True))
    assert db.query(HarvestSlot).count() == 3


def test_samples_stay_hidden_by_default(db):
    add_samples(db, 1, today=TODAY)
    db.commit()
    assert ProductService(db).list_public_products() == []


def test_next_season_never_starts_in_the_past():
    assert next_season((5, 10), (5, 20), TODAY)[0] == date(2027, 5, 10)
    assert next_season((5, 10), (5, 20), date(2027, 5, 10))[0] == date(2028, 5, 10)
