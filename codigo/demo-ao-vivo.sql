-- Demonstração ao vivo (visão, função, trigger) para a apresentação.
-- Pré-requisito: banco criado com bd-ecommerce-completo.sql.
-- Uso:  psql -d <seu_banco> -f codigo/demo-ao-vivo.sql
-- Os triggers rodam dentro de uma transação desfeita no final, então o script pode ser repetido.

\echo
\echo '=== VISÃO: vw_resumo_pedidos (visão 360° do pedido) ==='
SELECT id_pedido, cliente, status_pedido, forma_pagamento, transportadora, cidade, estado
FROM vw_resumo_pedidos
ORDER BY id_pedido
LIMIT 5;

\echo
\echo '=== FUNÇÃO: fn_alerta_reposicao (cursor + exceção) ==='
SELECT fn_alerta_reposicao(50);
SELECT fn_total_vendas_categoria(1) AS receita_eletronicos;
SELECT fn_tamanho_rede_indicacao(1) AS rede_do_joao;

\echo
\echo '--- exceção tratada: categoria inexistente ---'
DO $$
BEGIN
    PERFORM fn_total_vendas_categoria(999);
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Erro tratado: %', SQLERRM;
END $$;

\echo
\echo '=== TRIGGERS (dentro de BEGIN ... ROLLBACK) ==='
BEGIN;

\echo '--- T1 (BEFORE INSERT): bloqueia item sem estoque ---'
DO $$
BEGIN
    INSERT INTO item_pedido (id_pedido, id_produto, quantidade) VALUES (8, 8, 999);
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'T1 bloqueou: %', SQLERRM;
END $$;

\echo '--- T2 (AFTER): total do pedido 8 antes e depois de inserir um item ---'
SELECT id_pedido, valor_total AS antes FROM pedido WHERE id_pedido = 8;
INSERT INTO item_pedido (id_pedido, id_produto, quantidade) VALUES (8, 6, 1);
SELECT id_pedido, valor_total AS depois FROM pedido WHERE id_pedido = 8;

\echo '--- T3 (AFTER UPDATE OF status): auditoria ---'
UPDATE pedido SET status = 'entregue' WHERE id_pedido = 8;
SELECT id_pedido, status_antigo, status_novo, alterado_por FROM auditoria_pedido WHERE id_pedido = 8;

ROLLBACK;

-- PROCEDURE (grava de verdade e faz COMMIT/ROLLBACK por conta própria; por isso fica fora da transação acima):
--   CALL sp_realizar_pedido_pix(6, 6, 2, 12.50, 'carlos.lima@email.com');
--   SELECT * FROM vw_resumo_pedidos ORDER BY id_pedido DESC LIMIT 3;
