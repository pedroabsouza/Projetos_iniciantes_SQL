/* =====================================================================
   SQL-08 - Lab SQL - 2  |  Análise de vendas com JOIN
   ---------------------------------------------------------------------
   Como usar:
   1) Execute a PARTE 0 (preparação) no MySQL Command Line Client para
      criar o banco, as 3 tabelas e os dados.
   2) Complete as lacunas (___) de cada tarefa, uma de cada vez, e
      execute a consulta para conferir o resultado esperado do guia.
   3) Quando todas as lacunas estiverem preenchidas, o arquivo inteiro
      pode ser executado com:  source <caminho>\SQL-08_Lab_SQL_2_Arquivo_Unico_PT.sql
      (atenção: enquanto houver lacunas, o MySQL acusará erro de sintaxe).
   ===================================================================== */


/* =====================================================================
   PARTE 0 - PREPARAÇÃO (não precisa completar nada aqui)
   ===================================================================== */

CREATE DATABASE IF NOT EXISTS vendas_lab2_db;
USE vendas_lab2_db;

-- Remove as tabelas antigas (pedidos primeiro, por causa das chaves estrangeiras)
DROP TABLE IF EXISTS pedidos;
DROP TABLE IF EXISTS clientes;
DROP TABLE IF EXISTS produtos;

-- Cria a tabela de produtos
CREATE TABLE produtos (
    id_produto    INT PRIMARY KEY,        -- identificador único do produto
    nome_produto  VARCHAR(100),           -- nome do produto
    preco         DECIMAL(10, 2)          -- preço unitário do produto
);

-- Insere os dados na tabela de produtos
INSERT INTO produtos (id_produto, nome_produto, preco)
VALUES
(1001, 'Produto A', 20.00),
(1002, 'Produto B', 30.00),
(1003, 'Produto C', 40.00),
(1004, 'Produto D', 50.00);

-- Cria a tabela de clientes
CREATE TABLE clientes (
    id_cliente    INT PRIMARY KEY,        -- identificador único do cliente
    nome_cliente  VARCHAR(100)            -- nome completo do cliente
);

-- Insere os dados na tabela de clientes
INSERT INTO clientes (id_cliente, nome_cliente)
VALUES
(101, 'John Doe'),
(102, 'Jane Smith'),
(103, 'Bob Johnson'),
(104, 'Alice Brown'),
(105, 'Mary Davis');

-- Cria a tabela de pedidos
CREATE TABLE pedidos (
    id_pedido    INT PRIMARY KEY,         -- identificador único do pedido
    data_pedido  DATE,                    -- data em que o pedido foi feito (AAAA-MM-DD)
    id_cliente   INT,                     -- cliente que fez o pedido (chave estrangeira)
    id_produto   INT,                     -- produto comprado (chave estrangeira)
    quantidade   INT,                     -- quantidade de unidades compradas
    total        DECIMAL(10, 2),          -- valor total do pedido
    FOREIGN KEY (id_cliente) REFERENCES clientes(id_cliente),
    FOREIGN KEY (id_produto) REFERENCES produtos(id_produto)
);

-- Insere os dados na tabela de pedidos
INSERT INTO pedidos (id_pedido, data_pedido, id_cliente, id_produto, quantidade, total)
VALUES
(1, '2023-12-01', 101, 1001, 10, 200.00),
(2, '2023-12-02', 102, 1002,  5, 150.00),
(3, '2023-12-03', 103, 1001,  3,  60.00),
(4, '2023-12-03', 104, 1003,  8, 240.00),
(5, '2023-12-05', 101, 1001, 15, 300.00),
(6, '2023-12-06', 102, 1004,  7, 350.00),
(7, '2023-12-07', 103, 1002,  6, 180.00),
(8, '2023-12-08', 104, 1003, 10, 400.00),
(9, '2023-12-09', 105, 1001, 12, 240.00);

-- Conferir se os dados foram carregados (opcional)
SELECT * FROM produtos;
SELECT * FROM clientes;
SELECT * FROM pedidos;


/* =====================================================================
   PARTE 1 - TAREFAS (complete as lacunas ___ em cada consulta)
   ===================================================================== */

-- ---------------------------------------------------------------------
-- Tarefa 1
-- Qual é o valor total das vendas para cada cliente?
-- ---------------------------------------------------------------------
SELECT c.nome_cliente, SUM(p.total) AS total_vendas
FROM pedidos AS p
INNER JOIN clientes AS c
	ON c.id_cliente = p.id_cliente
GROUP BY c.nome_cliente;


-- ---------------------------------------------------------------------
-- Tarefa 2
-- Qual produto tem a maior quantidade de vendas?
-- ---------------------------------------------------------------------
SELECT pr.nome_produto, SUM(p.quantidade) AS quantidade_total
FROM pedidos AS p
INNER JOIN produtos AS pr
	ON pr.id_produto = p.id_produto
GROUP BY pr.nome_produto
ORDER BY pr.nome_produto ASC
LIMIT 1;


-- ---------------------------------------------------------------------
-- Tarefa 3
-- Qual é a receita total gerada por cada produto?
-- ---------------------------------------------------------------------
SELECT pr.nome_produto, SUM(p.total) AS receita_total
FROM pedidos AS p
INNER JOIN produtos AS pr 
	ON pr.id_produto = p.id_produto
GROUP BY pr.nome_produto;


-- ---------------------------------------------------------------------
-- Tarefa 4
-- Quantos pedidos foram feitos em cada data?
-- ---------------------------------------------------------------------
SELECT data_pedido, COUNT(id_pedido) AS total_pedidos
FROM pedidos
GROUP BY data_pedido;


-- ---------------------------------------------------------------------
-- Tarefa 5
-- Quais são os três principais clientes em termos de valor total de
-- vendas?
-- ---------------------------------------------------------------------
SELECT c.nome_cliente, SUM(p.total) AS total_vendas
FROM pedidos AS p
INNER JOIN clientes AS c
	ON p.id_cliente = c.id_cliente
GROUP BY c.nome_cliente
ORDER BY total_vendas DESC
LIMIT 3;
