# Projeto BD2 · E-commerce (PostgreSQL) — apresentação

Apresentação de 10 minutos (IFPB · Banco de Dados II · 2026.2) de Odilon Pontes e Matheus Machado.
HTML puro, sem build e sem dependências. Tema claro (cores do IFPB); o motor de navegação, notas e Plano B vem do repositório `cap27-thread-api`.

## Como abrir
Abra `index.html` no navegador (Chrome/Edge). Tudo funciona offline (fontes incluídas).

| Tecla | Ação |
|---|---|
| → / espaço / clique | próximo passo ou slide |
| ← | voltar |
| **N** | notas do apresentador (fala, tempo, transição; os `▶n` marcam os cliques) |
| **G** | índice de slides |
| **P** | Plano B: saída do psql já capturada, para usar se a demo ao vivo falhar |
| **F** | tela cheia |

## Roteiro (11 slides, 8:25)
1. Abertura · 2. Domínio · 3. MER conceitual · 4. Modelo lógico + criação · 5. Reescrita de consultas ·
6. Índices + EXPLAIN ANALYZE · 7. Visão · 8. Segurança · 9. Função com cursor · 10. Trigger · 11. Obrigado! A ordem segue o roteiro da disciplina.

## Arquivos
- `index.html`, `assets/` — slides, tema, motor (`deck.js`), notas (`notas.js`), Plano B (`plano-b.js`), imagens dos diagramas.
- `ferramentas/gerador.py` — **gera `index.html` e `notas.js`**. Edite os slides e as falas aqui e rode
  `python3 ferramentas/gerador.py`. Os números de EXPLAIN ANALYZE ficam no dicionário `DADOS` no topo.
- `codigo/bd-ecommerce-completo.sql` — script único do projeto (versão corrigida, ver abaixo).
- `codigo/bd-ecommerce-completo.ORIGINAL.sql` — o script como foi enviado.
- `codigo/demo-ao-vivo.sql` — visão, função e triggers para mostrar no laboratório (repetível).

## Correções feitas no script (testado em PostgreSQL 16)
1. `vw_fornecedor_cadastro` não incluía `telefone`, que é `NOT NULL` em `fornecedor`: o INSERT pela visão falhava.
   A visão agora expõe `telefone` e o teste de INSERT o informa.
2. `fn_alerta_reposicao` não compilava: `IF c_baixo IS OPEN` não existe em PL/pgSQL. Removido; o cursor aberto no
   bloco é fechado automaticamente quando a exceção desfaz o sub-bloco.
Com isso o script roda de ponta a ponta com 0 erros.

## Antes de apresentar
- Rode `codigo/bd-ecommerce-completo.sql` num banco vazio e depois `codigo/demo-ao-vivo.sql`.
- Os números do slide 6 (índices) foram medidos em PostgreSQL 18; os tempos de EXPLAIN ANALYZE variam por máquina. Refaça o ensaio, atualize `DADOS` no gerador e cole a saída no `assets/plano-b.js`.
