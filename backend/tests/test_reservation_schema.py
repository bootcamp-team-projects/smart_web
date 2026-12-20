from unittest import TestCase, main
from pydantic import ValidationError
from backend.app.schemas.reservation_schema import ReservationPreviewRequest, ReservationCreateRequest
class ReservationRequestTest(TestCase):
    def test_valid(self):
        self.assertEqual(ReservationPreviewRequest(items=[{"slot_id": 1, "package_count": 2}]).items[0].package_count, 2)
    def test_bad_requests(self):
        for cls in (ReservationPreviewRequest, ReservationCreateRequest):
            for items in ([], [{"slot_id": 1, "package_count": 0}], [{"slot_id": -1, "package_count": 2}], [{"slot_id": 1, "package_count": -2}], [{"slot_id": 1, "package_count": True}], [{"slot_id": 1, "package_count": 2},{"slot_id": 1, "package_count": 2}]):
                with self.subTest(cls=cls.__name__, items=items):
                    with self.assertRaises(ValidationError):
                        cls(items=items)
if __name__ == "__main__":
    main()
