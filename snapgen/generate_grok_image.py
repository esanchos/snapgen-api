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

URL = "https://api.snapgen.ai/uapi/v1/imagen/grok"


def generate_image(
    prompt: str,
    files: list[str] | None = None,
    orientation: str = "landscape",
    num_result: int = 1,
    mode: str = "SPEED",
):
    headers = {
        "x-api-key": API_KEY
    }

    data = {
        "prompt": prompt,
        "orientation": orientation,
        "num_result": num_result,
        "mode": mode,
    }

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
            timeout=300,
        )

        response.raise_for_status()
        return response.json()

    finally:
        for f in opened_files:
            f.close()


def main():
    parser = argparse.ArgumentParser()

    parser.add_argument(
        "--prompt",
        required=True,
        help="Prompt da imagem"
    )

    parser.add_argument(
        "--file",
        action="append",
        default=[],
        help="Imagem de referência. Pode ser informado várias vezes."
    )

    parser.add_argument(
        "--orientation",
        default="landscape",
        choices=["landscape", "portrait", "square"]
    )

    parser.add_argument(
        "--num-result",
        type=int,
        default=1
    )

    parser.add_argument(
        "--mode",
        default="SPEED",
        choices=["SPEED", "QUALITY"]
    )

    args = parser.parse_args()

    result = generate_image(
        prompt=args.prompt,
        files=args.file,
        orientation=args.orientation,
        num_result=args.num_result,
        mode=args.mode,
    )

    print(result)


if __name__ == "__main__":
    main()