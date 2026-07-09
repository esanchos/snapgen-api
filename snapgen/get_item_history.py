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


def get_history(uuid: str):
    url = f"https://api.snapgen.ai/uapi/v1/history/{uuid}"

    headers = {
        "x-api-key": API_KEY
    }

    response = requests.get(
        url,
        headers=headers,
        timeout=60
    )

    response.raise_for_status()
    return response.json()


def main():
    parser = argparse.ArgumentParser(
        description="Consulta o status de uma geração no SnapGen."
    )

    parser.add_argument(
        "--uuid",
        required=True,
        help="UUID retornado pela API de geração."
    )

    args = parser.parse_args()

    result = get_history(args.uuid)
    print(result)


if __name__ == "__main__":
    main()