import logging
from datetime import datetime, timezone
from typing import Any, Dict, List, Optional

from db import get_db

logger = logging.getLogger(__name__)


def _utc_now() -> datetime:
    return datetime.now(timezone.utc)


def _supplier_key(name: str) -> str:
    return (name or "").strip().lower()


def _compute_risk_level(total_scans: int, adulterated_count: int) -> str:
    if total_scans <= 0:
        return "UNKNOWN"
    pct = (adulterated_count / total_scans) * 100.0
    if pct > 50:
        return "HIGH"
    if pct > 25:
        return "MODERATE"
    return "LOW"


async def get_supplier_risk(supplier_name: Optional[str]) -> str:
    if not supplier_name:
        return "UNKNOWN"
    db = get_db()
    if db is None:
        return "UNKNOWN"
    try:
        key = _supplier_key(supplier_name)
        doc = await db["suppliers"].find_one({"supplier_key": key})
        if not doc:
            return "UNKNOWN"
        return str(doc.get("risk_level") or "UNKNOWN")
    except Exception as e:
        logger.warning("get_supplier_risk failed: %s", e)
        return "UNKNOWN"


async def upsert_supplier_and_log_scan(
    supplier_name: Optional[str],
    supplier_id: Optional[str],
    label: str,
    confidence: float,
    climate_risk: str,
    transport_risk: str,
    decision: str,
    shelf_life_hours: float,
) -> str:
    """
    Best-effort supplier upsert + scan log. Returns supplier_risk.
    """
    if not supplier_name:
        return "UNKNOWN"

    db = get_db()
    if db is None:
        return "UNKNOWN"

    key = _supplier_key(supplier_name)
    now = _utc_now()

    try:
        existing = await db["suppliers"].find_one({"supplier_key": key})
        prev_total = int((existing or {}).get("total_scans") or 0)
        prev_adul = int((existing or {}).get("adulterated_count") or 0)
        prev_fresh = int((existing or {}).get("fresh_count") or 0)
        prev_risk = str((existing or {}).get("risk_level") or "UNKNOWN")

        # If new supplier (first scan), response should be UNKNOWN per spec.
        is_new_supplier = existing is None or prev_total == 0

        new_total = prev_total + 1
        new_adul = prev_adul + (1 if label == "adulterated" else 0)
        new_fresh = prev_fresh + (1 if label == "fresh_meat" else 0)
        new_risk = _compute_risk_level(new_total, new_adul)

        await db["suppliers"].update_one(
            {"supplier_key": key},
            {
                "$set": {
                    "supplier_name": supplier_name,
                    "supplier_id": supplier_id,
                    "total_scans": new_total,
                    "fresh_count": new_fresh,
                    "adulterated_count": new_adul,
                    "risk_level": new_risk,
                    "last_scan_date": now,
                },
                "$setOnInsert": {"created_at": now, "supplier_key": key},
            },
            upsert=True,
        )

        await db["supplier_scans"].insert_one(
            {
                "supplier_name": supplier_name,
                "supplier_id": supplier_id,
                "scan_date": now,
                "label": label,
                "confidence": float(confidence),
                "climate_risk": climate_risk,
                "transport_risk": transport_risk,
                "decision": decision,
                "shelf_life_hours": float(shelf_life_hours),
            }
        )

        return "UNKNOWN" if is_new_supplier else prev_risk
    except Exception as e:
        logger.warning("Supplier upsert/log failed: %s", e)
        return "UNKNOWN"


async def get_all_suppliers() -> List[Dict[str, Any]]:
    db = get_db()
    if db is None:
        return []
    try:
        cursor = db["suppliers"].find({}).sort("last_scan_date", -1)
        docs = await cursor.to_list(length=1000)
        out = []
        for d in docs:
            d["_id"] = str(d.get("_id"))
            out.append(d)
        return out
    except Exception as e:
        logger.warning("get_all_suppliers failed: %s", e)
        return []


async def get_supplier_scans(supplier_name: str) -> List[Dict[str, Any]]:
    db = get_db()
    if db is None:
        return []
    try:
        key = _supplier_key(supplier_name)
        cursor = db["supplier_scans"].find(
            {"supplier_name": {"$regex": f"^{supplier_name}$", "$options": "i"}}
        ).sort("scan_date", -1)
        docs = await cursor.to_list(length=2000)
        out = []
        for d in docs:
            d["_id"] = str(d.get("_id"))
            out.append(d)
        return out
    except Exception as e:
        logger.warning("get_supplier_scans failed: %s", e)
        return []

