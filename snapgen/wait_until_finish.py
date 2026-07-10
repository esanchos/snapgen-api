import argparse
import sys
import time
import requests

from snapgen.get_item_history import get_history


POLL_INTERVAL = 5  # segundos
MAX_TIMEOUT_RETRIES = 3  # tentativas em caso de timeout na API do SnapGen


def get_output_url(result: dict) -> str | None:
    """
    Retorna a URL do primeiro vídeo ou imagem gerado.
    """

    generated_video = result.get("generated_video", [])
    if generated_video:
        url = generated_video[0].get("video_url")
        if url:
            return url

    generated_image = result.get("generated_image", [])
    if generated_image:
        url = generated_image[0].get("image_url")
        if url:
            return url

    return None


def wait_for_completion(uuid: str) -> str:
    timeout_retries = 0

    while True:
        try:
            result = get_history(uuid)
        except (requests.exceptions.ReadTimeout, requests.exceptions.Timeout) as e:
            timeout_retries += 1
            if timeout_retries > MAX_TIMEOUT_RETRIES:
                raise RuntimeError(
                    f"Timeout ao consultar status (uuid={uuid}) "
                    f"após {MAX_TIMEOUT_RETRIES} tentativas."
                ) from e
            print(
                f"[aviso] Timeout na API do SnapGen, tentativa "
                f"{timeout_retries}/{MAX_TIMEOUT_RETRIES}..."
            )
            time.sleep(POLL_INTERVAL)
            continue

        # sucesso na chamada: zera o contador de retries de timeout
        timeout_retries = 0

        status = result.get("status")

        if status == 2:
            url = get_output_url(result)
            if not url:
                raise RuntimeError("Generation completed but no output URL found.")
            return url

        elif status == 3:
            raise RuntimeError(
                result.get("error_message", "Generation failed.")
            )

        time.sleep(POLL_INTERVAL)


def main():
    parser = argparse.ArgumentParser(
        description="Aguarda a conclusão de uma geração do SnapGen."
    )

    parser.add_argument(
        "--uuid",
        required=True,
        help="UUID retornado pela geração."
    )

    args = parser.parse_args()

    sys.exit(wait_for_completion(args.uuid))


if __name__ == "__main__":
    main()