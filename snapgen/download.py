import argparse
import os
import sys
import urllib.parse
import urllib.request


def download_file(url: str, output: str | None = None) -> str:
    request = urllib.request.Request(
        url,
        headers={
            "User-Agent": "Mozilla/5.0"
        }
    )

    with urllib.request.urlopen(request) as response:
        if output is None:
            # Tenta obter o nome pelo header Content-Disposition
            content_disposition = response.headers.get("Content-Disposition")

            filename = None

            if content_disposition:
                import re

                match = re.search(r'filename="?([^"]+)"?', content_disposition)
                if match:
                    filename = match.group(1)

            # Se não existir, pega o nome da URL
            if not filename:
                path = urllib.parse.urlparse(url).path
                filename = os.path.basename(path)

            # Último fallback
            if not filename:
                filename = "downloaded_file"

        else:
            filename = output

        with open(filename, "wb") as f:
            while True:
                chunk = response.read(1024 * 1024)  # 1 MB
                if not chunk:
                    break
                f.write(chunk)

    return filename


def main():
    parser = argparse.ArgumentParser(
        description="Baixa um arquivo a partir de uma URL."
    )

    parser.add_argument(
        "--url",
        required=True,
        help="URL do arquivo."
    )

    parser.add_argument(
        "--output",
        help="Nome do arquivo de saída (opcional)."
    )

    args = parser.parse_args()

    try:
        filename = download_file(args.url, args.output)
        print(filename)
    except Exception as e:
        print(f"Erro: {e}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()