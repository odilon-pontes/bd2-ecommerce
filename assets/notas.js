// Falas e transições. ▶n = avançar para o passo n.
window.NOTES = [
 {
  "who": "A",
  "time": "0:20",
  "speech": "<p>Boa <span class=\"act\">[tarde/noite]</span>, pessoal. Somos o Odilon e o Matheus e vamos apresentar o projeto de banco de dados relacional de um e-commerce, implementado em PostgreSQL.</p><p>A ordem é a do roteiro: modelo, criação, consultas, índices, visões, segurança, funções e triggers. No final, escolhemos uma visão, uma função e um trigger para mostrar rodando.</p>",
  "transition": "Primeiro, o domínio que o banco precisa representar.",
  "mark": "0:20"
 },
 {
  "who": "A",
  "time": "0:30",
  "speech": "<p>O sistema precisa responder quatro perguntas.</p><p><span class=\"clk\" data-k=\"1\">▶1</span> <b>Quem compra:</b> clientes pessoa física ou jurídica, com telefones, endereços e um programa de indicação entre clientes.</p><p><span class=\"clk\" data-k=\"2\">▶2</span> <b>O que se vende:</b> produtos organizados em categorias, com fornecedores, vendedores e estoques em vários depósitos.</p><p><span class=\"clk\" data-k=\"3\">▶3</span> <b>Como se compra:</b> pedidos com itens, pagamento por cartão, boleto ou PIX, além de avaliações e divulgação por link.</p><p><span class=\"clk\" data-k=\"4\">▶4</span> <b>Como chega:</b> a entrega, feita por uma transportadora para um endereço.</p>",
  "transition": "Esse domínio vira o diagrama conceitual.",
  "mark": "0:50"
 },
 {
  "who": "A",
  "time": "1:10",
  "speech": "<p>Este é o diagrama conceitual. As entidades principais são Cliente, Produto, Pedido e Pagamento, e o resto orbita em torno delas.</p><p><span class=\"clk\" data-k=\"1\">▶1</span> <span class=\"act\">[apontar PF/PJ]</span> Cliente é uma <b>especialização</b>: PF tem CPF, nome e data de nascimento; PJ tem CNPJ e razão social. Um cliente é de um tipo ou do outro.</p><p><span class=\"clk\" data-k=\"2\">▶2</span> <span class=\"act\">[apontar a hierarquia de pagamento]</span> Pagamento também é especializado: cartão guarda número e bandeira, boleto guarda código de barras e vencimento, PIX guarda a chave.</p><p><span class=\"clk\" data-k=\"3\">▶3</span> <span class=\"act\">[apontar o losango Indica]</span> Aqui está o <b>auto-relacionamento Indica</b>: um cliente pode indicar vários, mas cada cliente foi indicado por no máximo um.</p><p><span class=\"clk\" data-k=\"4\">▶4</span> <span class=\"act\">[percorrer os quatro losangos]</span> Por fim, relacionamentos que carregam atributo: Contém guarda preço unitário e quantidade; Avalia guarda nota e comentário; Armazenado e Vendido por guardam quantidade.</p>",
  "transition": "Agora, como esse modelo vira tabelas.",
  "mark": "2:00"
 },
 {
  "who": "A",
  "time": "0:50",
  "speech": "<p>À esquerda, o modelo lógico: as especializações viram colunas com tipo, e os relacionamentos muitos-para-muitos viram tabelas próprias, como item_pedido, fornece e armazenado.</p><p>À direita, a tabela cliente mostra as regras de negócio no próprio DDL.</p><p><span class=\"clk\" data-k=\"1\">▶1</span> Chave primária serial.</p><p><span class=\"clk\" data-k=\"2\">▶2</span> E-mail obrigatório, único e com formato mínimo validado.</p><p><span class=\"clk\" data-k=\"3\">▶3</span> O tipo só aceita PF ou PJ.</p><p><span class=\"clk\" data-k=\"4\">▶4</span> A indicação é uma chave estrangeira para a própria tabela, com um CHECK que impede o cliente de indicar a si mesmo.</p><p>O banco foi populado com INSERTs, três UPDATEs e um DELETE, e escrevemos 12 consultas variadas, todas no script.</p>",
  "transition": "Com o banco pronto, vamos ver como reescrever consultas.",
  "mark": "2:50"
 },
 {
  "who": "A",
  "time": "0:50",
  "speech": "<p>Escolhemos duas consultas do projeto e escrevemos de outra forma. Nas duas, o resultado é exatamente o mesmo.</p><p><span class=\"clk\" data-k=\"1\">▶1</span> A primeira é a dos produtos acima da média da categoria. No original, a subconsulta é correlacionada e o banco a executa para cada produto. Na reescrita, calculamos a média por categoria uma só vez numa tabela derivada e juntamos. No EXPLAIN, sai o SubPlan por linha e entra um Hash Join com HashAggregate.</p><p><span class=\"clk\" data-k=\"2\">▶2</span> A segunda é a dos produtos nunca vendidos.</p><p><span class=\"clk\" data-k=\"3\">▶3</span> No original, LEFT JOIN com IS NULL. Na reescrita, NOT EXISTS, que o PostgreSQL executa como Anti Join e que deixa a intenção da consulta mais clara.</p>",
  "transition": "Falando em desempenho: índices.",
  "mark": "3:40"
 },
 {
  "who": "A",
  "time": "1:00",
  "speech": "<p>Para testar índices geramos 200 mil pedidos com generate_series e rodamos EXPLAIN ANALYZE antes e depois de cada índice. À esquerda, a consulta e o CREATE INDEX; à direita, a comparação, na mesma escala.</p><p><span class=\"clk\" data-k=\"1\">▶1</span> O <b>composto</b> em id_cliente e status: a consulta filtra por igualdade nas duas colunas. Saiu de um Parallel Seq Scan, que leu a tabela inteira de pedidos (1.710 páginas), para um Bitmap Index Scan que leu só 2 páginas: de cerca de 182 ms para 0,14 ms.</p><p><span class=\"clk\" data-k=\"2\">▶2</span> O de data_realizacao ajuda a consulta com BETWEEN: o índice está ordenado, então ele lê só o trecho do período. De cerca de 227 ms para 0,7 ms; o Bitmap Heap Scan leu 291 das 1.710 páginas.</p><p><span class=\"clk\" data-k=\"3\">▶3</span> O de produto em item_pedido: a chave primária começa por id_pedido, então não serve para buscar por produto. Antes o banco fazia um Seq Scan nas cerca de 200 mil linhas; agora faz um Index Scan. De cerca de 86 ms para 0,5 ms.</p><p><span class=\"act\">[se perguntarem: a consulta composta devolveu 0 linhas, o ganho vem de não ler a tabela]</span> A medição varia de máquina para máquina; o que importa é a mudança de plano: de varredura completa para acesso direto.</p>",
  "transition": "Agora o segundo bloco: o que o banco expõe para quem usa.",
  "mark": "4:40"
 },
 {
  "who": "B",
  "time": "0:55",
  "speech": "<p>Fizemos três visões: uma que aceita inserção, de cadastro de fornecedores, usada no próximo slide, e duas robustas. A que escolhemos mostrar é a <b>visão 360° do pedido</b>.</p><p><span class=\"clk\" data-k=\"1\">▶1</span> Primeiro, o COALESCE: cliente PF aparece pelo nome e cliente PJ pela razão social, na mesma coluna.</p><p><span class=\"clk\" data-k=\"2\">▶2</span> Depois, as junções. Só o cliente é JOIN obrigatório; pagamento, entrega, transportadora e endereço são LEFT JOIN, então um pedido recém-criado, ainda sem pagamento ou entrega, continua aparecendo.</p><p><span class=\"clk\" data-k=\"3\">▶3</span> O resultado: cada linha é um pedido completo, sem quem consulta precisar conhecer as cinco junções.</p>",
  "transition": "E quem pode usar essas visões? Segurança.",
  "mark": "5:35"
 },
 {
  "who": "B",
  "time": "0:30",
  "speech": "<p>Criamos o usuario_app com o mínimo necessário: INSERT na visão de cadastro e SELECT nas outras duas visões. Nada nas tabelas base.</p><p><span class=\"clk\" data-k=\"1\">▶1</span> A tabela de privilégios vem do information_schema.</p><p><span class=\"clk\" data-k=\"2\">▶2</span> E o teste: como usuario_app, o INSERT pela visão funciona; já o SELECT direto em cliente é negado.</p>",
  "transition": "Agora a lógica dentro do banco: funções.",
  "mark": "6:05"
 },
 {
  "who": "B",
  "time": "0:55",
  "speech": "<p>Temos três funções, todas com tratamento de exceção: uma de soma por categoria, uma com CTE recursiva para a rede de indicações e esta, que é a que mostramos: o <b>alerta de reposição</b>.</p><p><span class=\"clk\" data-k=\"1\">▶1</span> Ela declara um <b>cursor</b> com os produtos de estoque abaixo do limite e o percorre com OPEN, FETCH em laço e CLOSE, montando um relatório linha a linha.</p><p><span class=\"clk\" data-k=\"2\">▶2</span> Qualquer erro cai no bloco de exceção, que devolve uma mensagem identificando a função.</p><p><span class=\"clk\" data-k=\"3\">▶3</span> Com limite 50, saem a Apple Watch, a geladeira e a cafeteira, já com o fornecedor de cada uma.</p>",
  "transition": "Além de consultar, algumas regras o banco deve garantir sozinho, sem depender de quem chama: triggers.",
  "mark": "7:00"
 },
 {
  "who": "B",
  "time": "1:15",
  "speech": "<p>São três triggers, misturando BEFORE e AFTER: um que recalcula o total do pedido, um de auditoria do status e o que mostramos, o <b>t1</b>, que é uma regra de negócio.</p><p><span class=\"clk\" data-k=\"1\">▶1</span> Primeiro, o preço: se o item chega sem preço unitário, a função busca o preço do catálogo.</p><p><span class=\"clk\" data-k=\"2\">▶2</span> Depois, o estoque: soma o que há nos depósitos e, se não cobre a quantidade pedida, lança uma exceção e o INSERT é cancelado.</p><p><span class=\"clk\" data-k=\"3\">▶3</span> A definição do trigger: BEFORE INSERT, por linha, em item_pedido. Ele roda antes de o item ser gravado, por isso consegue barrar.</p><p><span class=\"clk\" data-k=\"4\">▶4</span> Na prática: pedir 999 unidades do produto 8, que tem 40, gera a mensagem do slide.</p>",
  "transition": "Fechando.",
  "mark": "8:15"
 },
 {
  "who": "B",
  "time": "0:10",
  "speech": "<p>Obrigado! Ficamos à disposição para perguntas e para a avaliação no laboratório.</p>",
  "transition": "",
  "mark": "8:25"
 }
];
