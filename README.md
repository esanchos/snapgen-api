# SnapGen CLI + MCP Server

Uma coleção de scripts Python para geração de imagens e vídeos utilizando a API do SnapGen,
além de um servidor MCP (`server.py`) que expõe essas mesmas capacidades como ferramentas
para o Claude Desktop (ou qualquer cliente MCP).

## Requisitos

* Python 3.10+
* Conta no SnapGen com uma API Key

Instale as dependências:

```bash
pip install -r requirements.txt
```

---

# Servidor MCP (`server.py`)

`server.py` fica na mesma pasta que o pacote `snapgen/` e reaproveita diretamente as
funções já usadas pelos scripts de linha de comando (`generate_image`, `generate_video`,
`wait_for_completion`, `download_file`, `file_to_base64`) — ele é só a camada de interface MCP.

## Ferramentas expostas

| Ferramenta                   | Descrição                                                                                     |
| ----------------------------- | ---------------------------------------------------------------------------------------------- |
| `criar_imagem`                 | Gera uma imagem a partir de um prompt, com ou sem imagem(ns) de referência local(is), salva o arquivo em `generated/images/` e exibe a imagem na conversa. |
| `criar_video`                  | Gera um vídeo a partir de um prompt, com imagem(ns) de referência local(is) **ou** URL(s) de referência, salvando o arquivo em `generated/videos/`. |
| `consultar_status`             | Consulta o status bruto de uma geração pelo UUID (debug).                                     |
| `listar_imagens_referencia`    | Lista as imagens disponíveis numa subpasta local (padrão `generated/images/`).               |

Todo arquivo gerado é salvo automaticamente em disco dentro de `generated/images/` ou
`generated/videos/`, com nome baseado em timestamp (ou no `nome_arquivo` informado).
Para imagens, o conteúdo também é devolvido em base64 (via `mcp.server.fastmcp.Image`),
o que permite exibir a imagem diretamente na conversa do Claude.

## Configuração

1. Copie `.env.example` para `.env` e preencha sua API key:

   ```text
   SNAPGEN_API_KEY=SUA_API_KEY_AQUI
   ```

2. Instale as dependências (inclui o SDK do MCP):

   ```bash
   pip install -r requirements.txt
   ```

3. Registre o servidor no `claude_desktop_config.json`:

   ```json
   {
     "mcpServers": {
       "snapgen": {
         "command": "python",
         "args": ["CAMINHO_COMPLETO_PARA/snapgen-api/server.py"]
       }
     }
   }
   ```

   Se estiver usando um ambiente virtual, aponte `command` para o python
   desse venv (ex: `C:\\...\\venv\\Scripts\\python.exe`) em vez do `python` global.

4. Reinicie o Claude Desktop. As ferramentas `criar_imagem`, `criar_video`,
   `consultar_status` e `listar_imagens_referencia` devem aparecer disponíveis.

## Imagens de referência

Coloque as imagens de referência (ex: fotos dos personagens) numa subpasta
`generated/images/` ao lado de `server.py`. Você pode então referenciá-las por caminho
relativo, por exemplo `"generated/images/hana.jpg"`, tanto em `criar_imagem` quanto em
`criar_video`. Use `listar_imagens_referencia` para ver o que está disponível.

---

# Scripts de linha de comando

Os scripts abaixo continuam funcionando de forma independente do servidor MCP.

---

# Configuração

Crie um arquivo `.env` na raiz do projeto:

```text
SNAPGEN_API_KEY=YOUR_API_KEY
```

---

# Geração de Imagens

**Script:**

```text
snapgen_create_image.py
```

## Fluxo

1. Envia a solicitação de geração de imagem.
2. Aguarda automaticamente a conclusão da geração.
3. Faz o download da imagem.
4. Opcionalmente gera o Base64 do arquivo.
5. Retorna um JSON com o resultado.

## Parâmetros

| Parâmetro           | Obrigatório | Descrição                                                  |
| ------------------- | :---------: | ---------------------------------------------------------- |
| `--prompt`          |      ✅      | Prompt da imagem.                                          |
| `--file`            |             | Arquivo(s) de referência. Pode ser informado várias vezes. |
| `--orientation`     |             | `landscape`, `portrait` ou `square`. Padrão: `landscape`.  |
| `--num-result`      |             | Quantidade de imagens. Padrão: `1`.                        |
| `--mode`            |             | `SPEED` ou `QUALITY`. Padrão: `SPEED`.                     |
| `--output`          |             | Nome do arquivo salvo.                                     |
| `--generate-base64` |             | Inclui o Base64 da imagem no JSON de saída.                |

## Exemplos

### Apenas prompt

```bash
python snapgen_create_image.py \
    --prompt "A futuristic city at night" \
    --output city.jpg
```

### Uma imagem de referência

```bash
python snapgen_create_image.py \
    --prompt "Transform this woman into a queen" \
    --file woman.jpg \
    --output queen.jpg
```

### Duas imagens

```bash
python snapgen_create_image.py \
    --prompt "Mix these two people together" \
    --file person1.jpg \
    --file person2.jpg \
    --output result.jpg
```

### Gerando Base64

```bash
python snapgen_create_image.py \
    --prompt "A beautiful castle" \
    --output castle.jpg \
    --generate-base64
```

## Saída

Sem Base64:

```json
{
  "uuid": "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx",
  "download_url": "https://...",
  "output_file": "castle.jpg"
}
```

Com Base64:

```json
{
  "uuid": "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx",
  "download_url": "https://...",
  "output_file": "castle.jpg",
  "base64": "/9j/4AAQSk..."
}
```

---

# Geração de Vídeos

**Script:**

```text
snapgen_create_video.py
```

## Fluxo

1. Envia a solicitação de geração de vídeo.
2. Aguarda automaticamente a conclusão da geração.
3. Faz o download do vídeo.
4. Opcionalmente gera o Base64 do arquivo.
5. Retorna um JSON com o resultado.

## Parâmetros

| Parâmetro           | Obrigatório | Descrição                                                            |
| ------------------- | :---------: | -------------------------------------------------------------------- |
| `--prompt`          |      ✅      | Prompt do vídeo.                                                     |
| `--model`           |             | Modelo utilizado. Atualmente: `grok-3`.                              |
| `--resolution`      |             | `480p` ou `720p`.                                                    |
| `--aspect-ratio`    |             | `landscape`, `portrait`, `square`, `vertical` ou `horizontal`.       |
| `--duration`        |             | `6`, `10` ou `15` segundos.                                          |
| `--mode`            |             | `custom`, `normal`, `extremely-crazy` ou `extremely-spicy-or-crazy`. |
| `--file`            |             | Arquivo(s) de referência. Pode ser informado várias vezes.           |
| `--file-url`        |             | URL(s) de imagens de referência. Pode ser informado várias vezes.    |
| `--output`          |             | Nome do arquivo salvo.                                               |
| `--generate-base64` |             | Inclui o Base64 do vídeo no JSON de saída.                           |

> **Importante:** Utilize **ou** `--file` **ou** `--file-url`, nunca ambos ao mesmo tempo.

## Exemplos

### Apenas prompt

```bash
python snapgen_create_video.py \
    --prompt "A dragon flying over Tokyo" \
    --output dragon.mp4
```

### Utilizando imagem de referência

```bash
python snapgen_create_video.py \
    --prompt "The astronaut walks through the jungle" \
    --file astronaut.jpg \
    --output astronaut.mp4
```

### Utilizando duas imagens

```bash
python snapgen_create_video.py \
    --prompt "Two people walking together" \
    --file person1.jpg \
    --file person2.jpg \
    --output walk.mp4
```

### Utilizando URLs

```bash
python snapgen_create_video.py \
    --prompt "A spaceship landing" \
    --file-url https://example.com/image1.jpg \
    --file-url https://example.com/image2.jpg \
    --output spaceship.mp4
```

### Gerando Base64

```bash
python snapgen_create_video.py \
    --prompt "Cyberpunk city" \
    --output cyberpunk.mp4 \
    --generate-base64
```

## Saída

Sem Base64:

```json
{
  "uuid": "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx",
  "download_url": "https://...",
  "output_file": "video.mp4"
}
```

Com Base64:

```json
{
  "uuid": "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx",
  "download_url": "https://...",
  "output_file": "video.mp4",
  "base64": "AAAAIGZ0..."
}
```

---

# Observações

* O script aguarda automaticamente a conclusão da geração realizando consultas periódicas à API.
* Após a conclusão, o arquivo é baixado automaticamente.
* O campo `download_url` contém a URL temporária retornada pela API do SnapGen.
* Quando `--generate-base64` é informado, o conteúdo do arquivo também é retornado em Base64.
* Em caso de erro durante a geração, o script encerra retornando uma mensagem no `stderr` e código de saída diferente de zero.
