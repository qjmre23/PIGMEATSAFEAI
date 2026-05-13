from fastapi import FastAPI, File, UploadFile, Header, HTTPException, Depends, Form
from fastapi.responses import JSONResponse
from fastapi.responses import FileResponse
from fastapi.middleware.cors import CORSMiddleware
from ultralytics import YOLO
from openai import AsyncOpenAI
from PIL import Image
import asyncio
import io
import json
import logging
import os
from typing import List

from dotenv import load_dotenv

from db import init_db, schedule_background_save
from decision_engine import compute_decision
from expert_system import generate_findings
from llm_service import generate_explanation
from shelf_life_service import compute_shelf_life
from supplier_service import (
    get_all_suppliers,
    get_supplier_scans,
    get_supplier_risk,
    upsert_supplier_and_log_scan,
)
from transport_service import compute_transport_risk
from weather_service import compute_climate_risk, fetch_weather

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s",
    datefmt="%Y-%m-%d %H:%M:%S",
)
logger = logging.getLogger(__name__)

load_dotenv()

app = FastAPI(title="YOLOv8 Detection API")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

# API key for legacy endpoints (/detect). Keep configurable (do not hardcode secrets).
API_KEY = os.getenv("API_KEY", "jannalyncruz")

# Load your YOLOv8 model (put your .pt file in the same folder)
model = YOLO("meatalyzer_best_v1.pt")

# OpenAI async client (reads OPENAI_API_KEY from environment)
openai_client = AsyncOpenAI(api_key=os.environ.get("OPENAI_KEY"))

# Load prompt config once at startup
with open("prompt.json") as f:
    PROMPT_CONFIG = json.load(f)


def build_pre_screen_prompt() -> str:
    tmpl = PROMPT_CONFIG["pre_screen_user_prompt_template"]
    parts = [tmpl["task"]]

    rules = tmpl["inspection_rules"]
    parts.append("FRESH MEAT indicators:")
    for ind in rules["fresh_meat"]["indicators"]:
        parts.append(f"  [{ind['id']}] {ind['attribute'].upper()}: {ind['description']} ({ind['note']})")

    parts.append("ADULTERATED MEAT indicators:")
    for ind in rules["adulterated_meat"]["indicators"]:
        parts.append(f"  [{ind['id']}] {ind['attribute'].upper()}: {ind['description']} ({ind['note']})")

    output_fmt = tmpl["output_format"]
    parts.append(output_fmt["instruction"])
    parts.append(json.dumps(output_fmt["schema"], indent=2))

    return "\n\n".join(parts)


def yolo_verdict(detections: list) -> str:
    """Return 'fresh' or 'adulterated' based on majority class; ties go to adulterated."""
    counts = {}
    for d in detections:
        counts[d["class_name"]] = counts.get(d["class_name"], 0) + 1
    fresh = counts.get("fresh", 0)
    adulterated = counts.get("adulterated", 0)
    return "fresh" if fresh > adulterated else "adulterated"

def verify_key(x_api_key: str = Header(...)):
    """Dependency that checks the API key from the X-Api-Key header."""
    if x_api_key != API_KEY:
        raise HTTPException(status_code=401, detail="Invalid or missing API key.")
    return x_api_key

@app.get("/test")
def test():
    return FileResponse("scooba.gif", media_type="image/gif")

@app.get("/")
def root():
    return {"message": "YOLOv8 Detection API is running."}


@app.on_event("startup")
async def _startup():
    init_db()


def _map_label(raw: str) -> str:
    # Existing model classes appear to be "fresh" or "adulterated".
    if (raw or "").strip().lower() == "fresh":
        return "fresh_meat"
    if (raw or "").strip().lower() == "fresh_meat":
        return "fresh_meat"
    return "adulterated"


def _best_bbox_and_label(detections: list) -> tuple:
    if not detections:
        return None, "adulterated", 0.0
    best = max(detections, key=lambda d: float(d.get("confidence") or 0.0))
    bbox = best.get("bbox")
    raw_label = best.get("class_name") or "adulterated"
    conf = float(best.get("confidence") or 0.0)
    return bbox, _map_label(str(raw_label)), conf


@app.post("/predict")
async def predict(
    image: UploadFile = File(...),
    lat: float | None = Form(default=None),
    lon: float | None = Form(default=None),
    transport_hours: float | None = Form(default=None),
    transport_cooling: bool = Form(default=False),
    transport_type: str = Form(default="Unknown"),
    transport_notes: str = Form(default=""),
    supplier_name: str | None = Form(default=None),
    supplier_id: str | None = Form(default=None),
):
    """
    PigmeatSafeAI prediction endpoint.
    Accepts multipart/form-data with:
      - image (file)
      - optional lat/lon
      - optional transport fields
      - optional supplier fields
    """
    # ---- Read image, run YOLO (keep inference logic consistent with existing) ----
    contents = await image.read()
    pil_image = Image.open(io.BytesIO(contents)).convert("RGB")
    results = model(pil_image)

    detections = []
    for result in results:
        for box in result.boxes:
            if float(box.conf[0]) < 0.8:
                continue
            detections.append(
                {
                    "class_id": int(box.cls[0]),
                    "class_name": model.names[int(box.cls[0])],
                    "confidence": round(float(box.conf[0]), 4),
                    "bbox": {
                        "x1": round(float(box.xyxy[0][0]), 2),
                        "y1": round(float(box.xyxy[0][1]), 2),
                        "x2": round(float(box.xyxy[0][2]), 2),
                        "y2": round(float(box.xyxy[0][3]), 2),
                    },
                }
            )

    bbox, label, confidence = _best_bbox_and_label(detections)

    # ---- Weather + climate risk (best-effort) ----
    weather = None
    climate_risk = "UNKNOWN"
    if lat is not None and lon is not None:
        weather = await fetch_weather(lat, lon)
        climate_risk = compute_climate_risk(weather)

    # ---- Transport risk ----
    trisk, trisk_note = compute_transport_risk(
        transport_hours=transport_hours,
        transport_cooling=transport_cooling,
        transport_type=transport_type or "Unknown",
    )

    # ---- Supplier risk + upsert/log (best-effort) ----
    supplier_risk = await get_supplier_risk(supplier_name)

    # ---- Shelf life ----
    shelf_life_hours, shelf_life_label = compute_shelf_life(
        label=label,
        confidence=confidence,
        climate_risk=climate_risk,
        transport_risk=trisk,
    )

    # ---- Decision ----
    decision = compute_decision(
        label=label,
        confidence=confidence,
        climate_risk=climate_risk,
        transport_risk=trisk,
        supplier_risk=supplier_risk,
        shelf_life_hours=shelf_life_hours,
    )

    # ---- Expert system findings (always present) ----
    findings = generate_findings(label=label, confidence=confidence)

    # ---- LLM explanation (best-effort; fallback is findings-only) ----
    scan_data_for_llm = {
        "label": label,
        "confidence": confidence,
        "weather": weather,
        "climate_risk": climate_risk,
        "transport_hours": transport_hours,
        "transport_cooling": transport_cooling,
        "transport_type": transport_type,
        "transport_risk": trisk,
        "supplier_name": supplier_name,
        "supplier_risk": supplier_risk,
        "shelf_life_label": shelf_life_label,
        "decision": decision,
    }
    llm_explanation = await generate_explanation(scan_data_for_llm)

    # ---- Supplier upsert + scan log (best-effort; should not block response) ----
    # Per spec: response supplier_risk should be UNKNOWN for first scan.
    # We compute that inside supplier_service by returning UNKNOWN if new.
    supplier_risk = await upsert_supplier_and_log_scan(
        supplier_name=supplier_name,
        supplier_id=supplier_id,
        label=label,
        confidence=confidence,
        climate_risk=climate_risk,
        transport_risk=trisk,
        decision=decision,
        shelf_life_hours=shelf_life_hours,
    )

    response = {
        "label": label,
        "confidence": float(confidence),
        "bbox": [bbox["x1"], bbox["y1"], bbox["x2"], bbox["y2"]] if bbox else None,
        "findings": findings,
        "weather": weather if weather is not None else None,
        "climate_risk": climate_risk,
        "transport_risk": trisk,
        "transport_risk_note": trisk_note,
        "supplier_risk": supplier_risk,
        "shelf_life_hours": float(shelf_life_hours),
        "shelf_life_label": shelf_life_label,
        "decision": decision,
        "llm_explanation": llm_explanation,
    }

    # ---- Background session storage (best-effort) ----
    schedule_background_save(
        {
            "label": label,
            "confidence": float(confidence),
            "bbox": response["bbox"],
            "findings": findings,
            "weather": response["weather"],
            "climate_risk": climate_risk,
            "transport_hours": transport_hours,
            "transport_cooling": bool(transport_cooling),
            "transport_type": transport_type,
            "transport_risk": trisk,
            "supplier_name": supplier_name,
            "supplier_id": supplier_id,
            "supplier_risk": supplier_risk,
            "shelf_life_hours": float(shelf_life_hours),
            "shelf_life_label": shelf_life_label,
            "decision": decision,
            "llm_explanation": llm_explanation,
            "lat": lat,
            "lon": lon,
        }
    )

    return JSONResponse(content=response)


@app.get("/suppliers")
async def suppliers():
    return JSONResponse(content={"suppliers": await get_all_suppliers()})


@app.get("/suppliers/{supplier_name}/scans")
async def supplier_scans(supplier_name: str):
    return JSONResponse(content={"scans": await get_supplier_scans(supplier_name)})


@app.post("/detect")
async def detect(
    images: List[UploadFile] = File(...),
    api_key: str = Depends(verify_key),
):
    """
    Accepts 1–10 images, runs YOLOv8 detection on each,
    and returns the results as JSON.

    Headers required:
        X-Api-Key: your-secret-key-here

    Body (multipart/form-data):
        images: up to 10 image files
    """
    if len(images) > 10:
        raise HTTPException(
            status_code=400,
            detail="Too many images. Maximum is 10 per request."
        )

    results_out = []

    for img_file in images:
        # Read raw bytes and convert to PIL Image
        contents = await img_file.read()
        pil_image = Image.open(io.BytesIO(contents)).convert("RGB")

        # Run inference
        results = model(pil_image)

        detections = []
        for result in results:
            for box in result.boxes:
                if float(box.conf[0]) < 0.8:
                    continue
                detections.append({
                    "class_id": int(box.cls[0]),
                    "class_name": model.names[int(box.cls[0])],
                    "confidence": round(float(box.conf[0]), 4),
                    "bbox": {
                        # x1, y1, x2, y2  (pixel coordinates)
                        "x1": round(float(box.xyxy[0][0]), 2),
                        "y1": round(float(box.xyxy[0][1]), 2),
                        "x2": round(float(box.xyxy[0][2]), 2),
                        "y2": round(float(box.xyxy[0][3]), 2),
                    },
                })

        detection_summary = ", ".join(
            f"{d['class_name']} ({d['confidence']*100:.1f}%)" for d in detections
        ) or "none"
        logger.info(
            "[detect] file=%s | total=%d | detections=[%s]",
            img_file.filename, len(detections), detection_summary,
        )

        results_out.append({
            "filename": img_file.filename,
            "detections": detections,
            "total_detections": len(detections),
        })

    return JSONResponse(content={"results": results_out})


async def analyze_one(image: UploadFile) -> dict:
    """Run the full OpenAI pre-screen + YOLO pipeline for a single image."""
    contents = await image.read()
    pil_image = Image.open(io.BytesIO(contents)).convert("RGB")

    # --- Upload image to OpenAI Files API (retry once on transient auth failure) ---
    file_tuple = (image.filename or "image.jpg", contents, image.content_type or "image/jpeg")
    for attempt in range(2):
        try:
            uploaded = await openai_client.files.create(file=file_tuple, purpose="vision")
            break
        except Exception as e:
            if attempt == 0:
                logger.warning("[analyze] file=%s | upload attempt 1 failed (%s), retrying...", image.filename, e)
            else:
                raise
    file_id = uploaded.id

    try:
        # --- OpenAI pre-screen: is it meat? + collect findings for both classes ---
        pre_screen_prompt = build_pre_screen_prompt()
        response = await openai_client.responses.create(
            model="gpt-4.1-mini",
            instructions=PROMPT_CONFIG["pre_screen_system_prompt"],
            input=[{
                "role": "user",
                "content": [
                    {"type": "input_text", "text": pre_screen_prompt},
                    {"type": "input_image", "file_id": file_id},
                ],
            }],
        )

        try:
            pre_screen = json.loads(response.output_text)
        except json.JSONDecodeError:
            pre_screen = {"is_meat": False}

        logger.info("[analyze] file=%s | is_meat=%s", image.filename, pre_screen.get("is_meat"))

        # --- Not meat: skip YOLO entirely ---
        if not pre_screen.get("is_meat", False):
            return {
                "filename": image.filename,
                "yolo_detections": [],
                "total_detections": 0,
                "analysis": None,
            }

        # --- YOLO inference (only runs if OpenAI confirmed it's meat) ---
        detections = []
        yolo_results = model(pil_image)
        for result in yolo_results:
            for box in result.boxes:
                if float(box.conf[0]) < 0.8:
                    continue
                detections.append({
                    "class_id": int(box.cls[0]),
                    "class_name": model.names[int(box.cls[0])],
                    "confidence": round(float(box.conf[0]), 4),
                    "bbox": {
                        "x1": round(float(box.xyxy[0][0]), 2),
                        "y1": round(float(box.xyxy[0][1]), 2),
                        "x2": round(float(box.xyxy[0][2]), 2),
                        "y2": round(float(box.xyxy[0][3]), 2),
                    },
                })

        detection_summary = ", ".join(
            f"{d['class_name']} ({d['confidence']*100:.1f}%)" for d in detections
        ) or "none"
        logger.info(
            "[analyze] file=%s | total=%d | detections=[%s]",
            image.filename, len(detections), detection_summary,
        )

        # --- Filter OpenAI findings to match YOLO verdict ---
        analysis = None
        if detections:
            verdict = yolo_verdict(detections)
            branch = pre_screen.get(verdict)
            if branch:
                top_conf = max(d["confidence"] for d in detections)
                analysis = {
                    "verdict": verdict,
                    "confidence": f"{top_conf * 100:.1f}%",
                    **branch,
                }
            logger.info("[analyze] file=%s | verdict=%s | analysis=%s", image.filename, verdict, json.dumps(analysis))

    finally:
        await openai_client.files.delete(file_id)

    return {
        "filename": image.filename,
        "yolo_detections": detections,
        "total_detections": len(detections),
        "analysis": analysis,
    }


@app.post("/analyze")
async def analyze(
    images: List[UploadFile] = File(...),
):
    """
    Accepts 1–10 images, runs YOLO detection on each, then sends each image
    and a structured prompt to OpenAI for a full forensic quality analysis.
    All images are processed concurrently.

    Body (multipart/form-data):
        images: one or more image files (max 10)
    """
    if len(images) > 10:
        raise HTTPException(
            status_code=400,
            detail="Too many images. Maximum is 10 per request."
        )

    results = await asyncio.gather(*[analyze_one(img) for img in images])
    return JSONResponse(content={"results": list(results)})
