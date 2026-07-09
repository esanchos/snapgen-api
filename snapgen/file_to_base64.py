import argparse
import base64
import os
import sys


def file_to_base64(filename: str) -> str:
    if not os.path.isfile(filename):
        raise FileNotFoundError(f"Arquivo não encontrado: {filename}")

    with open(filename, "rb") as f:
        return base64.b64encode(f.read()).decode("utf-8")


def main():
    parser = argparse.ArgumentParser(
        description="Converte um arquivo para Base64."
    )

    parser.add_argument(
        "--file",
        required=True,
        help="Arquivo a ser convertido."
    )

    args = parser.parse_args()

    try:
        print(file_to_base64(args.file))
    except Exception as e:
        print(f"Erro: {e}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()