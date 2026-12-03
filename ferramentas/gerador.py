#!/usr/bin/env python3
"""Gera index.html e assets/notas.js da apresentação do projeto de BD2.

Uso:  python3 ferramentas/gerador.py      (a partir da raiz do repositório)

Os números que vêm de execuções reais (EXPLAIN ANALYZE etc.) ficam no dicionário DADOS
logo abaixo: refaça o ensaio no seu PostgreSQL e atualize só ali.
"""
import html, json, re
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent

# ----------------------------------------------------------------------------
# Números medidos (PostgreSQL 18, 200 mil pedidos gerados pelo próprio script)
# ----------------------------------------------------------------------------
DADOS = {
    "idx": [
        # nome, DDL, justificativa, plano antes, ms antes, plano depois, ms depois
        ("idx_pedido_cliente_status", "ON pedido (id_cliente, status)",
         "Composto: o WHERE filtra por igualdade nas duas colunas.",
         "Parallel Seq Scan", 181.666, "Bitmap Index Scan", 0.136),
        ("idx_pedido_data", "ON pedido (data_realizacao)",
         "Faixa de datas (BETWEEN): lê só o trecho ordenado.",
         "Parallel Seq Scan", 227.452, "Bitmap Index Scan", 0.680),
        ("idx_item_pedido_produto", "ON item_pedido (id_produto)",
         "A PK começa por id_pedido e não ajuda a buscar por produto.",
         "Seq Scan", 85.673, "Index Scan", 0.467),
    ],
}

TOTAL_SLIDES = 11


# ----------------------------------------------------------------------------
# Utilidades de HTML
# ----------------------------------------------------------------------------
def esc(t):
    return html.escape(t, quote=False)


KW = set("""CREATE TABLE SELECT FROM WHERE JOIN LEFT ON GROUP BY HAVING WITH AS INSERT INTO VALUES UPDATE SET
DELETE CHECK PRIMARY KEY REFERENCES UNIQUE NOT NULL DEFAULT AND OR IN LIKE BETWEEN IS EXISTS UNION RETURNS BEGIN
END DECLARE IF THEN LOOP EXIT FETCH OPEN CLOSE RETURN EXCEPTION WHEN OTHERS RAISE FUNCTION LANGUAGE INDEX GRANT TO
CALL PROCEDURE TRIGGER BEFORE AFTER FOR EACH ROW EXECUTE VIEW REPLACE OPTION USER PASSWORD CURSOR ORDER LIMIT
CASCADE SERIAL ROLLBACK COMMIT OF DISTINCT EXPLAIN ANALYZE ROLE""".split())
TOK = re.compile(r"(--[^\n]*)|('[^']*')|(\b(?:fn|sp|vw|trg|idx)_\w+)|(\b[A-Za-z_]+\b)")


def sql(linha):
    def sub(m):
        if m.group(1):
            return '<span class="cm">' + esc(m.group(1)) + "</span>"
        if m.group(2):
            return '<span class="st">' + esc(m.group(2)) + "</span>"
        if m.group(3):
            return '<span class="api">' + m.group(3) + "</span>"
        w = m.group(4)
        return '<span class="kw">' + w + "</span>" if w.upper() in KW and w.isupper() else w

    # escapa só as partes fora dos tokens: aplica o regex no texto bruto e escapa o resto
    out, pos = [], 0
    for m in TOK.finditer(linha):
        out.append(esc(linha[pos:m.start()]))
        out.append(sub(m))
        pos = m.end()
    out.append(esc(linha[pos:]))
    return "".join(out)


def at(left, top, width, inner, extra="", attrs="", cls=""):
    return ('<div class="at %s" %s style="left:%dpx;top:%dpx;width:%dpx;%s">%s</div>'
            % (cls, attrs, left, top, width, extra, inner))


def din(k, out=None):
    a = 'data-in="%d"' % k
    if out is not None:
        a += ' data-out="%d"' % out
    return a


def code(linhas, left, top, width, tam="s", i=0, border="", step=None):
    """linhas: str ou (str, grupo). Devolve (html, altura, lh, tops por grupo)."""
    lh = {"s": 40, "t": 34}[tam]
    itens = [(l, None) if isinstance(l, str) else l for l in linhas]
    corpo = "".join('<span class="ln">%s</span>' % (sql(t) or " ") for t, _ in itens)
    alt = len(itens) * lh + 44
    bloco = '<div class="rise code %s %s" style="--i:%d;height:%dpx">%s</div>' % (tam, border, i, alt, corpo)
    extra = ""
    # destaques por linha (grupo = passo em que aparece)
    grupos = {}
    for idx, (_, g) in enumerate(itens):
        if g:
            grupos.setdefault(g, []).append(idx)
    for g, idxs in sorted(grupos.items()):
        # contíguos
        blocos, ini = [], idxs[0]
        for a, b in zip(idxs, idxs[1:] + [None]):
            if b != a + 1:
                blocos.append((ini, a))
                ini = b
        for a, b in blocos:
            extra += ('<div class="lnhl" data-in="%d" data-out="%d" style="left:%dpx;top:%dpx;width:%dpx;height:%dpx"></div>'
                      % (g, g + 1, left + 8, top + 22 + a * lh - 2, width - 16, (b - a + 1) * lh + 4))
    return at(left, top, width, bloco, attrs=step or "") + extra, alt


def kicker(t):
    return '<div class="kicker rise">%s</div>' % esc(t)


def titulo(t):
    return '<h2 class="title rise">%s</h2>' % t


def slide(n, titulo_data, passos, corpo, quem):
    return ('<section class="slide" data-title="%s" data-steps="%d" aria-label="Slide %d">\n%s\n'
            '<div class="page">%02d / %d</div>\n</section>'
            % (esc(titulo_data), passos, n, corpo, n, TOTAL_SLIDES))


def tab(cab, linhas, cls="grid compact", extra_td=None):
    h = "<table class='%s'><tr>%s</tr>" % (cls, "".join("<th>%s</th>" % c for c in cab))
    for r in linhas:
        h += "<tr>%s</tr>" % "".join("<td>%s</td>" % c for c in r)
    return h + "</table>"


def fmt(ms):
    return ("%.3f" % ms).replace(".", ",") if ms < 1 else ("%.3f" % ms).replace(".", ",")


slides, notas = [], []


def add(n, titulo_data, passos, corpo, quem, tempo, fala, transicao):
    n = len(slides) + 1
    slides.append(slide(n, titulo_data, passos, corpo, quem))
    notas.append({"who": quem, "time": tempo, "speech": fala, "transition": transicao})


def act(t):
    return '<span class="act">[%s]</span>' % t


def clk(*ks):
    return "".join('<span class="clk" data-k="%d">▶%d</span>' % (k, k) for k in ks)


def mono(t):
    return '<span class="mono">%s</span>' % t


# ----------------------------------------------------------------------------
# 1. Abertura
# ----------------------------------------------------------------------------
def tabela_svg(x, y, nome, cor, cols):
    s = '<rect x="%d" y="%d" width="330" height="%d" rx="20" fill="#ffffff" stroke="%s" stroke-width="4"/>' % (x, y, 84 + 44 * len(cols), cor)
    s += '<rect x="%d" y="%d" width="330" height="62" rx="20" fill="%s" opacity=".92"/>' % (x, y, cor)
    s += '<text x="%d" y="%d" class="m" font-size="32" font-weight="800" text-anchor="middle" style="fill:#ffffff">%s</text>' % (x + 165, y + 42, nome)
    for i, c in enumerate(cols):
        s += '<text x="%d" y="%d" class="m" font-size="26" style="fill:#475569">%s</text>' % (x + 24, y + 106 + i * 44, c)
    return s


corpo = (
    at(110, 235, 1250, '<div class="rise" style="font-size:132px;font-weight:800;line-height:1.04;letter-spacing:-.045em">Projeto de<br>'
       '<span class="api" style="letter-spacing:-.04em">BD Relacional</span></div>')
    + at(116, 600, 1250, '<div class="rise mono" style="--i:2;font-size:50px">E-commerce · PostgreSQL</div>'
         '<div class="rise muted" style="--i:3;font-size:36px;margin-top:22px;line-height:1.35">Banco de Dados II · 2026.2 · Profa. Damires<br>IFPB · Bacharelado em Engenharia de Software</div>')
    + at(116, 955, 1300, '<div class="rise" style="--i:4;font-size:36px">Odilon Pontes e Matheus Machado</div>')
    + '<svg class="full" viewBox="0 0 1920 1080">'
    + '<path d="M1500 330 L1500 450" fill="none" stroke="#0369a1" stroke-width="10" stroke-linecap="round" class="flow"/>'
    + '<path d="M1500 650 L1500 760" fill="none" stroke="#b45309" stroke-width="10" stroke-linecap="round" class="flow"/>'
    + tabela_svg(1335, 130, "cliente", "#0369a1", ["id_cliente PK", "email UNIQUE", "cliente_tipo"])
    + tabela_svg(1335, 450, "pedido", "#15803d", ["id_pedido PK", "id_cliente FK", "status · valor"])
    + tabela_svg(1335, 770, "item_pedido", "#b45309", ["id_pedido FK", "id_produto FK", "quantidade"])
    + "</svg>"
)
add(1, "Projeto de BD Relacional · E-commerce", 0, corpo, "A", 20,
    "<p>Boa %s, pessoal. Somos o Odilon e o Matheus e vamos apresentar o projeto de banco de dados relacional de um e-commerce, implementado em PostgreSQL.</p>"
    "<p>A ordem é a do roteiro: modelo, criação, consultas, índices, visões, segurança, funções e triggers. No final, escolhemos uma visão, uma função e um trigger para mostrar rodando.</p>"
    % '<span class="act">[tarde/noite]</span>',
    "Primeiro, o domínio que o banco precisa representar.")

# ----------------------------------------------------------------------------
# 2. Domínio
# ----------------------------------------------------------------------------
cards = [
    ("a", "Quem compra", ["cliente (PF ou PJ)", "telefone · endereço", "indicação de clientes"]),
    ("b", "O que se vende", ["produto · categoria", "fornecedor · vendedor", "estoque"]),
    ("ok", "Como se compra", ["pedido · item_pedido", "pagamento · avaliação", "cartão, boleto ou PIX"]),
    ("api", "Como chega", ["entrega", "transportadora", "endereço de destino"]),
]
corpo = titulo("O domínio: um e-commerce") + kicker("1 · requisitos da aplicação")
for i, (c, t, ls) in enumerate(cards):
    corpo += at(90 + i * 430, 240, 410,
                '<div class="rise panel %s card" style="--i:%d;height:560px;padding:36px 34px"><h3 class="c%s" style="font-size:44px;white-space:nowrap;margin-bottom:26px">%s</h3><p class="m" style="font-size:26px;line-height:1.9;white-space:nowrap">%s</p></div>'
                % (c if c != "api" else "", i + 1, c if c in ("a", "b", "ok") else "api", t, "<br>".join(ls)),
                attrs=din(i + 1))
add(2, "O domínio: um e-commerce", 4, corpo, "A", 30,
    "<p>O sistema precisa responder quatro perguntas.</p>"
    "<p>%s <b>Quem compra:</b> clientes pessoa física ou jurídica, com telefones, endereços e um programa de indicação entre clientes.</p>"
    "<p>%s <b>O que se vende:</b> produtos organizados em categorias, com fornecedores, vendedores e estoques em vários depósitos.</p>"
    "<p>%s <b>Como se compra:</b> pedidos com itens, pagamento por cartão, boleto ou PIX, além de avaliações e divulgação por link.</p>"
    "<p>%s <b>Como chega:</b> a entrega, feita por uma transportadora para um endereço.</p>"
        % (clk(1), clk(2), clk(3), clk(4)),
    "Esse domínio vira o diagrama conceitual.")

# ----------------------------------------------------------------------------
# 3. MER
# ----------------------------------------------------------------------------
IMG_W = 1300
K = IMG_W / 1453.0
IL, IT = 60, 175


def imgbox(x0, y0, x1, y1, k):
    return ('<div class="hl" data-in="%d" data-out="%d" style="left:%dpx;top:%dpx;width:%dpx;height:%dpx"></div>'
            % (k, k + 1, IL + 14 + x0 * K, IT + 14 + y0 * K, (x1 - x0) * K, (y1 - y0) * K))


corpo = titulo("Modelo conceitual (MER)") + kicker("1 · diagrama entidade-relacionamento")
corpo += at(IL, IT, IMG_W + 28, '<div class="rise imgbox"><img src="assets/mer.png" alt="Diagrama entidade-relacionamento conceitual"></div>')
for caixa, k in [((222, 138, 520, 246), 1), ((1005, 296, 1420, 642), 2), ((355, 58, 645, 116), 3),
                 ((498, 560, 662, 607), 4), ((672, 608, 802, 653), 4), ((690, 698, 812, 742), 4), ((172, 534, 302, 576), 4)]:
    corpo += imgbox(*caixa, k)
itens = [("Especialização de Cliente", "PF (CPF, nome, nascimento) ou PJ (CNPJ, razão social)."),
         ("Especialização de Pagamento", "Cartão, boleto ou PIX, cada um com seus atributos."),
         ("Auto-relacionamento Indica", "Cada cliente tem no máximo um indicador."),
         ("Relacionamentos com atributos", "Contém, Avalia, Armazenado e Vendido por.")]
for i, (t, d) in enumerate(itens):
    corpo += at(1415, 200 + i * 200, 440,
                '<div class="rise" style="--i:%d"><span class="num">%d</span> <span style="font-size:36px;font-weight:800;vertical-align:8px">%s</span>'
                '<div class="muted" style="font-size:28px;margin-top:10px;line-height:1.35">%s</div></div>' % (i + 1, i + 1, t, d), attrs=din(i + 1))
add(3, "Modelo conceitual (MER)", 4, corpo, "A", 70,
    "<p>Este é o diagrama conceitual. As entidades principais são Cliente, Produto, Pedido e Pagamento, e o resto orbita em torno delas.</p>"
    "<p>%s %s Cliente é uma <b>especialização</b>: PF tem CPF, nome e data de nascimento; PJ tem CNPJ e razão social. Um cliente é de um tipo ou do outro.</p>"
    "<p>%s %s Pagamento também é especializado: cartão guarda número e bandeira, boleto guarda código de barras e vencimento, PIX guarda a chave.</p>"
    "<p>%s %s Aqui está o <b>auto-relacionamento Indica</b>: um cliente pode indicar vários, mas cada cliente foi indicado por no máximo um.</p>"
    "<p>%s %s Por fim, relacionamentos que carregam atributo: Contém guarda preço unitário e quantidade; Avalia guarda nota e comentário; Armazenado e Vendido por guardam quantidade.</p>"
    % (clk(1), act("apontar PF/PJ"), clk(2), act("apontar a hierarquia de pagamento"), clk(3), act("apontar o losango Indica"), clk(4), act("percorrer os quatro losangos")),
    "Agora, como esse modelo vira tabelas.")

# ----------------------------------------------------------------------------
# 4. Lógico + criação
# ----------------------------------------------------------------------------
L = [
    "CREATE TABLE cliente (",
    ("  id_cliente   SERIAL PRIMARY KEY,", 1),
    ("  email        VARCHAR(50) NOT NULL UNIQUE", 2),
    ("               CHECK (email LIKE '%_@_%'),", 2),
    "  cpf          CHAR(11) UNIQUE",
    "               CHECK (cpf ~ '^[0-9]{11}$'),",
    "  nome         VARCHAR(50),",
    "  data_nasc    DATE,",
    "  cnpj         CHAR(14) UNIQUE",
    "               CHECK (cnpj ~ '^[0-9]{14}$'),",
    "  razao_social VARCHAR(100),",
    ("  cliente_tipo CHAR(2) NOT NULL", 3),
    ("               CHECK (cliente_tipo IN ('PF','PJ')),", 3),
    ("  id_cliente_indicador INT", 4),
    ("     REFERENCES cliente(id_cliente)", 4),
    ("     ON DELETE SET NULL,", 4),
    ("  CHECK (id_cliente_indicador <> id_cliente)", 4),
    ");",
]
corpo = titulo("Modelo lógico e criação do banco") + kicker("1 · lógico   ·   2.a.i · tabelas e constraints")
corpo += at(60, 175, 840, '<div class="rise imgbox" style="height:812px"><img src="assets/logico.png" alt="Modelo lógico" style="height:784px;width:auto;margin:0 auto"></div>')
h, alt = code(L, 940, 190, 890, tam="t", i=1)
corpo += h
add(4, "Modelo lógico e criação do banco", 4, corpo, "A", 50,
    "<p>À esquerda, o modelo lógico: as especializações viram colunas com tipo, e os relacionamentos muitos-para-muitos viram tabelas próprias, como item_pedido, fornece e armazenado.</p>"
    "<p>À direita, a tabela cliente mostra as regras de negócio no próprio DDL.</p>"
    "<p>%s Chave primária serial.</p>"
    "<p>%s E-mail obrigatório, único e com formato mínimo validado.</p>"
    "<p>%s O tipo só aceita PF ou PJ.</p>"
    "<p>%s A indicação é uma chave estrangeira para a própria tabela, com um CHECK que impede o cliente de indicar a si mesmo.</p>"
    "<p>O banco foi populado com INSERTs, três UPDATEs e um DELETE, e escrevemos 12 consultas variadas, todas no script.</p>" % (clk(1), clk(2), clk(3), clk(4)),
    "Com o banco pronto, vamos ver como reescrever consultas.")

# ----------------------------------------------------------------------------
# 6. Reescrita
# ----------------------------------------------------------------------------
o1 = ["SELECT p.nome, p.preco", "FROM produto p", "WHERE p.preco > (", "  SELECT AVG(p2.preco)", "  FROM produto p2",
      "  WHERE p2.id_categoria = p.id_categoria", ");"]
r1 = ["SELECT p.nome, p.preco", "FROM produto p", "JOIN (", "  SELECT id_categoria, AVG(preco) AS media",
      "  FROM produto GROUP BY id_categoria", ") m ON m.id_categoria = p.id_categoria", "WHERE p.preco > m.media;"]
o2 = ["SELECT p.id_produto, p.nome", "FROM produto p", "LEFT JOIN item_pedido ip", "  ON ip.id_produto = p.id_produto",
      "WHERE ip.id_pedido IS NULL;"]
r2 = ["SELECT p.id_produto, p.nome", "FROM produto p", "WHERE NOT EXISTS (", "  SELECT 1 FROM item_pedido ip",
      "  WHERE ip.id_produto = p.id_produto", ");"]
corpo = titulo("Reescrita de consultas") + kicker("2.b · mesma resposta, outro caminho")
# linha 1
corpo += at(90, 168, 800, '<span class="chip err">original · subconsulta correlacionada</span>')
corpo += at(960, 168, 870, '<span class="chip ok">reescrita · JOIN com tabela derivada</span>')
h, a1 = code(o1, 90, 212, 800, tam="t", i=1)
corpo += h
h, _ = code(r1, 960, 212, 870, tam="t", i=2)
corpo += h
corpo += at(90, 212 + a1 + 12, 1740, '<div class="panel" style="padding:12px 28px;font-size:28px">A média de cada categoria é calculada <b>uma vez</b> (Hash Join + HashAggregate), e não a cada produto (SubPlan por linha).</div>', attrs=din(1))
y2 = 636
corpo += at(90, y2 - 44, 800, '<span class="chip err">original · LEFT JOIN + IS NULL</span>', attrs=din(2))
corpo += at(960, y2 - 44, 870, '<span class="chip ok">reescrita · NOT EXISTS</span>', attrs=din(2))
h, a2 = code(o2, 90, y2, 800, tam="t", i=1, step=din(2))
corpo += h
h, _ = code(r2, 960, y2, 870, tam="t", i=2, step=din(2))
corpo += h
a2 = max(a2, len(r2) * 34 + 44)
corpo += at(90, y2 + a2 + 14, 1740, '<div class="panel" style="padding:10px 28px;font-size:28px">O plano vira <b>Anti Join</b>: para na primeira correspondência, sem montar a junção inteira para depois filtrar.</div>', attrs=din(3))
add(6, "Reescrita de consultas", 3, corpo, "A", 50,
    "<p>Escolhemos duas consultas do projeto e escrevemos de outra forma. Nas duas, o resultado é exatamente o mesmo.</p>"
    "<p>%s A primeira é a dos produtos acima da média da categoria. No original, a subconsulta é correlacionada e o banco a executa para cada produto. Na reescrita, calculamos a média por categoria uma só vez numa tabela derivada e juntamos. No EXPLAIN, sai o SubPlan por linha e entra um Hash Join com HashAggregate.</p>"
    "<p>%s A segunda é a dos produtos nunca vendidos.</p>"
    "<p>%s No original, LEFT JOIN com IS NULL. Na reescrita, NOT EXISTS, que o PostgreSQL executa como Anti Join e que deixa a intenção da consulta mais clara.</p>"
    % (clk(1), clk(2), clk(3)),
    "Falando em desempenho: índices.")

# ----------------------------------------------------------------------------
# 7. Índices
# ----------------------------------------------------------------------------
IDX_CODE = [
    ["-- composto: igualdade nas duas colunas", "SELECT * FROM pedido", "WHERE id_cliente = 3500 AND status = 'entregue';",
     ("CREATE INDEX idx_pedido_cliente_status", 1), ("  ON pedido (id_cliente, status);", 1)],
    ["-- faixa de datas (BETWEEN)", "SELECT * FROM pedido", "WHERE data_realizacao", "  BETWEEN '2026-01-01' AND '2026-01-03';",
     ("CREATE INDEX idx_pedido_data", 2), ("  ON pedido (data_realizacao);", 2)],
    ["-- a PK começa por id_pedido: sem índice, lê a tabela toda", "SELECT * FROM item_pedido", "WHERE id_produto = 10;",
     ("CREATE INDEX idx_item_pedido_produto", 3), ("  ON item_pedido (id_produto);", 3)],
]
corpo = titulo("Índices e EXPLAIN ANALYZE") + kicker("2.c · índice criado e comparação antes × depois")
maxbar = 600.0
escala = maxbar / max(r[4] for r in DADOS["idx"])
for i, (nome, ddl, just, pa, ta, pd, td) in enumerate(DADOS["idx"]):
    top = 190 + i * 262
    h, alt = code(IDX_CODE[i], 90, top, 900, tam="t", i=i + 1)
    corpo += h
    wa = max(8, ta * escala)
    wd = max(8, td * escala)
    corpo += at(1030, top + 6, 640,
                '<div class="rise" style="--i:%d"><div class="mono muted" style="font-size:24px">antes · %s · %s ms</div><div class="bar2 bad" style="width:%dpx;margin:6px 0 18px"></div>'
                '<div class="mono muted" style="font-size:24px">depois · %s · %s ms</div><div class="bar2 good" style="width:%dpx;margin-top:6px"></div></div>'
                % (i + 1, pa, fmt(ta), wa, pd, fmt(td), wd), attrs=din(i + 1))
    corpo += at(1690, top + 22, 150, '<div class="rise mono cok" style="--i:%d;font-size:64px;font-weight:800;text-align:center;line-height:1">÷%d<div class="muted" style="font-size:22px;font-weight:400;margin-top:8px">mais rápido</div></div>' % (i + 1, round(ta / td)), attrs=din(i + 1))
corpo += at(90, 970, 1740, '<div class="muted" style="font-size:24px">EXPLAIN ANALYZE · PostgreSQL 18 · 200 mil pedidos gerados com generate_series · mesma escala (ms) nas três barras</div>')
add(6, "Índices e EXPLAIN ANALYZE", 3, corpo, "A", 60,
    "<p>Para testar índices geramos 200 mil pedidos com generate_series e rodamos EXPLAIN ANALYZE antes e depois de cada índice. À esquerda, a consulta e o CREATE INDEX; à direita, a comparação, na mesma escala.</p>"
    "<p>%s O <b>composto</b> em id_cliente e status: a consulta filtra por igualdade nas duas colunas. Saiu de um Parallel Seq Scan, que leu a tabela inteira de pedidos (1.710 páginas), para um Bitmap Index Scan que leu só 2 páginas: de cerca de 182 ms para 0,14 ms.</p>"
    "<p>%s O de data_realizacao ajuda a consulta com BETWEEN: o índice está ordenado, então ele lê só o trecho do período. De cerca de 227 ms para 0,7 ms; o Bitmap Heap Scan leu 291 das 1.710 páginas.</p>"
    "<p>%s O de produto em item_pedido: a chave primária começa por id_pedido, então não serve para buscar por produto. Antes o banco fazia um Seq Scan nas cerca de 200 mil linhas; agora faz um Index Scan. De cerca de 86 ms para 0,5 ms.</p>"
    "<p>%s A medição varia de máquina para máquina; o que importa é a mudança de plano: de varredura completa para acesso direto.</p>"
    % (clk(1), clk(2), clk(3), act("se perguntarem: a consulta composta devolveu 0 linhas, o ganho vem de não ler a tabela")),
    "Agora o segundo bloco: o que o banco expõe para quem usa.")

# ----------------------------------------------------------------------------
# 8. Visões
# ----------------------------------------------------------------------------
V = [
    "CREATE VIEW vw_resumo_pedidos AS",
    "SELECT p.id_pedido, p.status AS status_pedido,",
    ("       COALESCE(c.nome, c.razao_social, c.email) AS cliente,", 1),
    "       pg.pagamento_tipo AS forma_pagamento,",
    "       t.razaosocial AS transportadora, en.cidade",
    "FROM pedido p",
    "JOIN cliente c ON c.id_cliente = p.id_cliente",
    ("LEFT JOIN pagamento pg ON pg.id_pedido = p.id_pedido", 2),
    ("LEFT JOIN entrega e ON e.id_pedido = p.id_pedido", 2),
    ("LEFT JOIN transportadora t ON t.cnpj = e.cnpj_transportadora", 2),
    ("LEFT JOIN endereco en ON en.id_endereco = e.id_endereco;", 2),
]
corpo = titulo("Visão robusta: resumo do pedido") + kicker("2.d · visão 360° (colunas resumidas)")
h, alt = code(V, 90, 200, 1190, tam="s", i=1)
corpo += h
res = tab(["pedido", "cliente", "pagamento"],
          [["1", "João Silva", "CARTAO"], ["2", "Maria Santos", "BOLETO"], ["3", "Pedro Oliveira", "PIX"],
           ["4", "Tech Solutions Ltda", "BOLETO"], ["5", "Ana Costa", "CARTAO"]], cls="grid res4")
corpo += at(1320, 200, 510, '<div class="mono" style="font-size:24px;margin-bottom:12px"><span class="kw">SELECT</span> * <span class="kw">FROM</span> <span class="api">vw_resumo_pedidos</span>;</div>' + res, attrs=din(3))
corpo += at(90, 200 + alt + 34, 1190, '<div class="rise muted" style="--i:2;font-size:30px;line-height:1.4">Cada linha é um pedido completo: quem consulta não precisa conhecer as cinco junções por trás.</div>')
add(7, "Visão robusta: resumo do pedido", 3, corpo, "B", 55,
    "<p>Fizemos três visões: uma que aceita inserção, de cadastro de fornecedores, usada no próximo slide, e duas robustas. A que escolhemos mostrar é a <b>visão 360° do pedido</b>.</p>"
    "<p>%s Primeiro, o COALESCE: cliente PF aparece pelo nome e cliente PJ pela razão social, na mesma coluna.</p>"
    "<p>%s Depois, as junções. Só o cliente é JOIN obrigatório; pagamento, entrega, transportadora e endereço são LEFT JOIN, então um pedido recém-criado, ainda sem pagamento ou entrega, continua aparecendo.</p>"
    "<p>%s O resultado: cada linha é um pedido completo, sem quem consulta precisar conhecer as cinco junções.</p>" % (clk(1), clk(2), clk(3)),
    "E quem pode usar essas visões? Segurança.")

# ----------------------------------------------------------------------------
# 9. Segurança
# ----------------------------------------------------------------------------
S = ["CREATE USER usuario_app WITH PASSWORD '********';",
     "GRANT INSERT ON vw_fornecedor_cadastro TO usuario_app;",
     "GRANT SELECT ON vw_resumo_pedidos,",
     "                vw_desempenho_produto TO usuario_app;"]
corpo = titulo("Segurança e controle de acesso") + kicker("2.e · novo usuário e privilégios")
h, a = code(S, 90, 200, 1740, tam="s", i=1)
corpo += h
corpo += at(90, 200 + a + 36, 820,
            '<div class="rise" style="--i:2">%s</div>' % tab(["Objeto", "Privilégio", ""],
                [["vw_fornecedor_cadastro", "INSERT", "<span class='cok'>✓</span>"], ["vw_resumo_pedidos", "SELECT", "<span class='cok'>✓</span>"],
                 ["vw_desempenho_produto", "SELECT", "<span class='cok'>✓</span>"], ["cliente (tabela)", "SELECT", "<span class='cerr'>✗</span>"]], cls="grid res3"),
            attrs=din(1))
corpo += at(960, 200 + a + 36, 870,
            '<div class="panel ok" style="padding:18px 28px"><div class="res" style="font-size:30px"><span class="d">-- SET ROLE usuario_app;</span>\n<span class="k">INSERT</span> INTO vw_fornecedor_cadastro …\n<span class="g">INSERT 0 1</span></div></div>'
            '<div class="panel err" style="padding:18px 28px;margin-top:20px"><div class="res" style="font-size:30px"><span class="d">-- SET ROLE usuario_app;</span>\n<span class="k">SELECT</span> * FROM cliente;\n<span class="e">permission denied for table cliente</span></div></div>',
            attrs=din(2))
add(9, "Segurança e controle de acesso", 2, corpo, "B", 30,
    "<p>Criamos o usuario_app com o mínimo necessário: INSERT na visão de cadastro e SELECT nas outras duas visões. Nada nas tabelas base.</p>"
    "<p>%s A tabela de privilégios vem do information_schema.</p>"
    "<p>%s E o teste: como usuario_app, o INSERT pela visão funciona; já o SELECT direto em cliente é negado.</p>" % (clk(1), clk(2)),
    "Agora a lógica dentro do banco: funções.")

# ----------------------------------------------------------------------------
# 10. Funções
# ----------------------------------------------------------------------------
F = ["CREATE FUNCTION fn_alerta_reposicao(p_limite INT DEFAULT 20)",
     "RETURNS TEXT AS $$",
     ("DECLARE c_baixo CURSOR (lim INT) FOR", 1),
     ("  SELECT p.nome, SUM(a.quantidade) AS qtd, ... fornecedor", 1),
     ("  GROUP BY ... HAVING SUM(a.quantidade) < lim;", 1),
     "BEGIN",
     "  IF p_limite < 0 THEN RAISE EXCEPTION '...'; END IF;",
     ("  OPEN c_baixo(p_limite);", 1),
     ("  LOOP", 1),
     ("    FETCH c_baixo INTO r;  EXIT WHEN NOT FOUND;", 1),
     "    v_rel := v_rel || format('Produto %s ...', ...);",
     ("  END LOOP;", 1),
     ("  CLOSE c_baixo;", 1),
     "  RETURN v_rel;",
     ("EXCEPTION WHEN OTHERS THEN", 2),
     ("  RAISE EXCEPTION 'fn_alerta_reposicao: %', SQLERRM;", 2),
     "END; $$ LANGUAGE plpgsql;"]
corpo = titulo("Função com cursor") + kicker("2.f · alerta de reposição de estoque")
h, alt = code(F, 90, 200, 1130, tam="t", i=1)
corpo += h
corpo += at(1260, 200, 570,
            '<div class="panel ok" style="padding:20px 26px"><div class="mono" style="font-size:24px"><span class="kw">SELECT</span> fn_alerta_reposicao(50);</div>'
            '<div class="res" style="font-size:23px;margin-top:14px;line-height:1.6"><span class="k">9</span> Smartwatch Apple Watch SE\n   estoque 25 → Samsung Brasil Ltda\n<span class="k">4</span> Geladeira Brastemp Frost Free\n   estoque 30 → Brastemp SA\n<span class="k">8</span> Cafeteira Nespresso Essenza\n   estoque 40 → Brastemp SA</div></div>', attrs=din(3))
corpo += at(90, 200 + alt + 30, 1130, '<div class="rise muted" style="--i:2;font-size:28px;line-height:1.4">Percorre os produtos com estoque abaixo do limite, linha a linha, e já traz o fornecedor de cada um.</div>')
add(8, "Função com cursor", 3, corpo, "B", 55,
    "<p>Temos três funções, todas com tratamento de exceção: uma de soma por categoria, uma com CTE recursiva para a rede de indicações e esta, que é a que mostramos: o <b>alerta de reposição</b>.</p>"
    "<p>%s Ela declara um <b>cursor</b> com os produtos de estoque abaixo do limite e o percorre com OPEN, FETCH em laço e CLOSE, montando um relatório linha a linha.</p>"
    "<p>%s Qualquer erro cai no bloco de exceção, que devolve uma mensagem identificando a função.</p>"
    "<p>%s Com limite 50, saem a Apple Watch, a geladeira e a cafeteira, já com o fornecedor de cada uma.</p>" % (clk(1), clk(2), clk(3)),
    "Além de consultar, algumas regras o banco deve garantir sozinho, sem depender de quem chama: triggers.")

# ----------------------------------------------------------------------------
# 12. Triggers
# ----------------------------------------------------------------------------
T = [
    "CREATE FUNCTION trg_valida_item() RETURNS TRIGGER AS $$",
    "DECLARE v_estoque INT;",
    "BEGIN",
    ("  IF NEW.preco_unitario IS NULL THEN", 1),
    ("    SELECT preco INTO NEW.preco_unitario", 1),
    ("    FROM produto WHERE id_produto = NEW.id_produto;", 1),
    ("  END IF;", 1),
    "  SELECT COALESCE(SUM(quantidade), 0) INTO v_estoque",
    "  FROM armazenado WHERE id_produto = NEW.id_produto;",
    ("  IF v_estoque < NEW.quantidade THEN", 2),
    ("    RAISE EXCEPTION 'Estoque insuficiente ...';", 2),
    ("  END IF;", 2),
    "  RETURN NEW;",
    "END; $$ LANGUAGE plpgsql;",
    "",
    ("CREATE TRIGGER t1_valida_item", 3),
    ("BEFORE INSERT ON item_pedido", 3),
    ("FOR EACH ROW EXECUTE FUNCTION trg_valida_item();", 3),
]
corpo = titulo("Trigger de regra de negócio") + kicker("2.g · BEFORE INSERT em item_pedido")
h, alt = code(T, 90, 190, 1100, tam="s", i=1)
corpo += h
corpo += at(1230, 190, 600,
            '<div class="panel err" style="padding:20px 26px"><div class="mono" style="font-size:24px"><span class="kw">INSERT</span> INTO item_pedido<br>(pedido 8, produto 8, qtd <b>999</b>)</div>'
            '<div class="res e" style="font-size:25px;margin-top:16px;white-space:pre-wrap">Estoque insuficiente para\no produto 8 (disponível: 40,\npedido: 999)</div></div>'
            '<div class="muted" style="font-size:26px;margin-top:24px;line-height:1.4">Se a quantidade for válida e o preço vier vazio, o trigger usa o preço do catálogo.</div>', attrs=din(4))
corpo += at(1230, 760, 600, '<div class="rise muted" style="--i:2;font-size:25px;line-height:1.45">Outros dois no projeto:<br><span class="mono api">t2_recalcula_total</span> · AFTER<br><span class="mono api">t3_audita_status</span> · AFTER, auditoria</div>')
add(9, "Trigger de regra de negócio", 4, corpo, "B", 75,
    "<p>São três triggers, misturando BEFORE e AFTER: um que recalcula o total do pedido, um de auditoria do status e o que mostramos, o <b>t1</b>, que é uma regra de negócio.</p>"
    "<p>%s Primeiro, o preço: se o item chega sem preço unitário, a função busca o preço do catálogo.</p>"
    "<p>%s Depois, o estoque: soma o que há nos depósitos e, se não cobre a quantidade pedida, lança uma exceção e o INSERT é cancelado.</p>"
    "<p>%s A definição do trigger: BEFORE INSERT, por linha, em item_pedido. Ele roda antes de o item ser gravado, por isso consegue barrar.</p>"
    "<p>%s Na prática: pedir 999 unidades do produto 8, que tem 40, gera a mensagem do slide.</p>" % (clk(1), clk(2), clk(3), clk(4)),
    "Fechando.")

# ----------------------------------------------------------------------------
# 13. Resumo
# ----------------------------------------------------------------------------
corpo = at(0, 380, 1920, '<div class="rise" style="font-size:230px;font-weight:800;text-align:center;letter-spacing:-.045em">Obrigado!</div>')
add(10, "Obrigado!", 0, corpo, "B", 10,
    "<p>Obrigado! Ficamos à disposição para perguntas e para a avaliação no laboratório.</p>", "")

# ----------------------------------------------------------------------------
# Saída
# ----------------------------------------------------------------------------
acum = 0
for n in notas:
    m, s = n["time"] // 60, n["time"] % 60
    acum += n["time"]
    n["time"] = "%d:%02d" % (m, s)
    n["mark"] = "%d:%02d" % (acum // 60, acum % 60)

marcadores = "".join(
    '<marker id="h-%s" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="22" markerHeight="22" markerUnits="userSpaceOnUse" orient="auto-start-reverse"><path d="M0 0L10 5L0 10z" fill="%s"/></marker>' % (k, v)
    for k, v in [("a", "#0369a1"), ("b", "#b45309"), ("ok", "#15803d"), ("err", "#f87171"), ("api", "#c4b5fd")])
doc = ('<!doctype html>\n<html lang="pt-BR">\n<head>\n<meta charset="utf-8">\n<meta name="viewport" content="width=device-width, initial-scale=1">\n'
       '<title>Projeto BD2 · E-commerce</title>\n<link rel="stylesheet" href="assets/theme.css">\n</head>\n<body>\n'
       '<svg width="0" height="0" style="position:absolute" aria-hidden="true"><defs>%s</defs></svg>\n<main id="stage">\n%s\n</main>\n'
       '<script src="assets/notas.js"></script>\n<script src="assets/plano-b.js"></script>\n<script src="assets/deck.js"></script>\n</body>\n</html>\n'
       % (marcadores, "\n".join(slides)))
(RAIZ / "index.html").write_text(doc, encoding="utf-8")
(RAIZ / "assets" / "notas.js").write_text(
    "// Falas e transições. ▶n = avançar para o passo n.\nwindow.NOTES = " + json.dumps(notas, ensure_ascii=False, indent=1) + ";\n", encoding="utf-8")
print("ok:", len(slides), "slides · total", "%d:%02d" % (acum // 60, acum % 60))
