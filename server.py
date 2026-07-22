"""
SnapGen MCP Server
===================

Servidor MCP (Model Context Protocol) para geração de imagens e vídeos
usando a API do SnapGen (modelos Grok).

Este arquivo deve ficar na MESMA PASTA que:
  - o pacote `snapgen/` (download.py, file_to_base64.py, generate_grok_image.py,
    generate_grok_video.py, get_item_history.py, wait_until_finish.py)
  - o arquivo `.env` com a variável SNAPGEN_API_KEY

Ele não reimplementa nada: apenas expõe como ferramentas MCP as mesmas
funções já usadas pelos scripts `snapgen_create_image.py` e
`snapgen_create_video.py`.

Ferramentas expostas:
  - criar_imagem            -> gera uma imagem (com ou sem referência local) e a exibe
  - criar_video             -> gera um vídeo (com referência local, URL, ou nenhuma)
  - consultar_status        -> consulta o status bruto de uma geração pelo UUID
  - listar_imagens_referencia -> lista imagens disponíveis numa subpasta (ex: generated/images)
"""

import base64
import os
import sys
import traceback
from datetime import datetime
from pathlib import Path
from typing import Optional

from mcp.server.fastmcp import FastMCP, Image

# Garante que o pacote local "snapgen" seja importável independente de onde
# o processo MCP for iniciado (o Claude Desktop costuma iniciar em outra cwd).
BASE_DIR = Path(__file__).resolve().parent
sys.path.insert(0, str(BASE_DIR))

from snapgen.download import download_file  # noqa: E402
from snapgen.file_to_base64 import file_to_base64  # noqa: E402
from snapgen.generate_grok_image import generate_image as _generate_image  # noqa: E402
from snapgen.generate_grok_video import generate_video as _generate_video  # noqa: E402
from snapgen.get_item_history import get_history  # noqa: E402
from snapgen.wait_until_finish import wait_for_completion  # noqa: E402

OUTPUT_DIR = BASE_DIR / "generated"
IMAGES_DIR = OUTPUT_DIR / "images"
VIDEOS_DIR = OUTPUT_DIR / "videos"
IMAGES_DIR.mkdir(parents=True, exist_ok=True)
VIDEOS_DIR.mkdir(parents=True, exist_ok=True)

mcp = FastMCP("snapgen")


def _resolve_local_path(caminho: str) -> str:
    """Resolve um caminho local relativo à pasta onde este server.py está."""
    p = Path(caminho)
    if p.is_absolute():
        return str(p)
    return str((BASE_DIR / p).resolve())


def _timestamp() -> str:
    return datetime.now().strftime("%Y%m%d_%H%M%S")


def _garantir_extensao(nome_arquivo: str, extensao_padrao: str) -> str:
    """Garante que o nome de arquivo tenha alguma extensão."""
    if "." not in Path(nome_arquivo).name:
        return f"{nome_arquivo}{extensao_padrao}"
    return nome_arquivo


@mcp.tool()
def criar_imagem(
    prompt: str,
    imagens_referencia: Optional[list[str]] = None,
    orientation: str = "landscape",
    num_result: int = 1,
    mode: str = "SPEED",
    nome_arquivo: Optional[str] = None,
    incluir_base64_no_texto: bool = False,
) -> list:
    """
    Gera uma imagem a partir de um prompt de texto, opcionalmente usando uma
    ou mais imagens de referência locais (ex: "generated/images/hana.jpg") para orientar
    personagem, estilo ou composição.

    A imagem é sempre salva localmente em generated/images/ e é retornada
    também como conteúdo visual (base64), para ser exibida diretamente na
    conversa.

    Args:
        prompt: Descrição da imagem a ser gerada.
        imagens_referencia: Lista de caminhos locais de imagens de referência.
            Podem ser relativos à pasta deste server.py (ex: "generated/images/hana.jpg")
            ou absolutos. Opcional.
        orientation: "landscape", "portrait" ou "square". Padrão "landscape".
        num_result: Quantidade de imagens solicitadas à API. Padrão 1.
            Observação: apenas a primeira imagem gerada é baixada e retornada.
        mode: "SPEED" ou "QUALITY". Padrão "SPEED".
        nome_arquivo: Nome do arquivo a salvar (ex: "cena_01.jpg"). Se omitido,
            um nome com timestamp é gerado automaticamente.
        incluir_base64_no_texto: se True, também inclui a string base64 completa
            no texto de retorno (além de exibir a imagem). Padrão False.
    """
    try:
        arquivos_resolvidos: list[str] = []
        if imagens_referencia:
            for caminho in imagens_referencia:
                resolvido = _resolve_local_path(caminho)
                if not os.path.isfile(resolvido):
                    return [f"Erro: imagem de referência não encontrada: {resolvido}"]
                arquivos_resolvidos.append(resolvido)

        resultado = _generate_image(
            prompt=prompt,
            files=arquivos_resolvidos,
            orientation=orientation,
            num_result=num_result,
            mode=mode,
        )

        uuid = resultado["uuid"]
        url = wait_for_completion(uuid)

        if nome_arquivo:
            destino = str(IMAGES_DIR / _garantir_extensao(nome_arquivo, ".jpg"))
        else:
            destino = str(IMAGES_DIR / f"imagem_{_timestamp()}.jpg")

        caminho_final = download_file(url, destino)

        info = (
            "Imagem gerada com sucesso.\n"
            f"UUID: {uuid}\n"
            f"Arquivo salvo em: {caminho_final}\n"
            f"URL temporária: {url}"
        )

        if incluir_base64_no_texto:
            info += f"\nBase64:\n{file_to_base64(caminho_final)}"

        return [info, Image(path=caminho_final)]

    except Exception as e:
        return [f"Erro ao gerar imagem: {e}\n{traceback.format_exc(limit=2)}"]


@mcp.tool()
def criar_video(
    prompt: str,
    imagens_referencia: Optional[list[str]] = None,
    urls_referencia: Optional[list[str]] = None,
    model: str = "grok-3",
    resolution: str = "480p",
    aspect_ratio: str = "landscape",
    duration: int = 6,
    mode: str = "normal",
    nome_arquivo: Optional[str] = None,
    incluir_base64_no_texto: bool = False,
) -> str:
    """
    Gera um vídeo a partir de um prompt de texto, opcionalmente usando
    imagens de referência locais OU URLs de imagens de referência (nunca
    ambos ao mesmo tempo).

    O vídeo é sempre salvo localmente em generated/videos/.

    Args:
        prompt: Descrição do vídeo a ser gerado.
        imagens_referencia: Lista de caminhos locais de imagens de referência
            (relativos a este server.py ou absolutos). Não pode ser combinado
            com urls_referencia.
        urls_referencia: Lista de URLs de imagens de referência. Não pode ser
            combinado com imagens_referencia.
        model: Modelo utilizado. Atualmente apenas "grok-3".
        resolution: "480p" ou "720p".
        aspect_ratio: "landscape", "portrait", "square", "vertical" ou "horizontal".
        duration: Duração em segundos: 6, 10 ou 15.
        mode: "custom", "normal", "extremely-crazy" ou "extremely-spicy-or-crazy".
        nome_arquivo: Nome do arquivo a salvar (ex: "cena_01.mp4"). Se omitido,
            um nome com timestamp é gerado automaticamente.
        incluir_base64_no_texto: se True, inclui a string base64 completa do
            vídeo no texto de retorno. Não recomendado para vídeos longos.
    """
    try:
        if imagens_referencia and urls_referencia:
            return "Erro: utilize imagens_referencia OU urls_referencia, nunca ambos ao mesmo tempo."

        arquivos_resolvidos: list[str] = []
        if imagens_referencia:
            for caminho in imagens_referencia:
                resolvido = _resolve_local_path(caminho)
                if not os.path.isfile(resolvido):
                    return f"Erro: imagem de referência não encontrada: {resolvido}"
                arquivos_resolvidos.append(resolvido)

        resultado = _generate_video(
            prompt=prompt,
            model=model,
            resolution=resolution,
            aspect_ratio=aspect_ratio,
            duration=duration,
            mode=mode,
            files=arquivos_resolvidos,
            file_urls=urls_referencia or [],
        )

        uuid = resultado["uuid"]
        url = wait_for_completion(uuid)

        if nome_arquivo:
            destino = str(VIDEOS_DIR / _garantir_extensao(nome_arquivo, ".mp4"))
        else:
            destino = str(VIDEOS_DIR / f"video_{_timestamp()}.mp4")

        caminho_final = download_file(url, destino)

        info = (
            "Vídeo gerado com sucesso.\n"
            f"UUID: {uuid}\n"
            f"Arquivo salvo em: {caminho_final}\n"
            f"URL temporária: {url}"
        )

        if incluir_base64_no_texto:
            info += f"\nBase64:\n{file_to_base64(caminho_final)}"

        return info

    except Exception as e:
        return f"Erro ao gerar vídeo: {e}\n{traceback.format_exc(limit=2)}"


@mcp.tool()
def consultar_status(uuid: str) -> str:
    """
    Consulta o status bruto (JSON) de uma geração de imagem ou vídeo pelo
    UUID retornado por criar_imagem/criar_video. Útil para depuração quando
    algo dá errado no meio do caminho.
    """
    try:
        return str(get_history(uuid))
    except Exception as e:
        return f"Erro ao consultar status: {e}"


@mcp.tool()
def listar_imagens_referencia(subpasta: str = "refs") -> str:
    """
    Lista as imagens de referência disponíveis em uma subpasta local
    (por padrão "generated/images/", relativa a este server.py), para facilitar a
    escolha de qual usar como referência em criar_imagem ou criar_video.
    """
    pasta = BASE_DIR / subpasta
    if not pasta.is_dir():
        return f"Pasta não encontrada: {pasta}"

    extensoes = {".jpg", ".jpeg", ".png", ".webp"}
    arquivos = sorted(
        str(p.relative_to(BASE_DIR))
        for p in pasta.rglob("*")
        if p.is_file() and p.suffix.lower() in extensoes
    )

    if not arquivos:
        return f"Nenhuma imagem encontrada em {pasta}"

    return "\n".join(arquivos)


if __name__ == "__main__":
    mcp.run()
