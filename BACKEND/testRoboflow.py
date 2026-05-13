# 1. Import the library
from inference_sdk import InferenceHTTPClient

# 2. Connect to your workflow
client = InferenceHTTPClient(
    api_url="https://serverless.roboflow.com",
    api_key="5Cti5pTWDpGjzb5xDYSA"
)

# 3. Run your workflow on an image
result = client.run_workflow(
    workspace_name="ia-project-qbfv8",
    workflow_id="detect-and-classify",
    images={
        "image": "C:\\Users\\iooosef\\Documents\\MEATALYZER\\downFromMix96And99\\val\\images\\2-21-_JPG.rf.cf17362ec44f3cfd01fc6d86fe9ffd77.jpg" # Path to your image file
    },
    use_cache=True # Speeds up repeated requests
)

# 4. Get your results
print(result)