import argparse
import json
import sys

from snapgen.download import download_file
from snapgen.file_to_base64 import file_to_base64
from snapgen.generate_grok_video import generate_video
from snapgen.wait_until_finish import wait_for_completion


def main():
    parser = argparse.ArgumentParser()

    parser.add_argument(
        "--prompt",
        required=True
    )

    parser.add_argument(
        "--model",
        default="grok-3",
        choices=["grok-3"]
    )

    parser.add_argument(
        "--resolution",
        default="480p",
        choices=["480p", "720p"]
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
        choices=[6, 10, 15]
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
        default=[]
    )

    parser.add_argument(
        "--file-url",
        action="append",
        default=[]
    )

    parser.add_argument(
        "--output",
        help="Nome do arquivo salvo."
    )

    parser.add_argument(
        "--generate-base64",
        action="store_true"
    )

    args = parser.parse_args()

    if args.file and args.file_url:
        print(
            "Erro: utilize --file ou --file-url, mas não ambos.",
            file=sys.stderr,
        )
        sys.exit(1)

    try:

        # 1 - Geração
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

        uuid = result["uuid"]

        # 2 - Aguarda conclusão
        url = wait_for_completion(uuid)

        # 3 - Download
        filename = download_file(url, args.output)

        # 4 - JSON de saída
        output = {
            "uuid": uuid,
            "download_url": url,
            "output_file": filename
        }

        # 5 - Base64 opcional
        if args.generate_base64:
            output["base64"] = file_to_base64(filename)

        print(
            json.dumps(
                output,
                indent=2,
                ensure_ascii=False,
            )
        )

    except Exception as e:
        print(str(e), file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()