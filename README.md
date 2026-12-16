
# helPhisics

Ferramenta de desenvolvimento e ajuste visual de física para **Godot Engine 4**, baseada em um sistema leve de assinaturas tipadas (`@tags`) conectadas a gizmos 3D interativos em tempo real.

O projeto foi arquitetado para rodar de forma fluida e acessível em hardware modesto (incluindo gráficos integrados), separando o processamento de regras da interface visual do editor.

---

## Arquitetura do Projeto

```text
helPhisics/
├── servidor/               # Servidor local em Node.js ("Dono da Verdade")
│   ├── assinaturas.hph     # Manifesto de assinaturas físicas e @tags
│   └── server.js           # Leitor de manifesto e ponte WebSocket (porta 8080)
│
└── editor-godot/           # Projeto e plugin visual no Godot Engine 4

```

* **`servidor/`**: Atua como a fonte única de verdade (*source of truth*). Lê os arquivos de manifesto `.hph`, interpreta as `@tags` e sincroniza os parâmetros via WebSocket.
* **`editor-godot/`**: Cliente visual no Godot 4 que consome o catálogo de `@tags` e projeta gizmos 3D interativos diretamente na viewport.

---

## Status Atual (MVP 1 — Em Desenvolvimento)

* [x] Estrutura inicial do repositório e separação cliente/servidor
* [x] Servidor WebSocket local em Node.js (`ws`)
* [x] Parser inicial do formato de manifesto `assinaturas.hph`
* [x] Handshake e recebimento do catálogo de `@tags` no Godot 4
* [ ] Plugin de editor (`addons/helPhisics`) com gizmos 3D manipuláveis na viewport
* [ ] Persistência bidirecional de parâmetros no manifesto

---

## Como Executar Localmente

### Pré-requisitos

* [Node.js](https://nodejs.org/) (versão LTS)
* [Godot Engine 4](https://godotengine.org/)

### 1. Iniciar o Servidor

Abra um terminal na pasta `servidor/`, instale as dependências e execute:

```bash:
npm install
node server.js

```

O servidor iniciará escutando na porta `8080`.

### 2. Conectar o Editor Godot

1. Abra o Godot Engine 4 e importe o projeto localizado na pasta `editor-godot/`.
2. Execute a cena principal (`F5`) para validar a conexão WebSocket e o recebimento das `@tags` na aba **Saída**.

---

## Exemplo de Manifesto (`assinaturas.hph`)

```text
@tag(impulso_pulo, gizmo="seta", cor="#FF0000", eixo="Y")
func aplicar_impulso(forca: float [0.0 .. 50.0])

@tag(gravidade_local, gizmo="seta", cor="#8A2BE2", eixo="Y")
func definir_gravidade(intensidade: float [-30.0 .. 0.0])

```

```

Depois de salvar o `README.md` na raiz do projeto, ele já aparecerá na lista **Changes** do GitHub Desktop para você incluir nesse mesmo commit antes de clicar em **Push origin**.

```