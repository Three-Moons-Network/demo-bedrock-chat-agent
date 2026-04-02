#!/usr/bin/env python3
"""
Bedrock Chat Agent — Local terminal client.

Connects to the FastAPI server running in ECS and streams responses.

Usage:
    python chat.py                          # uses CHAT_AGENT_URL env var
    python chat.py --url https://your-alb-dns:443
    python chat.py --url http://localhost:8000   # local dev
"""

import argparse
import json
import os
import sys

import httpx

DEFAULT_URL = os.environ.get("CHAT_AGENT_URL", "http://localhost:8000")
DEFAULT_SYSTEM = "You are a helpful assistant."

BOLD = "\033[1m"
CYAN = "\033[36m"
GREEN = "\033[32m"
DIM = "\033[2m"
RESET = "\033[0m"


def stream_chat(url: str, messages: list, system: str):
    """POST to /chat and stream SSE response tokens to stdout."""
    payload = {
        "messages": messages,
        "system": system,
        "stream": True,
    }

    full_text = ""

    with httpx.Client(timeout=120.0, verify=False) as client:
        with client.stream(
            "POST",
            f"{url}/chat",
            json=payload,
            headers={"Accept": "text/event-stream"},
        ) as response:
            response.raise_for_status()

            for line in response.iter_lines():
                if not line.startswith("data: "):
                    continue

                data = json.loads(line[6:])

                if data["type"] == "text":
                    sys.stdout.write(data["text"])
                    sys.stdout.flush()
                    full_text += data["text"]

                elif data["type"] == "stop":
                    print()  # newline after response

                elif data["type"] == "metadata":
                    print(
                        f"{DIM}[tokens: {data['input_tokens']} in / "
                        f"{data['output_tokens']} out]{RESET}"
                    )

                elif data["type"] == "error":
                    print(f"\n{BOLD}Error:{RESET} {data['message']}")
                    return None

    return full_text


def check_health(url: str):
    """Verify the server is reachable."""
    try:
        r = httpx.get(f"{url}/health", timeout=5.0, verify=False)
        r.raise_for_status()
        info = r.json()
        print(f"{GREEN}Connected{RESET} to {url}")
        print(f"  Model : {info.get('model', 'unknown')}")
        print(f"  Region: {info.get('region', 'unknown')}")
        print()
        return True
    except Exception as e:
        print(f"{BOLD}Cannot reach server at {url}:{RESET} {e}")
        return False


def main():
    parser = argparse.ArgumentParser(description="Bedrock Chat Agent CLI")
    parser.add_argument("--url", default=DEFAULT_URL, help="Server URL")
    parser.add_argument("--system", default=DEFAULT_SYSTEM, help="System prompt")
    args = parser.parse_args()

    print(f"{BOLD}{CYAN}Bedrock Chat Agent{RESET}")
    print(f"Type {BOLD}/quit{RESET} to exit, {BOLD}/clear{RESET} to reset conversation\n")

    if not check_health(args.url):
        sys.exit(1)

    messages = []

    while True:
        try:
            user_input = input(f"{BOLD}You:{RESET} ").strip()
        except (EOFError, KeyboardInterrupt):
            print("\nGoodbye!")
            break

        if not user_input:
            continue

        if user_input.lower() == "/quit":
            print("Goodbye!")
            break

        if user_input.lower() == "/clear":
            messages.clear()
            print(f"{DIM}Conversation cleared.{RESET}\n")
            continue

        messages.append({"role": "user", "content": user_input})

        print(f"{BOLD}{GREEN}Assistant:{RESET} ", end="")
        response_text = stream_chat(args.url, messages, args.system)

        if response_text:
            messages.append({"role": "assistant", "content": response_text})
        else:
            # Remove failed user message
            messages.pop()
        print()


if __name__ == "__main__":
    main()
