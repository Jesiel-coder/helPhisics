const statusEl = document.getElementById("status");
const containerEl = document.getElementById("pastas-container");
const logEl = document.getElementById("log-container");
const buscaEl = document.getElementById("busca-tag");

const socket = new WebSocket("ws://localhost:8080");
let catalogoAtual = [];
const pastasVisiveis = {};

function adicionarLog(texto) {
  const linha = document.createElement("div");
  linha.className = "log-line";
  const hora = new Date().toLocaleTimeString();
  linha.textContent = `[${hora}] ${texto}`;
  logEl.appendChild(linha);
  logEl.scrollTop = logEl.scrollHeight;
}

socket.addEventListener("open", () => {
  statusEl.textContent = "Conectado";
  statusEl.classList.add("online");
  logEl.innerHTML = "";
  adicionarLog("Conectado ao servidorhelPhisics (ws://localhost:8080)");
});

socket.addEventListener("close", () => {
  statusEl.textContent = "Desconectado";
  statusEl.classList.remove("online");
  adicionarLog("Conexão encerrada com o servidor.");
});

socket.addEventListener("message", (event) => {
  const msg = JSON.parse(event.data);

  if (msg.tipo === "CATALOGO_TAGS") {
    catalogoAtual = msg.dados || [];
    adicionarLog(`Catálogo recebido: ${catalogoAtual.length} tag(s).`);
    renderizarPastas(catalogoAtual);
  }

  if (msg.tipo === "ATUALIZAR_PARAMETRO") {
    const tag = catalogoAtual.find(
      (t) => t.tag === msg.tag && t.parametro === msg.parametro
    );
    if (tag) {
      tag.valorAtual = msg.valor;
      renderizarPastas(catalogoAtual);
    }
  }

  if (msg.tipo === "ALTERNAR_PASTA") {
    pastasVisiveis[msg.pasta] = msg.visivel;
    renderizarPastas(catalogoAtual);
  }
});


buscaEl.addEventListener("input", () => {
  const termo = buscaEl.value.trim().toLowerCase();
  if (!termo) {
    renderizarPastas(catalogoAtual);
    return;
  }

  const filtradas = catalogoAtual.filter(
    (t) =>
      t.tag.toLowerCase().includes(termo) ||
      (t.pasta || "Geral").toLowerCase().includes(termo) ||
      t.parametro.toLowerCase().includes(termo)
  );
  renderizarPastas(filtradas);
});

function renderizarPastas(tags) {
  containerEl.innerHTML = "";

  if (tags.length === 0) {
    containerEl.innerHTML = `<p class="hint">Nenhuma tag encontrada.</p>`;
    return;
  }

  const grupos = {};
  for (const tag of tags) {
    const pasta = tag.pasta || "Geral";
    if (!grupos[pasta]) grupos[pasta] = [];
    grupos[pasta].push(tag);
    if (!(pasta in pastasVisiveis)) pastasVisiveis[pasta] = true;
  }

  for (const [nomePasta, listaTags] of Object.entries(grupos)) {
    const pastaDiv = document.createElement("section");
    pastaDiv.className = "pasta";

    const header = document.createElement("div");
    header.className = "pasta-header";

    const titulo = document.createElement("span");
    titulo.className = "pasta-titulo";
    titulo.textContent = nomePasta;

    const toggleLabel = document.createElement("label");
    toggleLabel.className = "toggle";
    const checkbox = document.createElement("input");
    checkbox.type = "checkbox";
    checkbox.checked = pastasVisiveis[nomePasta];
    checkbox.addEventListener("change", () => {
      pastasVisiveis[nomePasta] = checkbox.checked;
      enviarVisibilidadePasta(nomePasta, checkbox.checked);
    });
    toggleLabel.append(checkbox, "Mostrar");

    header.append(titulo, toggleLabel);
    pastaDiv.appendChild(header);

    for (const tag of listaTags) {
      const card = document.createElement("div");
      card.className = "tag-card";
      card.style.borderLeftColor = tag.cor || "#FF0000";

      const nome = document.createElement("div");
      nome.className = "tag-nome";
      nome.textContent = `@${tag.tag} — ${tag.parametro}`;

      const controle = document.createElement("div");
      controle.className = "controle";

      const slider = document.createElement("input");
      slider.type = "range";
      slider.min = tag.min ?? 0;
      slider.max = tag.max ?? 50;
      slider.step = "0.1";
      slider.value = tag.valorAtual ?? 0;

      const valorSpan = document.createElement("span");
      valorSpan.className = "valor";
      valorSpan.textContent = Number(slider.value).toFixed(1);

      slider.addEventListener("input", () => {
        const novoValor = parseFloat(slider.value);
        valorSpan.textContent = novoValor.toFixed(1);
        tag.valorAtual = novoValor;
        enviarAtualizacao(tag.tag, tag.parametro, novoValor);
      });

      controle.append(slider, valorSpan);
      card.append(nome, controle);
      pastaDiv.appendChild(card);
    }

    containerEl.appendChild(pastaDiv);
  }
}

function enviarAtualizacao(tag, parametro, valor) {
  if (socket.readyState === WebSocket.OPEN) {
    socket.send(JSON.stringify({
      tipo: "ATUALIZAR_PARAMETRO",
      tag,
      parametro,
      valor
    }));
    adicionarLog(`@${tag}.${parametro} = ${valor.toFixed(1)}`);
  }
}

function enviarVisibilidadePasta(pasta, visivel) {
  if (socket.readyState === WebSocket.OPEN) {
    socket.send(JSON.stringify({
      tipo: "ALTERNAR_PASTA",
      pasta,
      visivel
    }));
    adicionarLog(`Pasta "${pasta}" -> ${visivel ? "VISÍVEL" : "OCULTA"}`);
  }
}
