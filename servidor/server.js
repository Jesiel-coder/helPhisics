const fs = require('fs');
const WebSocket = require('ws');

function lerAssinaturas() {
    const conteudo = fs.readFileSync('./assinaturas.hph', 'utf-8');
    const linhas = conteudo.split('\n');
    const tags = [];

    for (let i = 0; i < linhas.length; i++) {
        const linha = linhas[i].trim();
        if (linha.startsWith('@tag')) {
            const matchTag = linha.match(/@tag\(([^,]+),\s*gizmo="([^"]+)",\s*cor="([^"]+)",\s*eixo="([^"]+)"(?:,\s*pasta="([^"]+)")?\)/);
            const proximaLinha = (linhas[i + 1] || '').trim();
            const matchFunc = proximaLinha.match(/func\s+([^(]+)\(([^:]+):\s*float\s*\[([-\d.]+)\s*\.\.\s*([-\d.]+)\]\)/);

            if (matchTag && matchFunc) {
                tags.push({
                    tag: matchTag[1].trim(),
                    gizmo: matchTag[2],
                    cor: matchTag[3],
                    eixo: matchTag[4],
                    pasta: matchTag[5] || 'Geral',
                    funcao: matchFunc[1].trim(),
                    parametro: matchFunc[2].trim(),
                    min: parseFloat(matchFunc[3]),
                    max: parseFloat(matchFunc[4]),
                    valorAtual: (parseFloat(matchFunc[3]) + parseFloat(matchFunc[4])) / 2
                });
            }

        }
    }
    return tags;
}

const wss = new WebSocket.Server({ port: 8080 });
console.log('[servidorhelphisics] Rodando na porta 8080 ...');

wss.on('connection', (ws) => {
    console.log('[servidorhelphisics] Editor Godot conectado!');
    
    const catalogo = lerAssinaturas();
    ws.send(JSON.stringify({ tipo: 'CATALOGO_TAGS', dados: catalogo }));

        ws.on('message', (mensagem) => {
        const pacote = JSON.parse(mensagem);
        if (pacote.tipo === 'ATUALIZAR_PARAMETRO') {
            console.log(`[Atualização] Tag @${pacote.tag} -> ${pacote.parametro} = ${pacote.valor}`);
        } else if (pacote.tipo === 'ALTERNAR_PASTA') {
            console.log(`[Pasta] ${pacote.pasta} -> ${pacote.visivel ? 'VISÍVEL' : 'OCULTA'}`);
        }

        // Repassa para os outros clientes (Navegador <-> Godot)
        wss.clients.forEach((cliente) => {
            if (cliente !== ws && cliente.readyState === WebSocket.OPEN) {
                cliente.send(JSON.stringify(pacote));
            }
        });
    });
});