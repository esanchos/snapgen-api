import argparse
import json
import sys

from snapgen.download import download_file
from snapgen.file_to_base64 import file_to_base64
from snapgen.generate_grok_image import generate_image
from snapgen.wait_until_finish import wait_for_completion


def main():
    parser = argparse.ArgumentParser()

    parser.add_argument(
        "--prompt",
        required=True
    )

    parser.add_argument(
        "--file",
        action="append",
        default=[]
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

    parser.add_argument(
        "--output",
        help="Nome do arquivo salvo."
    )

    parser.add_argument(
        "--generate-base64",
        action="store_true"
    )

    args = parser.parse_args()

    try:

        # 1 - Gera a imagem
        result = generate_image(
            prompt=args.prompt,
            files=args.file,
            orientation=args.orientation,
            num_result=args.num_result,
            mode=args.mode,
        )

        uuid = result["uuid"]

        # 2 - Aguarda a conclusão e obtém a URL
        url = wait_for_completion(uuid)

        # 3 - Download
        filename = download_file(url, args.output)

        # 4 - Monta o JSON de saída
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
                ensure_ascii=False
            )
        )

    except Exception as e:
        print(str(e), file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()