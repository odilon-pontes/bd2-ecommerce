-- CRIAÇÃO DE TABELAS
CREATE TABLE cliente (
  id_cliente    		SERIAL PRIMARY KEY,
  email	 	    		VARCHAR(50) NOT NULL UNIQUE CHECK (email LIKE '%_@_%'),
  CPF           		CHAR(11) UNIQUE CHECK (cpf ~ '^[0-9]{11}$'),
  nome          		VARCHAR(50),
  data_nasc     		DATE,
  CNPJ          		CHAR(14) UNIQUE CHECK (cnpj ~ '^[0-9]{14}$'),
  razao_social  		VARCHAR(100),
  cliente_tipo          CHAR(2) NOT NULL CHECK (cliente_tipo IN ('PF','PJ')),
  id_cliente_indicador  INT REFERENCES cliente(id_cliente) ON DELETE SET NULL,  
  CHECK (id_cliente_indicador <> id_cliente)
);


CREATE TABLE cliente_telefone (                                            
  id_cliente INT NOT NULL REFERENCES cliente(id_cliente) ON DELETE CASCADE,
  telefone   VARCHAR(20) NOT NULL,
  PRIMARY KEY (id_cliente, telefone)
);


CREATE TABLE endereco (
    id_endereco SERIAL       PRIMARY KEY,
    Logradouro  VARCHAR(100) NOT NULL,
    Numero      VARCHAR(10)  NOT NULL,
    Complemento VARCHAR(50),
    Bairro      VARCHAR(50)  NOT NULL,
    Cidade      VARCHAR(50)  NOT NULL,
    Estado      CHAR(2)      NOT NULL,
    CEP         CHAR(8)      NOT NULL CHECK (cep ~ '^[0-9]{8}$')
);

CREATE TABLE endereco_cliente (
    id_endereco INTEGER NOT NULL REFERENCES Endereco (id_endereco),
    id_cliente  INTEGER NOT NULL REFERENCES Cliente (id_cliente),
    PRIMARY KEY (id_endereco, id_cliente)
);


CREATE TABLE categoria (
    id_categoria 	SERIAL      PRIMARY KEY,
    nome   			VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE produto (
    id_produto       SERIAL        PRIMARY KEY,
    nome             VARCHAR(80)   NOT NULL,
    preco            NUMERIC(10,2) NOT NULL CHECK (Preco > 0),
    descricao        TEXT,
    id_categoria     INTEGER       NOT NULL REFERENCES Categoria (id_categoria),
    avaliacao_media  NUMERIC(3,2)
);


CREATE TABLE fornecedor (
    id_fornecedor   SERIAL	        PRIMARY KEY,
    razao_social 	VARCHAR(100) 	NOT NULL,
    CNPJ        	CHAR(14)     	NOT NULL UNIQUE CHECK (cnpj ~ '^[0-9]{14}$'),
    telefone    	VARCHAR(20)  	NOT NULL
);

CREATE TABLE fornece (
    id_fornecedor INTEGER NOT NULL REFERENCES Fornecedor (id_fornecedor),
    id_produto    INTEGER NOT NULL REFERENCES Produto (id_produto),
    PRIMARY KEY (id_fornecedor, id_produto)
);

CREATE TABLE vendedor (
    id_vendedor    	SERIAL       PRIMARY KEY,
    razao_social	VARCHAR(100) NOT NULL,
    localizacao		VARCHAR(80),
    CNPJ        	CHAR(14)     NOT NULL UNIQUE CHECK (cnpj ~ '^[0-9]{14}$')
);

CREATE TABLE produto_vendedor (
    id_vendedor INTEGER NOT NULL REFERENCES vendedor (id_vendedor),
    id_produto  INTEGER NOT NULL REFERENCES produto (id_produto),
    quantidade      INTEGER NOT NULL CHECK (Quantidade >= 0),
    PRIMARY KEY (id_vendedor, id_produto)
);

CREATE TABLE estoque (
    id_estoque 	SERIAL  PRIMARY KEY,
    localizacao VARCHAR(80) NOT NULL
);

CREATE TABLE armazenado (
  id_estoque INT NOT NULL REFERENCES estoque(id_estoque),
  id_produto INT NOT NULL REFERENCES produto(id_produto),
  quantidade INT NOT NULL CHECK (quantidade >= 0),
  PRIMARY KEY (id_estoque, id_produto)
);


CREATE TABLE pedido (
  id_pedido       SERIAL PRIMARY KEY,
  id_cliente      INT NOT NULL REFERENCES cliente(id_cliente),
  data_realizacao TIMESTAMP NOT NULL DEFAULT NOW(),
  status         VARCHAR(30)   NOT NULL CHECK (Status IN (
                       'pendente', 'em processamento', 'enviado', 'entregue', 'cancelado'
                   )),
  valor_total     NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (valor_total >= 0),
  frete           NUMERIC(10,2) NOT NULL DEFAULT 0 CHECK (frete >= 0)
);


CREATE TABLE item_pedido (                                                 
  id_pedido      INT NOT NULL REFERENCES pedido(id_pedido) ON DELETE CASCADE,
  id_produto     INT NOT NULL REFERENCES produto(id_produto),
  preco_unitario NUMERIC(10,2) NOT NULL CHECK (preco_unitario > 0),
  quantidade     INT NOT NULL CHECK (quantidade > 0),
  PRIMARY KEY (id_pedido, id_produto)
);


CREATE TABLE transportadora (
    id_transportadora   SERIAL       NOT NULL PRIMARY KEY,
    RazaoSocial 		VARCHAR(100) NOT NULL,
    CNPJ        		CHAR(14)     NOT NULL UNIQUE,
    Telefone    		VARCHAR(20)  NOT NULL,
    Email       		VARCHAR(50)  NOT NULL
);


CREATE TABLE entrega (
  id_entrega          SERIAL PRIMARY KEY,
  id_pedido           INT NOT NULL REFERENCES pedido(id_pedido),
  id_endereco         INT NOT NULL REFERENCES endereco(id_endereco),
  cnpj_transportadora CHAR(14) NOT NULL REFERENCES transportadora(cnpj),
  codigo_rastreio     VARCHAR(30) UNIQUE,
  data_enviado        DATE,
  data_prevista       DATE,
  data_entregue       DATE,
  status              VARCHAR(12) NOT NULL DEFAULT 'PREPARANDO'
                      CHECK (status IN ('PREPARANDO','ENVIADO','ENTREGUE')),
  CHECK (data_prevista >= data_enviado),
  CHECK (data_entregue >= data_enviado)
);


CREATE TABLE pagamento (
  id_pagamento		SERIAL PRIMARY KEY,
  id_pedido  		INTEGER       NOT NULL REFERENCES Pedido (id_pedido),
  data_pagamento	TIMESTAMP NOT NULL DEFAULT NOW(),
  status         	VARCHAR(10) NOT NULL DEFAULT 'PENDENTE'
                 	CHECK (status IN ('PENDENTE','APROVADO','RECUSADO','ESTORNADO')),
  valor          	NUMERIC(12,2) NOT NULL CHECK (valor > 0),
  NumCartao      	CHAR(16),
  Bandeira       	VARCHAR(30),
  ChavePIX       	VARCHAR(50),
  CodigoBarras   	VARCHAR(60),
  Data_vencimento 	DATE,
  pagamento_tipo    VARCHAR(7) NOT NULL CHECK (pagamento_tipo IN ('CARTAO','BOLETO','PIX'))
);


CREATE TABLE avaliacao (
  id_cliente 		INT NOT NULL REFERENCES cliente(id_cliente),
  id_produto 		INT NOT NULL REFERENCES produto(id_produto),
  nota       		INT NOT NULL CHECK (nota BETWEEN 1 AND 5),
  comentario 		TEXT,
  data_avaliacao  	DATE NOT NULL,
  PRIMARY KEY (id_cliente, id_produto)
);


CREATE TABLE divulgacao (                                                
  id_cliente INT NOT NULL REFERENCES cliente(id_cliente),
  id_produto INT NOT NULL REFERENCES produto(id_produto),
  link       VARCHAR(200) NOT NULL UNIQUE,
  PRIMARY KEY (id_cliente, id_produto)
);

-- POVOAMENTO DAS TABELAS

INSERT INTO categoria (nome) VALUES
('Eletrônicos'),
('Informática'),
('Eletrodomésticos'),
('Moda'),
('Esportes');

INSERT INTO produto (nome, preco, descricao, id_categoria) VALUES
('Smartphone Samsung Galaxy A55', 1899.99, 'Smartphone com tela AMOLED 6.6", 128GB, câmera 50MP', 1),
('Notebook Dell Inspiron 15', 3499.99, 'Notebook Intel Core i5, 8GB RAM, SSD 256GB, Windows 11', 2),
('Fone de Ouvido Bluetooth JBL', 299.99, 'Fone sem fio com cancelamento de ruído e 30h de bateria', 1),
('Geladeira Brastemp Frost Free', 2799.99, 'Geladeira 375L, tecnologia Frost Free, cor inox', 3),
('Tênis Nike Air Max', 599.99, 'Tênis esportivo masculino, solado Air Max, diversas cores', 5),
('Camiseta Polo Ralph Lauren', 349.99, 'Camiseta polo masculina, algodão premium, várias cores', 4),
('Monitor LG 24" Full HD', 899.99, 'Monitor IPS 24 polegadas, Full HD, 75Hz, HDMI', 2),
('Cafeteira Nespresso Essenza', 499.99, 'Cafeteira expresso automática, compatível com cápsulas Nespresso', 3),
('Smartwatch Apple Watch SE', 2199.99, 'Smartwatch com GPS, monitor cardíaco e resistência à água', 1),
('Mochila Adidas Originals', 249.99, 'Mochila esportiva com compartimento para notebook 15"', 5);

INSERT INTO cliente (email, cpf, nome, data_nasc, cnpj, razao_social, cliente_tipo, id_cliente_indicador) VALUES
('joao.silva@email.com', '12345678901', 'João Silva', '1990-05-15', NULL, NULL, 'PF', NULL),
('maria.santos@email.com', '98765432100', 'Maria Santos', '1985-08-22', NULL, NULL, 'PF', 1),
('pedro.oliveira@email.com', '45678912300', 'Pedro Oliveira', '1995-03-10', NULL, NULL, 'PF', 1),
('tech.solutions@email.com', NULL, NULL, NULL, '12345678000199', 'Tech Solutions Ltda', 'PJ', NULL),
('ana.costa@email.com', '78912345600', 'Ana Costa', '1992-11-30', NULL, NULL, 'PF', 2),
('carlos.lima@email.com', '32165498700', 'Carlos Lima', '1988-07-04', NULL, NULL, 'PF', 3),
('global.imports@email.com', NULL, NULL, NULL, '98765432000188', 'Global Imports SA', 'PJ', 4),
('julia.ferreira@email.com', '65498732100', 'Julia Ferreira', '1997-01-19', NULL, NULL, 'PF', 2),
('roberto.mendes@email.com', '15975348600', 'Roberto Mendes', '1983-09-25', NULL, NULL, 'PF', NULL),
('fernanda.lima@email.com', '75315985200', 'Fernanda Lima', '2000-12-08', NULL, NULL, 'PF', 9);

INSERT INTO cliente_telefone (telefone, id_cliente) VALUES
('83991234567', 1),
('83987654321', 2),
('83912345678', 3),
('8332109876', 4),
('83998765432', 5),
('83976543210', 6),
('8133445566', 7),
('83954321098', 8),
('83943210987', 9),
('83932109876', 10),
('83991112233', 1);

INSERT INTO endereco (logradouro, numero, complemento, bairro, cidade, estado, cep) VALUES
('Rua das Flores', '123', 'Apto 101', 'Centro', 'João Pessoa', 'PB', '58010000'),
('Av. Epitácio Pessoa', '456', NULL, 'Tambaú', 'João Pessoa', 'PB', '58039000'),
('Rua João Machado', '789', 'Sala 3', 'Centro', 'João Pessoa', 'PB', '58010100'),
('Av. Paulista', '1000', 'Conj 52', 'Bela Vista', 'São Paulo', 'SP', '01310100'),
('Rua Augusta', '200', NULL, 'Consolação', 'São Paulo', 'SP', '01305000'),
('Av. Atlântica', '500', 'Apto 302', 'Copacabana', 'Rio de Janeiro', 'RJ', '22010000'),
('Rua das Pedras', '88', NULL, 'Búzios', 'Armação dos Búzios', 'RJ', '28950000'),
('Av. Boa Viagem', '1500', 'Apto 201', 'Boa Viagem', 'Recife', 'PE', '51011000'),
('Rua do Sol', '321', NULL, 'Centro', 'Fortaleza', 'CE', '60010000'),
('Av. Beira Mar', '900', 'Apto 801', 'Meireles', 'Fortaleza', 'CE', '60165100');

INSERT INTO endereco_cliente (id_endereco, id_cliente) VALUES
(1, 1),
(2, 1),
(3, 2),
(4, 3),
(5, 4),
(6, 5),
(7, 6),
(8, 7),
(9, 8),
(10, 9),
(1, 10);

INSERT INTO fornecedor (razao_social, cnpj, telefone) VALUES
('Samsung Brasil Ltda', '11222333000101', '1133445566'),
('Dell Computadores Ltda', '22333444000102', '1144556677'),
('JBL do Brasil Ltda', '33444555000103', '1155667788'),
('Brastemp SA', '44555666000104', '1166778899'),
('Nike do Brasil Ltda', '55666777000105', '1177889900');

INSERT INTO fornece (id_fornecedor, id_produto) VALUES
(1, 1),
(1, 9),
(2, 2),
(2, 7),
(3, 3),
(4, 4),
(4, 8),
(5, 5),
(5, 10);

INSERT INTO vendedor (razao_social, localizacao, cnpj) VALUES
('Americanas SA', 'São Paulo, SP', '33014556000196'),
('Magazine Luiza SA', 'Franca, SP', '47960950000121'),
('Submarino Ltda', 'São Paulo, SP', '19522690000112'),
('Shoptime Ltda', 'Rio de Janeiro, RJ', '00776574000166'),
('Casas Bahia Ltda', 'São Caetano do Sul, SP', '33041243000107');

INSERT INTO produto_vendedor (id_vendedor, id_produto, quantidade) VALUES
(1, 1, 50),
(1, 3, 100),
(2, 2, 30),
(2, 7, 45),
(3, 4, 20),
(3, 8, 60),
(4, 5, 80),
(4, 6, 120),
(5, 9, 25),
(5, 10, 90);

INSERT INTO estoque (localizacao) VALUES
('Galpão SP - Zona Leste'),
('Galpão RJ - Duque de Caxias'),
('Galpão PE - Caruaru'),
('Galpão CE - Maracanaú'),
('Galpão PB - Santa Rita');

INSERT INTO armazenado (id_estoque, id_produto, quantidade) VALUES
(1, 1, 100),
(1, 2, 50),
(2, 3, 200),
(3, 4, 30),
(1, 5, 150),
(2, 6, 80),
(4, 7, 60),
(5, 8, 40),
(1, 9, 25),
(3, 10, 110);

INSERT INTO pedido (id_cliente, data_realizacao, status, valor_total, frete) VALUES
(1, '2026-01-10 10:00:00', 'entregue', 1899.99, 19.90),
(2, '2026-01-15 11:30:00', 'entregue', 3799.98, 39.90),
(3, '2026-02-05 14:15:00', 'enviado', 299.99, 9.90),
(4, '2026-02-10 09:20:00', 'em processamento', 2799.99, 49.90),
(5, '2026-02-20 16:45:00', 'pendente', 599.99, 14.90),
(6, '2026-03-01 08:10:00', 'cancelado', 349.99, 9.90),
(7, '2026-03-10 13:00:00', 'entregue', 2199.99, 29.90),
(8, '2026-03-15 17:50:00', 'enviado', 899.99, 19.90),
(9, '2026-04-01 12:05:00', 'entregue', 749.98, 14.90),
(10, '2026-04-10 15:40:00', 'em processamento', 499.99, 9.90);

INSERT INTO item_pedido (id_pedido, id_produto, quantidade, preco_unitario) VALUES
(1, 1, 1, 1899.99),
(2, 2, 1, 3499.99),
(2, 7, 2, 899.99),
(3, 3, 3, 299.99),
(4, 4, 1, 2799.99),
(5, 5, 2, 599.99),
(6, 6, 3, 349.99),
(7, 9, 1, 2199.99),
(8, 7, 1, 899.99),
(9, 5, 1, 599.99),
(9, 10, 2, 249.99),
(10, 8, 1, 499.99);

INSERT INTO Transportadora (RazaoSocial, CNPJ, Telefone, Email) VALUES
('Correios', '34028316000103', '08007251100', 'atendimento@correios.com.br'),
('Jadlog Logística SA', '04884082000135', '1132302800', 'contato@jadlog.com.br'),
('Total Express Ltda', '02722351000197', '1139434040', 'sac@totalexpress.com.br'),
('Azul Cargo Express', '09296295000160', '08007722953', 'cargo@voeazul.com.br'),
('Sequoia Logística', '11285947000188', '1135384900', 'contato@sequoia.com.br');

INSERT INTO entrega (id_pedido, id_endereco, cnpj_transportadora, codigo_rastreio, data_enviado, data_prevista, data_entregue, status) VALUES
(1, 1, '34028316000103', 'BR123456789BR', '2026-01-11', '2026-01-15', '2026-01-14', 'ENTREGUE'),
(2, 3, '04884082000135', 'JD987654321BR', '2026-01-16', '2026-01-22', '2026-01-21', 'ENTREGUE'),
(3, 4, '02722351000197', 'TX456789123BR', '2026-02-06', '2026-02-12', NULL, 'ENVIADO'),
(4, 5, '09296295000160', NULL, NULL, '2026-02-18', NULL, 'PREPARANDO'),
(5, 6, '11285947000188', NULL, NULL, '2026-02-28', NULL, 'PREPARANDO'),
(7, 8, '09296295000160', 'AZ789123456BR', '2026-03-15', '2026-03-25', '2026-03-22', 'ENTREGUE'),
(8, 9, '11285947000188', 'SQ321654987BR', '2026-03-16', '2026-03-22', NULL, 'ENVIADO'),
(9, 10, '34028316000103', 'BR654987321BR', '2026-04-02', '2026-04-08', '2026-04-07', 'ENTREGUE'),
(10, 1, '04884082000135', NULL, NULL, '2026-04-18', NULL, 'PREPARANDO');

INSERT INTO Pagamento (id_pedido, data_pagamento, status, valor, NumCartao, Bandeira, ChavePIX, CodigoBarras, Data_vencimento, pagamento_tipo) VALUES
(1, '2026-01-10 10:05:00', 'APROVADO', 1919.89, '1234567890123456', 'Visa', NULL, NULL, NULL, 'CARTAO'),
(2, '2026-01-15 11:35:00', 'APROVADO', 3839.88, NULL, NULL, NULL, '34191790010104351004791020150008291070026000', '2026-01-20', 'BOLETO'),
(3, '2026-02-05 14:20:00', 'APROVADO', 309.89, NULL, NULL, 'pedro.oliveira@email.com', NULL, NULL, 'PIX'),
(4, '2026-02-10 09:25:00', 'PENDENTE', 2849.89, NULL, NULL, NULL, '34191790010104351004791020150008291070027000', '2026-02-15', 'BOLETO'),
(5, '2026-02-20 16:50:00', 'PENDENTE', 614.89, '9876543210987654', 'Mastercard', NULL, NULL, NULL, 'CARTAO'),
(6, '2026-03-01 08:15:00', 'RECUSADO', 359.89, '1111222233334444', 'Elo', NULL, NULL, NULL, 'CARTAO'),
(7, '2026-03-10 13:05:00', 'APROVADO', 2229.89, NULL, NULL, 'global.imports@email.com', NULL, NULL, 'PIX'),
(8, '2026-03-15 17:55:00', 'APROVADO', 919.89, NULL, NULL, 'julia.ferreira@email.com', NULL, NULL, 'PIX'),
(9, '2026-04-01 12:10:00', 'APROVADO', 764.88, '5555666677778888', 'Visa', NULL, NULL, NULL, 'CARTAO'),
(10, '2026-04-10 15:45:00', 'PENDENTE', 509.89, NULL, NULL, NULL, '34191790010104351004791020150008291070028000', '2026-04-15', 'BOLETO');

INSERT INTO avaliacao (id_cliente, id_produto, nota, comentario, data_avaliacao) VALUES
(1, 1, 5, 'Ótimo smartphone, câmera excelente!', '2026-01-20'),
(2, 2, 4, 'Notebook rápido, mas esquenta um pouco.', '2026-01-25'),
(2, 7, 5, 'Monitor incrível, cores muito vivas.', '2026-01-26'),
(3, 3, 4, 'Som ótimo, confortável para usar por horas.', '2026-02-15'),
(7, 9, 5, 'Smartwatch perfeito, vale cada centavo.', '2026-03-25'),
(8, 7, 3, 'Bom monitor, mas demorou para chegar.', '2026-03-28'),
(9, 5, 5, 'Tênis muito confortável, super recomendo!', '2026-04-10'),
(9, 10, 4, 'Mochila resistente e espaçosa.', '2026-04-11');

INSERT INTO divulgacao (id_cliente, id_produto, link) VALUES
(1, 1, 'https://ecommerce.com/afiliado/joao/smartphone-samsung'),
(1, 3, 'https://ecommerce.com/afiliado/joao/fone-jbl'),
(2, 2, 'https://ecommerce.com/afiliado/maria/notebook-dell'),
(3, 5, 'https://ecommerce.com/afiliado/pedro/tenis-nike'),
(5, 9, 'https://ecommerce.com/afiliado/ana/apple-watch'),
(9, 10, 'https://ecommerce.com/afiliado/roberto/mochila-adidas');

-- UPDATE 1: recalcular o valor total dos pedidos (itens + frete)
UPDATE pedido p SET valor_total =
  (SELECT COALESCE(SUM(ip.quantidade*ip.preco_unitario),0) FROM item_pedido ip WHERE ip.id_pedido=p.id_pedido) + p.frete;
-- UPDATE 2: reajuste promocional de 5% nos produtos da categoria Eletrônicos
UPDATE produto SET preco = ROUND(preco*1.05,2) WHERE id_categoria = (SELECT id_categoria FROM categoria WHERE nome='Eletrônicos');
-- UPDATE 3: atualizar a avaliação média dos produtos a partir das avaliações
UPDATE produto p SET avaliacao_media = COALESCE((SELECT ROUND(AVG(a.nota),2) FROM avaliacao a WHERE a.id_produto=p.id_produto),0);
-- DELETE: remover pedido cancelado (itens saem por ON DELETE CASCADE; o pagamento é removido antes por não ter cascade)
DELETE FROM pagamento WHERE id_pedido=6;
DELETE FROM pedido WHERE id_pedido=6 AND status='cancelado';

SELECT * FROM cliente;
SELECT * FROM cliente_telefone;
SELECT * FROM endereco;
SELECT * FROM endereco_cliente;
SELECT * FROM categoria;
SELECT * FROM produto;
SELECT * FROM fornecedor;
SELECT * FROM fornece;
SELECT * FROM vendedor;
SELECT * FROM produto_vendedor;
SELECT * FROM estoque;
SELECT * FROM armazenado;
SELECT * FROM pedido;
SELECT * FROM item_pedido;
SELECT * FROM transportadora;
SELECT * FROM entrega;
SELECT * FROM Pagamento;
SELECT * FROM avaliacao;
SELECT * FROM divulgacao;

-- 2.a.iii  12 CONSULTAS

-- 3 consultas com JOIN

-- 1 Pedidos de clientes PF com status concluído/em trânsito e valor entre 100 e 5000.
SELECT p.id_pedido, c.nome, p.status, p.valor_total
FROM pedido p
JOIN cliente c ON c.id_cliente = p.id_cliente
WHERE c.cliente_tipo = 'PF'
  AND p.status IN ('enviado', 'entregue')
  AND p.valor_total BETWEEN 100 AND 5000;

-- 2 Itens vendidos de Eletrônicos ou Informática com preço unitário entre 50 e 3000.
SELECT ip.id_pedido, pr.nome AS produto, ca.nome AS categoria, ip.quantidade, ip.preco_unitario
FROM item_pedido ip
JOIN produto pr ON pr.id_produto = ip.id_produto
JOIN categoria ca ON ca.id_categoria = pr.id_categoria
WHERE ca.nome IN ('Eletrônicos', 'Informática')
  AND ip.preco_unitario BETWEEN 50 AND 3000;

-- 3 Quem indicou quem no programa de indicação (filtrando por domínio de e-mail do indicador).
SELECT c.email AS indicado, i.email AS indicador
FROM cliente c
JOIN cliente i ON i.id_cliente = c.id_cliente_indicador
WHERE i.email LIKE '%@email.com';

-- 2 consultas com LEFT / RIGHT / FULL OUTER JOIN

-- 1 Produtos que nunca constaram em nenhum item de pedido.
SELECT p.id_produto, p.nome
FROM produto p
LEFT JOIN item_pedido ip ON ip.id_produto = p.id_produto
WHERE ip.id_pedido IS NULL;

-- 2 Clientes cadastrados que ainda não realizaram nenhum pedido.
SELECT c.id_cliente, c.email, c.cliente_tipo
FROM cliente c
LEFT JOIN pedido pe ON pe.id_cliente = c.id_cliente
WHERE pe.id_pedido IS NULL;

-- 2 consultas com GROUP BY e HAVING

-- 1 Categorias com receita bruta de itens em pedidos não cancelados acima de 1000.
SELECT ca.nome,
       COUNT(DISTINCT pe.id_pedido) AS qtd_pedidos,
       SUM(ip.quantidade * ip.preco_unitario) AS receita
FROM categoria ca
JOIN produto pr ON pr.id_categoria = ca.id_categoria
JOIN item_pedido ip ON ip.id_produto = pr.id_produto
JOIN pedido pe ON pe.id_pedido = ip.id_pedido
WHERE pe.status <> 'cancelado'
GROUP BY ca.nome
HAVING SUM(ip.quantidade * ip.preco_unitario) > 1000
ORDER BY receita DESC;

-- 2 Clientes com 1 ou mais pedidos em 2026 e gasto total acumulado.
SELECT c.email,
       COUNT(*) AS qtd_pedidos,
       SUM(p.valor_total) AS total
FROM cliente c
JOIN pedido p ON p.id_cliente = c.id_cliente
WHERE p.data_realizacao >= TIMESTAMP '2026-01-01 00:00:00'
GROUP BY c.email
HAVING COUNT(*) >= 1;

-- 1 consulta com operação de conjunto

-- 1 Clientes engajados: os que avaliaram produtos OU indicaram outros clientes.
SELECT c.email
FROM cliente c
JOIN avaliacao a ON a.id_cliente = c.id_cliente
UNION
SELECT i.email
FROM cliente c
JOIN cliente i ON i.id_cliente = c.id_cliente_indicador;

-- 2 consultas com subqueries

-- 1 Produtos com preço acima da média geral do catálogo.
SELECT nome, preco
FROM produto
WHERE preco > (SELECT AVG(preco) FROM produto);

-- 2 Produtos com preço acima da média da própria categoria.
SELECT p.nome, p.preco, p.id_categoria
FROM produto p
WHERE p.preco > (
    SELECT AVG(p2.preco)
    FROM produto p2
    WHERE p2.id_categoria = p.id_categoria
);

-- 2 consultas com WITH

-- 1 Clientes cujo gasto total (em pedidos não cancelados) supera a média por cliente.
WITH gasto AS (
    SELECT id_cliente, SUM(valor_total) AS total
    FROM pedido
    WHERE status <> 'cancelado'
    GROUP BY id_cliente
)
SELECT c.email, g.total
FROM gasto g
JOIN cliente c ON c.id_cliente = g.id_cliente
WHERE g.total > (SELECT AVG(total) FROM gasto)
ORDER BY g.total DESC;

-- 2 Produtos bem avaliados (média >= 4) e quantidade total já vendida.
WITH bem_avaliados AS (
    SELECT id_produto, ROUND(AVG(nota), 2) AS media
    FROM avaliacao
    GROUP BY id_produto
    HAVING AVG(nota) >= 4
),
vendas AS (
    SELECT id_produto, SUM(quantidade) AS qtd
    FROM item_pedido
    GROUP BY id_produto
)
SELECT p.nome, b.media, COALESCE(v.qtd, 0) AS qtd_vendida
FROM bem_avaliados b
JOIN produto p ON p.id_produto = b.id_produto
LEFT JOIN vendas v ON v.id_produto = b.id_produto
ORDER BY b.media DESC;

-- 2.b  REESCRITA DE CONSULTAS

-- 1 Original - subquery correlacionada.
SELECT p.nome, p.preco, p.id_categoria
FROM produto p
WHERE p.preco > (
    SELECT AVG(p2.preco)
    FROM produto p2
    WHERE p2.id_categoria = p.id_categoria
);

-- 1 Reescrita - JOIN com tabela derivada.
SELECT p.nome, p.preco, p.id_categoria
FROM produto p
JOIN (
    SELECT id_categoria, AVG(preco) AS media
    FROM produto
    GROUP BY id_categoria
) m ON m.id_categoria = p.id_categoria
WHERE p.preco > m.media;

-- Justificativa - Na consulta original, o banco pode recalcular a média da 
-- categoria para cada produto analisado. Na reescrita, a média de cada categoria 
-- é calculada uma única vez e depois comparada com os produtos. 
-- Isso evita trabalho repetido e fica mais rápido quando a tabela cresce.

-- 2 Original - LEFT JOIN + IS NULL.
SELECT p.id_produto, p.nome
FROM produto p
LEFT JOIN item_pedido ip ON ip.id_produto = p.id_produto
WHERE ip.id_pedido IS NULL;

-- 2 Reescrita - NOT EXISTS
SELECT p.id_produto, p.nome
FROM produto p
WHERE NOT EXISTS (
    SELECT 1
    FROM item_pedido ip
    WHERE ip.id_produto = p.id_produto
);

-- Justificativa - Na consulta original, o LEFT JOIN junta todos os produtos com 
-- todos os seus itens de pedido e só depois descarta quem tem correspondência. 
-- Na reescrita, o NOT EXISTS pergunta diretamente "este produto tem algum item de pedido?" 
-- e para de procurar assim que acha o primeiro.

-- 2.c  ÍNDICES: planejamento e avaliação (EXPLAIN / EXPLAIN ANALYZE)

-- POVOAMENTO EM GRANDE VOLUME (testar os índices).

-- 5.000 clientes.
INSERT INTO cliente (id_cliente, email, cpf, nome, data_nasc, cliente_tipo)
SELECT g, 'cli' || g || '@teste.com', lpad(g::text, 11, '0'), 'Cliente ' || g,
       DATE '1990-01-01' + (g % 9000), 'PF'
FROM generate_series(1001, 6000) g;

-- 200.000 pedidos.
INSERT INTO pedido (id_pedido, id_cliente, data_realizacao, status, valor_total, frete)
SELECT g,
       1001 + (g % 5000),
       TIMESTAMP '2025-01-01' + (g % 700) * INTERVAL '1 day',
       (ARRAY['pendente', 'em processamento', 'enviado', 'entregue', 'cancelado'])[1 + (g % 5)],
       100.00,
       10.00
FROM generate_series(1001, 201000) g;

-- 1 item para cada pedido criado.
INSERT INTO item_pedido (id_pedido, id_produto, preco_unitario, quantidade)
SELECT g, 1 + (g % 8), 100.00, 1 + (g % 3)
FROM generate_series(1001, 201000) g;

-- Atualiza as estatísticas para o otimizador escolher o plano corretamente.
ANALYZE;

-- Índice 1
EXPLAIN ANALYZE SELECT * FROM pedido WHERE id_cliente = 3500 AND status = 'entregue';
CREATE INDEX idx_pedido_cliente_status ON pedido (id_cliente, status);
ANALYZE pedido;
EXPLAIN ANALYZE SELECT * FROM pedido WHERE id_cliente = 3500 AND status = 'entregue';

-- Justificativa - Sem índice, o banco lê todos os pedidos para achar os de um cliente com um certo status. 
-- Com o índice composto, ele vai direto aos pedidos daquele cliente com aquele status. 

-- Índice 2
EXPLAIN ANALYZE SELECT * FROM pedido WHERE data_realizacao BETWEEN '2026-01-01' AND '2026-01-03';
CREATE INDEX idx_pedido_data ON pedido (data_realizacao);
ANALYZE pedido;
EXPLAIN ANALYZE SELECT * FROM pedido WHERE data_realizacao BETWEEN '2026-01-01' AND '2026-01-03';

-- Justificativa - Sem índice, o banco lê todos os pedidos para achar os de um período. 
-- Com o índice, as datas ficam ordenadas, e o banco vai direto ao início do período e lê só aquele trecho. 

-- Índice 3
EXPLAIN ANALYZE SELECT * FROM item_pedido WHERE id_produto = 10;
CREATE INDEX idx_item_pedido_produto ON item_pedido (id_produto);
ANALYZE item_pedido;
EXPLAIN ANALYZE SELECT * FROM item_pedido WHERE id_produto = 10;

-- Justificativa - Sem índice, o banco lê todos os itens de pedido para achar os de um produto. 
-- A chave primária não ajuda, porque ela começa por id_pedido e só serve para buscas que partem do pedido. 
-- Com o índice, ele vai direto aos itens daquele produto.

-- Limpeza do volume artificial.
DELETE FROM item_pedido WHERE id_pedido > 1000;
DELETE FROM pedido WHERE id_pedido > 1000;
DELETE FROM cliente WHERE id_cliente > 1000;

DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT table_name, column_name
        FROM information_schema.columns
        WHERE table_schema = 'public'
          AND column_default LIKE 'nextval%'
    LOOP
        EXECUTE format(
            'SELECT setval(pg_get_serial_sequence(%L, %L), COALESCE((SELECT MAX(%I) FROM %I), 1))',
            r.table_name, r.column_name, r.column_name, r.table_name
        );
    END LOOP;
END $$;

ANALYZE;

-- 2.d  VISÕES

-- 1 cadastro simplificado de fornecedores com CHECK OPTION.
CREATE OR REPLACE VIEW vw_fornecedor_cadastro AS
SELECT id_fornecedor, razao_social, cnpj, telefone
FROM fornecedor
WHERE cnpj IS NOT NULL
WITH CHECK OPTION;

-- 1 visão 360° do pedido (cliente PF/PJ, pagamento, entrega, transportadora e destino).
CREATE OR REPLACE VIEW vw_resumo_pedidos AS
SELECT p.id_pedido,
       p.data_realizacao,
       p.status AS status_pedido,
       COALESCE(c.nome, c.razao_social, c.email) AS cliente,
       c.cliente_tipo,
       c.email,
       p.valor_total,
       pg.pagamento_tipo AS forma_pagamento,
       pg.status AS status_pagamento,
       t.razaosocial AS transportadora,
       e.codigo_rastreio,
       e.status AS status_entrega,
       en.cidade,
       en.estado
FROM pedido p
JOIN cliente c ON c.id_cliente = p.id_cliente
LEFT JOIN pagamento pg ON pg.id_pedido = p.id_pedido
LEFT JOIN entrega e ON e.id_pedido = p.id_pedido
LEFT JOIN transportadora t ON t.cnpj = e.cnpj_transportadora
LEFT JOIN endereco en ON en.id_endereco = e.id_endereco;

-- 2 desempenho comercial por produto (vendas, receita, avaliações e estoque).
CREATE OR REPLACE VIEW vw_desempenho_produto AS
SELECT p.id_produto,
       p.nome AS produto,
       ca.nome AS categoria,
       p.preco,
       COALESCE(v.qtd_vendida, 0) AS qtd_vendida,
       COALESCE(v.receita, 0) AS receita,
       COALESCE(a.qtd_avaliacoes, 0) AS qtd_avaliacoes,
       a.avaliacao_media,
       COALESCE(e.qtd_estoque, 0) AS qtd_estoque
FROM produto p
JOIN categoria ca ON ca.id_categoria = p.id_categoria
LEFT JOIN (
    SELECT ip.id_produto,
           SUM(ip.quantidade) AS qtd_vendida,
           SUM(ip.quantidade * ip.preco_unitario) AS receita
    FROM item_pedido ip
    JOIN pedido pe ON pe.id_pedido = ip.id_pedido
    WHERE pe.status <> 'cancelado'
    GROUP BY ip.id_produto
) v ON v.id_produto = p.id_produto
LEFT JOIN (
    SELECT id_produto,
           COUNT(*) AS qtd_avaliacoes,
           ROUND(AVG(nota)::numeric, 2) AS avaliacao_media
    FROM avaliacao
    GROUP BY id_produto
) a ON a.id_produto = p.id_produto
LEFT JOIN (
    SELECT id_produto,
           SUM(quantidade) AS qtd_estoque
    FROM armazenado
    GROUP BY id_produto
) e ON e.id_produto = p.id_produto;

SELECT * FROM vw_resumo_pedidos ORDER BY id_pedido;
SELECT * FROM vw_desempenho_produto ORDER BY receita DESC;

-- 2.e  SEGURANÇA E CONTROLE DE ACESSO
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'usuario_app') THEN
        CREATE USER usuario_app WITH PASSWORD 'App@2026';
    END IF;
END $$;

GRANT USAGE ON SCHEMA public TO usuario_app;
GRANT INSERT ON vw_fornecedor_cadastro TO usuario_app;
GRANT USAGE, SELECT ON SEQUENCE fornecedor_id_fornecedor_seq TO usuario_app;
GRANT SELECT ON vw_resumo_pedidos, vw_desempenho_produto TO usuario_app;

-- Mostrar os acessos concedidos
SELECT grantee, table_name, privilege_type
FROM information_schema.role_table_grants
WHERE grantee = 'usuario_app'
ORDER BY table_name, privilege_type;

-- Teste de acesso como usuario_app
SET ROLE usuario_app;
INSERT INTO vw_fornecedor_cadastro (razao_social, cnpj, telefone)
VALUES ('Fornecedor Novo LTDA', '90000000000104', '8332221100');
SELECT id_produto, produto, qtd_vendida FROM vw_desempenho_produto LIMIT 3;
RESET ROLE;
-- conferência do INSERT feito pelo usuario_app através da visão
SELECT id_fornecedor, razao_social, cnpj, telefone FROM vw_fornecedor_cadastro ORDER BY id_fornecedor DESC LIMIT 2;

-- Teste de bloqueio em tabela base
DO $$
BEGIN
    SET LOCAL ROLE usuario_app;
    PERFORM * FROM cliente;
EXCEPTION WHEN insufficient_privilege THEN
    RAISE NOTICE 'Acesso negado à tabela cliente (esperado): %', SQLERRM;
END $$;

-- 2.f  FUNÇÕES E PROCEDURE (todas com tratamento de exceção)

-- 1 receita total de uma categoria em pedidos não cancelados.
CREATE OR REPLACE FUNCTION fn_total_vendas_categoria(p_id_categoria INT) RETURNS NUMERIC AS $$
DECLARE
    v_total NUMERIC;
BEGIN
    IF NOT EXISTS (SELECT 1 FROM categoria WHERE id_categoria = p_id_categoria) THEN
        RAISE EXCEPTION 'Categoria % inexistente', p_id_categoria;
    END IF;

    SELECT COALESCE(SUM(ip.quantidade * ip.preco_unitario), 0)
    INTO v_total
    FROM item_pedido ip
    JOIN produto p ON p.id_produto = ip.id_produto
    JOIN pedido pe ON pe.id_pedido = ip.id_pedido
    WHERE p.id_categoria = p_id_categoria
      AND pe.status <> 'cancelado';

    RETURN v_total;
EXCEPTION WHEN OTHERS THEN
    RAISE EXCEPTION 'fn_total_vendas_categoria: %', SQLERRM;
END;
$$ LANGUAGE plpgsql;

-- 1 alerta de reposição para produtos com estoque abaixo do limite.
CREATE OR REPLACE FUNCTION fn_alerta_reposicao(p_limite INT DEFAULT 20) RETURNS TEXT AS $$
DECLARE
    c_baixo CURSOR (lim INT) FOR
        SELECT p.id_produto,
               p.nome,
               COALESCE(SUM(a.quantidade), 0) AS qtd,
               (
                   SELECT f.razao_social
                   FROM fornece fo
                   JOIN fornecedor f ON f.id_fornecedor = fo.id_fornecedor
                   WHERE fo.id_produto = p.id_produto
                   LIMIT 1
               ) AS fornecedor
        FROM produto p
        LEFT JOIN armazenado a ON a.id_produto = p.id_produto
        GROUP BY p.id_produto, p.nome
        HAVING COALESCE(SUM(a.quantidade), 0) < lim
        ORDER BY 3;
    r RECORD;
    v_rel TEXT := '';
BEGIN
    IF p_limite < 0 THEN
        RAISE EXCEPTION 'Limite não pode ser negativo';
    END IF;

    OPEN c_baixo(p_limite);
    LOOP
        FETCH c_baixo INTO r;
        EXIT WHEN NOT FOUND;
        v_rel := v_rel || format(
            E'Produto %s (%s): estoque %s -> fornecedor: %s\n',
            r.id_produto, r.nome, r.qtd, COALESCE(r.fornecedor, 'N/D')
        );
    END LOOP;
    CLOSE c_baixo;

    RETURN CASE WHEN v_rel = '' THEN 'Nenhum produto abaixo do limite.' ELSE v_rel END;
EXCEPTION WHEN OTHERS THEN
    -- o cursor aberto no bloco é fechado automaticamente quando a exceção desfaz o sub-bloco
    RAISE EXCEPTION 'fn_alerta_reposicao: %', SQLERRM;
END;
$$ LANGUAGE plpgsql;

-- 2 tamanho da rede de indicação (diretos e indiretos) de um cliente.
CREATE OR REPLACE FUNCTION fn_tamanho_rede_indicacao(p_id_cliente INT) RETURNS INT AS $$
DECLARE
    v INT;
BEGIN
    IF NOT EXISTS (SELECT 1 FROM cliente WHERE id_cliente = p_id_cliente) THEN
        RAISE EXCEPTION 'Cliente % não encontrado', p_id_cliente;
    END IF;

    WITH RECURSIVE rede AS (
        SELECT id_cliente
        FROM cliente
        WHERE id_cliente_indicador = p_id_cliente
        UNION
        SELECT c.id_cliente
        FROM cliente c
        JOIN rede r ON c.id_cliente_indicador = r.id_cliente
    )
    SELECT COUNT(*) INTO v FROM rede;

    RETURN v;
EXCEPTION WHEN OTHERS THEN
    RAISE EXCEPTION 'fn_tamanho_rede_indicacao: %', SQLERRM;
END;
$$ LANGUAGE plpgsql;

-- 1 procedure de pedido rápido via PIX.
CREATE OR REPLACE PROCEDURE sp_realizar_pedido_pix(
    p_id_cliente INT,
    p_id_produto INT,
    p_quantidade INT,
    p_frete NUMERIC,
    p_chave_pix VARCHAR
) AS $$
DECLARE
    v_pedido INT;
    v_estoque INT;
    v_preco NUMERIC;
    v_total NUMERIC;
    v_erro TEXT;
BEGIN
    BEGIN
        IF p_quantidade <= 0 THEN
            RAISE EXCEPTION 'Quantidade deve ser maior que zero';
        END IF;

        IF NOT EXISTS (SELECT 1 FROM cliente WHERE id_cliente = p_id_cliente) THEN
            RAISE EXCEPTION 'Cliente % inexistente', p_id_cliente;
        END IF;

        SELECT id_estoque INTO v_estoque
        FROM armazenado
        WHERE id_produto = p_id_produto AND quantidade >= p_quantidade
        ORDER BY quantidade DESC
        LIMIT 1;

        IF v_estoque IS NULL THEN
            RAISE EXCEPTION 'Estoque insuficiente (em um único depósito) para o produto %', p_id_produto;
        END IF;

        SELECT preco INTO v_preco
        FROM produto
        WHERE id_produto = p_id_produto;

        INSERT INTO pedido (id_cliente, status, frete)
        VALUES (p_id_cliente, 'pendente', p_frete)
        RETURNING id_pedido INTO v_pedido;

        INSERT INTO item_pedido (id_pedido, id_produto, preco_unitario, quantidade)
        VALUES (v_pedido, p_id_produto, v_preco, p_quantidade);

        UPDATE armazenado
        SET quantidade = quantidade - p_quantidade
        WHERE id_estoque = v_estoque AND id_produto = p_id_produto;

        SELECT valor_total INTO v_total
        FROM pedido
        WHERE id_pedido = v_pedido;

        INSERT INTO pagamento (id_pedido, valor, status, pagamento_tipo, chavepix)
        VALUES (v_pedido, v_total, 'PENDENTE', 'PIX', p_chave_pix);
    EXCEPTION WHEN OTHERS THEN
        v_erro := SQLERRM;
    END;

    IF v_erro IS NOT NULL THEN
        ROLLBACK;
        RAISE EXCEPTION 'Pedido não realizado: %', v_erro;
    ELSE
        COMMIT;
        RAISE NOTICE 'Pedido % criado com sucesso (total %).', v_pedido, v_total;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- 2.g  TRIGGERS (funções de trigger distintas das funções da seção f)

-- 1 preenche preço unitário se omitido e valida estoque.
CREATE OR REPLACE FUNCTION trg_valida_item() RETURNS TRIGGER AS $$
DECLARE
    v_estoque INT;
BEGIN
    IF NEW.preco_unitario IS NULL THEN
        SELECT preco INTO NEW.preco_unitario
        FROM produto
        WHERE id_produto = NEW.id_produto;
    END IF;

    SELECT COALESCE(SUM(quantidade), 0) INTO v_estoque
    FROM armazenado
    WHERE id_produto = NEW.id_produto;

    IF v_estoque < NEW.quantidade THEN
        RAISE EXCEPTION 'Estoque insuficiente para o produto % (disponível: %, pedido: %)',
            NEW.id_produto, v_estoque, NEW.quantidade;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS t1_valida_item ON item_pedido;
CREATE TRIGGER t1_valida_item
BEFORE INSERT ON item_pedido
FOR EACH ROW
EXECUTE FUNCTION trg_valida_item();

-- 2 mantém pedido.valor_total = soma(quantidade * preco_unitario) + frete.
CREATE OR REPLACE FUNCTION trg_recalcula_total() RETURNS TRIGGER AS $$
DECLARE
    v_id INT;
BEGIN
    v_id := CASE WHEN TG_OP = 'DELETE' THEN OLD.id_pedido ELSE NEW.id_pedido END;

    UPDATE pedido p
    SET valor_total = COALESCE((
        SELECT SUM(quantidade * preco_unitario)
        FROM item_pedido
        WHERE id_pedido = v_id
    ), 0) + p.frete
    WHERE p.id_pedido = v_id;

    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS t2_recalcula_total ON item_pedido;
CREATE TRIGGER t2_recalcula_total
AFTER INSERT OR UPDATE OR DELETE ON item_pedido
FOR EACH ROW
EXECUTE FUNCTION trg_recalcula_total();

-- 3 registra alterações de status do pedido.
CREATE TABLE IF NOT EXISTS auditoria_pedido (
    id_auditoria   SERIAL PRIMARY KEY,
    id_pedido      INT NOT NULL REFERENCES pedido(id_pedido) ON DELETE CASCADE,
    status_antigo  VARCHAR(30),
    status_novo    VARCHAR(30) NOT NULL,
    alterado_em    TIMESTAMP NOT NULL DEFAULT NOW(),
    alterado_por   VARCHAR(100) NOT NULL DEFAULT CURRENT_USER
);

CREATE OR REPLACE FUNCTION trg_audita_status() RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO auditoria_pedido (id_pedido, status_antigo, status_novo)
    VALUES (OLD.id_pedido, OLD.status, NEW.status);
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS t3_audita_status ON pedido;
CREATE TRIGGER t3_audita_status
AFTER UPDATE OF status ON pedido
FOR EACH ROW
WHEN (OLD.status IS DISTINCT FROM NEW.status)
EXECUTE FUNCTION trg_audita_status();

-- DEMONSTRAÇÕES (funções, procedure e triggers)
SELECT fn_total_vendas_categoria(1) AS receita_eletronicos;
SELECT fn_alerta_reposicao(50);
SELECT fn_tamanho_rede_indicacao(1) AS rede_do_joao;

DO $$
BEGIN
    PERFORM fn_total_vendas_categoria(999);
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Erro tratado: %', SQLERRM;
END $$;

-- T1: bloqueio por estoque insuficiente
DO $$
BEGIN
    INSERT INTO item_pedido (id_pedido, id_produto, quantidade)
    VALUES (7, 8, 999);
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'T1 bloqueou: %', SQLERRM;
END $$;

-- T1 + T2: preço preenchido automaticamente e valor_total recalculado
INSERT INTO item_pedido (id_pedido, id_produto, quantidade)
VALUES (7, 6, 1);
SELECT id_pedido, valor_total FROM pedido WHERE id_pedido = 7;

-- T3: auditoria de mudança de status
UPDATE pedido SET status = 'enviado' WHERE id_pedido = 7;
SELECT * FROM auditoria_pedido;

-- Procedure (executar fora de bloco de transação)
CALL sp_realizar_pedido_pix(6, 6, 2, 12.50, 'carlos.lima@email.com');
SELECT * FROM vw_resumo_pedidos ORDER BY id_pedido DESC LIMIT 3;
