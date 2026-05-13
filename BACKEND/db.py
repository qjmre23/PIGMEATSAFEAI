import asyncio
import logging
import os
from datetime import datetime, timezone
from typing import Any, Dict, Optional

from motor.motor_asyncio import AsyncIOMotorClient, AsyncIOMotorDatabase

logger = logging.getLogger(__name__)


_client: Optional[AsyncIOMotorClient] = None
_db: Optional[AsyncIOMotorDatabase] = None


def _utc_now() -> datetime:
    return datetime.now(timezone.utc)


def init_db() -> None:
    """
    Initialize a single Motor client for the process.
    Safe to call multiple times.
    """
    global _client, _db
    if _client is not None:
        return

    mongo_uri = os.getenv("MONGODB_URI")
    if not mongo_uri:
        logger.warning("MONGODB_URI not set; MongoDB features disabled.")
        return

    _client = AsyncIOMotorClient(mongo_uri)
    _db = _client["pigmeatsafe_db"]
    logger.info("MongoDB client initialized (db=pigmeatsafe_db).")


def get_db() -> Optional[AsyncIOMotorDatabase]:
    return _db


async def save_scan_session(session_data: Dict[str, Any]) -> None:
    """
    Best-effort async save of a full scan session.
    Never raises (so API responses are not affected).
    """
    db = get_db()
    if db is None:
        return
    try:
        data = dict(session_data)
        data.setdefault("scan_date", _utc_now())
        await db["scan_sessions"].insert_one(data)
    except Exception as e:
        logger.warning("Failed to save scan session: %s", e)


def schedule_background_save(session_data: Dict[str, Any]) -> None:
    """
    Fire-and-forget background save without blocking request path.
    """
    try:
        asyncio.create_task(save_scan_session(session_data))
    except RuntimeError:
        # If event loop isn't running yet, just skip.
        logger.warning("Event loop not running; skipped background save.")
