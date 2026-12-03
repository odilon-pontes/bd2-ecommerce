// Plano B (tecla P): saída real do psql, caso a demonstração ao vivo falhe.
// Capturada no ensaio em PostgreSQL 16 com codigo/bd-ecommerce-completo.sql. Recole a sua após o ensaio.
window.PLANO_B = `
== VISÃO: SELECT * FROM vw_resumo_pedidos ORDER BY id_pedido LIMIT 5;
 id_pedido | cliente             | forma_pagamento | transportadora      | cidade
         1 | João Silva          | CARTAO          | Correios            | João Pessoa
         2 | Maria Santos        | BOLETO          | Jadlog Logística SA | João Pessoa
         3 | Pedro Oliveira      | PIX             | Total Express Ltda  | São Paulo
         4 | Tech Solutions Ltda | BOLETO          | Azul Cargo Express  | São Paulo
         5 | Ana Costa           | CARTAO          | Sequoia Logística   | Rio de Janeiro

== FUNÇÃO: SELECT fn_alerta_reposicao(50);
 Produto 9 (Smartwatch Apple Watch SE): estoque 25 -> fornecedor: Samsung Brasil Ltda
 Produto 4 (Geladeira Brastemp Frost Free): estoque 30 -> fornecedor: Brastemp SA
 Produto 8 (Cafeteira Nespresso Essenza): estoque 40 -> fornecedor: Brastemp SA

 fn_total_vendas_categoria(1) = 4999.95     fn_tamanho_rede_indicacao(1) = 5
 NOTICE: Erro tratado: fn_total_vendas_categoria: Categoria 999 inexistente

== TRIGGERS (codigo/demo-ao-vivo.sql)
 T1 bloqueou: Estoque insuficiente para o produto 8 (disponível: 40, pedido: 999)
 T2: pedido 8, valor_total  919.89 -> 1269.88   (+ item de 349.99)
 T3 (auditoria_pedido): pedido 8 | enviado -> entregue | postgres

== ÍNDICES (EXPLAIN ANALYZE, PostgreSQL 18, 200 mil pedidos)
 idx_pedido_cliente_status  Parallel Seq Scan 181.666 ms -> Bitmap Index Scan  0.136 ms
 idx_pedido_data            Parallel Seq Scan 227.452 ms -> Bitmap Index Scan  0.680 ms
 idx_item_pedido_produto    Seq Scan           85.673 ms -> Index Scan         0.467 ms
`;
