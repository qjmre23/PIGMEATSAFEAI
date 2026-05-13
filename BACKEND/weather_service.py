import logging
import os
from typing import Any, Dict, Optional

import httpx

logger = logging.getLogger(__name__)

OPENWEATHER_BASE_URL = "https://api.openweathermap.org/data/2.5/weather"


async def fetch_weather(lat: float, lon: float) -> Optional[Dict[str, Any]]:
    """
    Fetch current weather from OpenWeather. Returns dict with:
      { temp_celsius, humidity_percent, description, wind_speed }
    or None on any failure.
    """
    api_key = os.getenv("OPENWEATHER_API_KEY")
    if not api_key:
        logger.warning("OPENWEATHER_API_KEY not set; weather disabled.")
        return None

    params = {"lat": lat, "lon": lon, "appid": api_key, "units": "metric"}
    try:
        async with httpx.AsyncClient(timeout=8.0) as client:
            r = await client.get(OPENWEATHER_BASE_URL, params=params)
            r.raise_for_status()
            data = r.json()

        temp = (data.get("main") or {}).get("temp")
        humidity = (data.get("main") or {}).get("humidity")
        desc = None
        weather_arr = data.get("weather") or []
        if weather_arr and isinstance(weather_arr, list):
            desc = (weather_arr[0] or {}).get("description")
        wind_speed = (data.get("wind") or {}).get("speed")

        return {
            "temp_celsius": float(temp) if temp is not None else None,
            "humidity_percent": float(humidity) if humidity is not None else None,
            "description": str(desc) if desc is not None else None,
            "wind_speed": float(wind_speed) if wind_speed is not None else None,
        }
    except Exception as e:
        logger.warning("OpenWeather fetch failed: %s", e)
        return None


def compute_climate_risk(weather: Optional[Dict[str, Any]]) -> str:
    if not weather:
        return "UNKNOWN"
    temp = weather.get("temp_celsius")
    humidity = weather.get("humidity_percent")
    if temp is None or humidity is None:
        return "UNKNOWN"
    try:
        temp_f = float(temp)
        hum_f = float(humidity)
    except Exception:
        return "UNKNOWN"

    if temp_f > 35 and hum_f > 80:
        return "HIGH"
    if temp_f > 30 or hum_f > 70:
        return "MODERATE"
    return "LOW"
