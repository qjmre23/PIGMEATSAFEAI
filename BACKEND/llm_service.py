import logging
import os
from typing import Any, Dict, Optional

import httpx

logger = logging.getLogger(__name__)

LM_MODEL_ID = "Meta-Llama-3.1-8B-Instruct-Q2_K.gguf"


def _fmt_pct(conf: float) -> str:
    return f"{conf * 100:.1f}%"


async def generate_explanation(scan_data: Dict[str, Any]) -> Optional[str]:
    """
    Best-effort call to LM Studio (OpenAI-compatible). Returns explanation text or None.
    Never raises.
    """
    base_url = os.getenv("LM_STUDIO_BASE_URL", "http://<PC_LOCAL_IP>:1234/v1").rstrip("/")

    system_msg = (
        "You are PigmeatSafeAI, an expert food safety assistant "
        "for Filipino wet market vendors and meat inspectors. "
        "You provide clear, practical, and factual safety advice "
        "about pork meat quality. Respond in 3–5 sentences only. "
        "Be direct and actionable. Do not use bullet points."
    )

    weather = scan_data.get("weather") or {}
    user_msg = (
        "A pork meat scan has produced the following results:\n"
        f"- Classification: {scan_data.get('label')} (Confidence: {_fmt_pct(float(scan_data.get('confidence') or 0.0))})\n"
        f"- Weather at scan location: {weather.get('temp_celsius')}°C, {weather.get('humidity_percent')}% humidity, {weather.get('description')}\n"
        f"- Climate Risk Level: {scan_data.get('climate_risk')}\n"
        f"- Transport Duration: {scan_data.get('transport_hours')} hours, "
        f"Cooling Used: {scan_data.get('transport_cooling')}, "
        f"Transport Type: {scan_data.get('transport_type')}\n"
        f"- Transport Risk Level: {scan_data.get('transport_risk')}\n"
        f"- Supplier: {scan_data.get('supplier_name')}, Supplier Risk: {scan_data.get('supplier_risk')}\n"
        f"- Estimated Shelf Life: {scan_data.get('shelf_life_label')}\n"
        f"- Final Decision: {scan_data.get('decision')}\n"
        "Based on these findings, provide a clear, practical "
        "explanation for why this decision was made and what the "
        "vendor or inspector should do next."
    )

    payload = {
        "model": LM_MODEL_ID,
        "messages": [
            {"role": "system", "content": system_msg},
            {"role": "user", "content": user_msg},
        ],
        "temperature": 0.3,
        "max_tokens": 512,
    }

    try:
        async with httpx.AsyncClient(timeout=10.0) as client:
            r = await client.post(f"{base_url}/chat/completions", json=payload)
            r.raise_for_status()
            data = r.json()
        text = (((data.get("choices") or [])[0] or {}).get("message") or {}).get("content")
        if isinstance(text, str):
            return text.strip() or None
        return None
    except Exception as e:
        logger.warning("LM Studio call failed (fallback to expert system): %s", e)
        return None
