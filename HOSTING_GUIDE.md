# Hosting Your YOLOv8 FastAPI App (Student Guide)

## Project Structure
```
your-project/
├── main.py          ← the FastAPI app
├── best.pt          ← your YOLOv8 model file
└── requirements.txt
```

---

## Running Locally (Test First!)

```bash
pip install -r requirements.txt
uvicorn main:app --reload
```

Then open: http://127.0.0.1:8000/docs — you'll see the interactive Swagger UI.

---

## How to Call the API

### Using curl
```bash
curl -X POST "http://localhost:8000/detect" \
  -H "X-Api-Key: your-secret-key-here" \
  -F "images=@photo1.jpg" \
  -F "images=@photo2.jpg"
```

### Using Python requests
```python
import requests

url = "http://localhost:8000/detect"
headers = {"X-Api-Key": "your-secret-key-here"}
files = [
    ("images", open("photo1.jpg", "rb")),
    ("images", open("photo2.jpg", "rb")),
]
response = requests.post(url, headers=headers, files=files)
print(response.json())
```

---

## Free / Cheap Hosting Options for Students

### Option 1: Render.com (Recommended for beginners — Free tier)
1. Push your project to a GitHub repo (include main.py, requirements.txt, best.pt)
2. Sign up at https://render.com
3. Click **New → Web Service** → connect your GitHub repo
4. Set:
   - **Build Command**: `pip install -r requirements.txt`
   - **Start Command**: `uvicorn main:app --host 0.0.0.0 --port $PORT`
5. Deploy — Render gives you a public URL like `https://your-app.onrender.com`

> ⚠️ Free tier spins down after inactivity (first request is slow). Upgrade to $7/mo to keep it awake.
> ⚠️ The free tier has limited RAM. If your model is large (>500MB), it may crash. Use a smaller YOLOv8 variant (yolov8n) or upgrade.

---

### Option 2: Railway.app (Free $5 credit/month)
1. Push to GitHub
2. Sign up at https://railway.app
3. New Project → Deploy from GitHub repo
4. Add environment variable: `PORT=8000`
5. Set start command: `uvicorn main:app --host 0.0.0.0 --port 8000`

---

### Option 3: Hugging Face Spaces (Free, good for ML models!)
1. Go to https://huggingface.co/spaces
2. Create a new Space → choose **Docker** as the SDK
3. Create a `Dockerfile` in your repo:

```dockerfile
FROM python:3.10-slim
WORKDIR /app
COPY requirements.txt .
RUN pip install -r requirements.txt
COPY . .
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "7860"]
```

4. Push your code + model to the Space repo
5. HuggingFace builds and hosts it for free at `https://huggingface.co/spaces/your-username/your-space`

> ✅ Great for ML models — HF Spaces has good hardware support.
> ⚠️ Make your API key an HF Secret (Settings → Repository secrets) instead of hardcoding it.

---

### Option 4: Google Cloud Run (Free tier, pay-as-you-go)
Best if you expect real traffic. Uses Docker. Steps:
1. Install Google Cloud CLI
2. Create a `Dockerfile` (same as above but port 8080)
3. Run:
```bash
gcloud run deploy yolo-api --source . --platform managed --allow-unauthenticated
```

---

## Important Notes

- **API Key Security**: Don't commit your real API key to a public GitHub repo!
  Use environment variables instead:
  ```python
  import os
  API_KEY = os.environ.get("API_KEY", "fallback-key")
  ```
  Then set `API_KEY` as an environment variable in your hosting platform.

- **Model file size**: YOLOv8 .pt files can be large. Git has a 100MB limit.
  Use [Git LFS](https://git-lfs.com) or upload the model separately and load it from a URL.

- **Cold starts**: Free hosting tiers often sleep your app. First request may take ~30 seconds.
