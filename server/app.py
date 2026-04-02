"""
Bedrock Chat Agent — FastAPI server running in ECS Fargate.

Streams responses from Amazon Nova Pro via the Bedrock Runtime VPC endpoint.
"""

import json
import os
import logging

import boto3
from fastapi import FastAPI, Request
from fastapi.responses import StreamingResponse
from pydantic import BaseModel

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = FastAPI(title="Bedrock Chat Agent", version="0.1.0")

# ---------------------------------------------------------------------------
# Bedrock client — uses the VPC endpoint automatically via private DNS
# ---------------------------------------------------------------------------

AWS_REGION = os.environ.get("AWS_REGION", "us-east-2")
MODEL_ID = os.environ.get("BEDROCK_MODEL_ID", "us.amazon.nova-pro-v1:0")
MAX_TOKENS = int(os.environ.get("BEDROCK_MAX_TOKENS", "1024"))
TEMPERATURE = float(os.environ.get("BEDROCK_TEMPERATURE", "0.7"))

bedrock = boto3.client("bedrock-runtime", region_name=AWS_REGION)


# ---------------------------------------------------------------------------
# Models
# ---------------------------------------------------------------------------

class ChatMessage(BaseModel):
    role: str  # "user" or "assistant"
    content: str


class ChatRequest(BaseModel):
    messages: list[ChatMessage]
    system: str = "You are a helpful assistant."
    stream: bool = True


# ---------------------------------------------------------------------------
# Routes
# ---------------------------------------------------------------------------

@app.get("/health")
def health():
    return {"status": "ok", "model": MODEL_ID, "region": AWS_REGION}


@app.post("/chat")
async def chat(req: ChatRequest):
    """Send a conversation to Nova Pro and stream the response back."""

    messages = [{"role": m.role, "content": [{"text": m.content}]} for m in req.messages]

    inference_config = {
        "maxTokens": MAX_TOKENS,
        "temperature": TEMPERATURE,
    }

    if req.stream:
        return StreamingResponse(
            _stream_response(messages, req.system, inference_config),
            media_type="text/event-stream",
        )
    else:
        response = bedrock.converse(
            modelId=MODEL_ID,
            messages=messages,
            system=[{"text": req.system}],
            inferenceConfig=inference_config,
        )
        text = response["output"]["message"]["content"][0]["text"]
        return {"response": text}


async def _stream_response(messages, system, inference_config):
    """Yield SSE chunks from Bedrock ConverseStream."""
    try:
        response = bedrock.converse_stream(
            modelId=MODEL_ID,
            messages=messages,
            system=[{"text": system}],
            inferenceConfig=inference_config,
        )

        for event in response["stream"]:
            if "contentBlockDelta" in event:
                delta = event["contentBlockDelta"]["delta"]
                if "text" in delta:
                    chunk = json.dumps({"type": "text", "text": delta["text"]})
                    yield f"data: {chunk}\n\n"

            elif "messageStop" in event:
                yield f"data: {json.dumps({'type': 'stop'})}\n\n"

            elif "metadata" in event:
                usage = event["metadata"].get("usage", {})
                meta = json.dumps({
                    "type": "metadata",
                    "input_tokens": usage.get("inputTokens", 0),
                    "output_tokens": usage.get("outputTokens", 0),
                })
                yield f"data: {meta}\n\n"

    except Exception as e:
        logger.exception("Bedrock streaming error")
        yield f"data: {json.dumps({'type': 'error', 'message': str(e)})}\n\n"
