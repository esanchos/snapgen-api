import argparse
import os
import sys

import requests
from dotenv import load_dotenv


# Carrega o .env
load_dotenv()

API_KEY = os.getenv("SNAPGEN_API_KEY")

if not API_KEY:
    print("Erro: variável SNAPGEN_API_KEY não encontrada no arquivo .env")
    sys.exit(1)

URL = "https://api.snapgen.ai/uapi/v1/video-gen/grok"


def generate_video(
    prompt: str,
    model: str = "grok-3",
    resolution: str = "480p",
    aspect_ratio: str = "landscape",
    duration: int = 10,
    mode: str = "custom",
    files: list[str] | None = None,
    file_urls: list[str] | None = None,
):
    headers = {
        "x-api-key": API_KEY
    }

    data = {
        "prompt": prompt,
        "model": model,
        "resolution": resolution,
        "aspect_ratio": aspect_ratio,
        "duration": duration,
        "mode": mode,
    }

    if file_urls:
        data["file_urls"] = file_urls

    request_files = []
    opened_files = []

    try:
        if files:
            for filename in files:
                f = open(filename, "rb")
                opened_files.append(f)
                request_files.append(("files", f))

        response = requests.post(
            URL,
            headers=headers,
            data=data,
            files=request_files if request_files else None,
            timeout=600,
        )

        response.raise_for_status()

        return response.json()

    finally:
        for f in opened_files:
            f.close()


def main():
    parser = argparse.ArgumentParser(
        description="Gera vídeos usando a API SnapGen."
    )

    parser.add_argument(
        "--prompt",
        required=True,
        help="Prompt do vídeo."
    )

    parser.add_argument(
        "--model",
        default="grok-3",
        choices=[
            "grok-3",
        ]
    )

    parser.add_argument(
        "--resolution",
        default="480p",
        choices=[
            "480p",
            "720p",
        ]
    )

    parser.add_argument(
        "--aspect-ratio",
        default="landscape",
        choices=[
            "landscape",
            "portrait",
            "square",
            "vertical",
            "horizontal",
        ]
    )

    parser.add_argument(
        "--duration",
        type=int,
        default=6,
        choices=[
            6,
            10,
            15,
        ]
    )

    parser.add_argument(
        "--mode",
        default="normal",
        choices=[
            "custom",
            "normal",
            "extremely-crazy",
            "extremely-spicy-or-crazy",
        ]
    )

    parser.add_argument(
        "--file",
        action="append",
        default=[],
        help="Arquivo de imagem de referência. Pode ser informado várias vezes."
    )

    parser.add_argument(
        "--file-url",
        action="append",
        default=[],
        help="URL de imagem de referência. Pode ser informado várias vezes."
    )

    args = parser.parse_args()

    if args.file and args.file_url:
        print(
            "Erro: utilize --file ou --file-url, mas não ambos ao mesmo tempo.",
            file=sys.stderr,
        )
        sys.exit(1)

    try:
        result = generate_video(
            prompt=args.prompt,
            model=args.model,
            resolution=args.resolution,
            aspect_ratio=args.aspect_ratio,
            duration=args.duration,
            mode=args.mode,
            files=args.file,
            file_urls=args.file_url,
        )

        print(result)

    except Exception as e:
        print(f"Erro: {e}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()