
USE db_vendas;

-- ============================================================
-- ARQUIVO: 05_subqueries_ctes_and_advanced_analysis.sql
-- TEMA: Subqueries, CTEs e consultas avançadas
-- DESCRIÇÃO:
-- Consultas que utilizam subconsultas, operadores de existência,
-- CTEs, funções de janela e UNION para realizar análises de vendas.
--
-- CONCEITOS:
-- Subqueries, subqueries escalares, IN, EXISTS, DISTINCT,
-- JOIN, GROUP BY, HAVING, CTE, ROW_NUMBER, UNION, CASE
--
-- BANCO DE DADOS: db_vendas
-- ============================================================


-- ============================================================
-- 01. CÁLCULO DA MÉDIA GERAL DE VENDAS
-- ============================================================
-- AVG calcula a média de uma coluna numérica.

-- Essa média será utilizada como referência em consultas posteriores.
-- ============================================================

SELECT
    ROUND(AVG(valor_total), 2) AS media_valor_total
FROM fato_vendas;


-- ============================================================
-- 02. FILTRANDO VENDAS ACIMA DA MÉDIA (VALOR FIXO)
-- ============================================================
-- Retorna vendas cujo valor total é maior que 768.52.
--
-- O valor foi utilizado como referência fixa para filtrar
-- registros com valores acima da média observada.
--
-- LIMIT restringe a saída aos primeiros 10 registros.
-- ============================================================

SELECT
    id_venda,
    valor_total
FROM fato_vendas
WHERE valor_total > 768.52
LIMIT 10;


-- ============================================================
-- 03. FILTRANDO VENDAS ACIMA DA MÉDIA (SUBQUERY)
-- ============================================================
-- A subquery calcula a média geral das vendas.
--
-- A consulta externa utiliza o resultado da subquery
-- como critério de comparação no WHERE.
--
-- Dessa forma, o filtro é dinâmico e não depende
-- de um valor de média inserido manualmente.
-- ============================================================

SELECT
    id_venda,
    valor_total
FROM fato_vendas
WHERE valor_total > (
    SELECT AVG(valor_total)
    FROM fato_vendas
)
LIMIT 10;


-- ============================================================
-- 04. CLIENTES QUE COMPRARAM PRODUTOS COM PREÇO UNITÁRIO > 5000
-- ============================================================
-- A subquery retorna os IDs dos clientes que realizaram vendas
-- de produtos com preço unitário superior a 5000.
--
-- IN verifica se o ID do cliente pertence à lista retornada.
-- ============================================================

SELECT
    id_cliente,
    nome
FROM dim_cliente
WHERE id_cliente IN (
    SELECT DISTINCT id_cliente
    FROM fato_vendas
    WHERE preco_unitario > 5000
)
ORDER BY id_cliente;


-- ============================================================
-- 05. CLIENTES COM PEDIDOS DEVOLVIDOS (EXISTS)
-- ============================================================
-- EXISTS verifica se a subquery retorna pelo menos um registro.
--
-- A subquery é correlacionada com a consulta externa:
-- f.id_cliente = c.id_cliente
--
-- Para cada cliente, verifica se existe pelo menos uma venda
-- com status 'Devolvido'.
--
-- SELECT 1 é utilizado porque o EXISTS verifica a existência
-- de registros, não os valores retornados pela subquery.
-- ============================================================

SELECT
    c.id_cliente,
    c.nome
FROM dim_cliente AS c
WHERE EXISTS (
    SELECT 1
    FROM fato_vendas AS f
    WHERE f.id_cliente = c.id_cliente
      AND f.status_pedido = 'Devolvido'
)
LIMIT 10;


-- ============================================================
-- 06. CLIENTES QUE GASTARAM MAIS DO QUE O CLIENTE 1
-- ============================================================
-- A subquery calcula o total gasto pelo cliente de ID 1.
--
-- A consulta externa calcula o gasto total de cada cliente
-- e retorna somente aqueles cujo total supera o valor
-- de referência.
--
-- WHERE exclui registros sem ID de cliente.
-- GROUP BY agrega os gastos por cliente.
-- HAVING filtra os grupos com base no resultado da soma.
-- ============================================================

SELECT
    id_cliente,
    SUM(valor_total) AS gasto_total
FROM fato_vendas
WHERE id_cliente IS NOT NULL
GROUP BY id_cliente
HAVING SUM(valor_total) > (
    SELECT SUM(valor_total)
    FROM fato_vendas
    WHERE id_cliente = 1
)
ORDER BY gasto_total DESC
LIMIT 5;


-- ============================================================
-- 07. RANKING DE LOJAS POR RECEITA UTILIZANDO CTE
-- ============================================================
-- CTE (Common Table Expression) permite criar conjuntos
-- de resultados temporários nomeados dentro de uma consulta.
--
-- Neste exemplo, duas CTEs são utilizadas:
--
-- receita_loja:
-- Calcula a receita total de cada loja.
--
-- ranqueado:
-- Utiliza ROW_NUMBER para criar dois rankings:
--   pos_maior -> ordem decrescente de receita
--   pos_menor -> ordem crescente de receita
--
-- A consulta final retorna as cinco maiores e as cinco menores
-- receitas, identificando cada grupo por meio de CASE.
--
-- ROW_NUMBER atribui uma posição sequencial a cada registro.
-- ============================================================

WITH receita_loja AS (
    SELECT id_loja, SUM(valor_total) AS receita
    FROM fato_vendas
    GROUP BY id_loja
),

ranqueado AS (
    SELECT id_loja, receita,
        ROW_NUMBER() OVER (ORDER BY receita DESC) AS pos_maior,
        ROW_NUMBER() OVER (order by receita ASC) AS pos_menor
    FROM receita_loja
)

SELECT id_loja, receita,
    CASE
        WHEN pos_maior <= 5 AND pos_menor > 5
            THEN 'Top 5 maiores'
        WHEN pos_menor <= 5 AND pos_maior > 5
            THEN 'Top 5 menores'
        ELSE 'Top 5 maiores e menores'
    END AS ranking
FROM ranqueado
WHERE pos_maior <= 5
   OR pos_menor <= 5
ORDER BY receita DESC;

-- ============================================================
-- 08. RANKING DAS 5 MAIORES E 5 MENORES LOJAS (UNION)
-- ============================================================
-- UNION combina os resultados de duas consultas.
--
-- Primeira consulta:
-- Retorna as cinco lojas com maior receita.
--
-- Segunda consulta:
-- Retorna as cinco lojas com menor receita.
--
-- Ambas as consultas possuem a mesma quantidade de colunas
-- e tipos compatíveis.
--
-- A coluna ranking identifica a origem de cada resultado.
-- UNION combina os conjuntos e elimina linhas duplicadas.
--
-- ORDER BY ranking, receita DESC organiza os resultados
-- por categoria de ranking e receita.
-- ============================================================

(
    SELECT l.id_loja, l.nome_loja, SUM(f.valor_total) AS receita, 'Top 5 maiores' AS ranking
    FROM fato_vendas AS f
    JOIN dim_loja AS l
        ON l.id_loja = f.id_loja
    GROUP BY l.id_loja, l.nome_loja
    ORDER BY receita DESC
    LIMIT 5
)

UNION

(
    SELECT l.id_loja, l.nome_loja, SUM(f.valor_total) AS receita, 'Top 5 menores' AS ranking
    FROM fato_vendas AS f
    JOIN dim_loja AS l
        ON l.id_loja = f.id_loja
    GROUP BY l.id_loja, l.nome_loja
    ORDER BY receita ASC
    LIMIT 5
)

ORDER BY ranking, receita DESC;


USE db_vendas;

-- ============================================================
-- TEMA: Condicionais e classificação de dados
-- DESCRIÇÃO:
-- Consultas que utilizam estruturas condicionais para classificar
-- vendas, criar categorias, tratar valores nulos e personalizar
-- a ordenação de resultados.
--
-- CONCEITOS:
-- CASE, CASE WHEN, IF, IFNULL, condições AND, ELSE,
-- CASE aninhado, classificação de dados, ordenação condicional
--
-- BANCO DE DADOS: db_vendas

-- ============================================================

-- 01. CLASSIFICAÇÃO DE VENDAS POR FAIXA DE VALOR (CASE)
-- ============================================================
-- CASE WHEN permite criar classificações com base em condições.

-- As condições são avaliadas sequencialmente. Quando uma condição
-- é satisfeita, sua classificação é retornada.
-- ============================================================

SELECT
    id_venda,
    valor_total,
    CASE
        WHEN valor_total >= 1000 THEN 'Alto'
        WHEN valor_total >= 200 THEN 'Médio'
        ELSE 'Baixo'
    END AS faixa_valor
FROM fato_vendas
LIMIT 10;


-- ============================================================
-- 02. CLASSIFICAÇÃO DE DEVOLUÇÕES POR VALOR
-- ============================================================
-- Combina condições utilizando AND.

-- A primeira condição identifica devoluções de maior valor.
-- A segunda captura as demais devoluções.
-- ============================================================

SELECT
    id_venda,
    valor_total,
    CASE
        WHEN status_pedido = 'Devolvido' AND valor_total >= 1000
            THEN 'Devolução Grande'
        WHEN status_pedido = 'Devolvido'
            THEN 'Devolução'
        ELSE 'Venda Mantida'
    END AS faixa_valor
FROM fato_vendas
LIMIT 10;


-- ============================================================
-- 03. CLASSIFICAÇÃO DE LOJAS POR TIPO DE CANAL
-- ============================================================
-- Classifica os canais de venda em duas categorias:

-- Utiliza CASE WHEN com uma condição IN para verificar
-- se o canal pertence a uma LISTA de valores.
-- ============================================================

SELECT
    nome_loja,
    canal,
    CASE
        WHEN canal IN ('Online', 'App') THEN 'Digital'
        ELSE 'Presencial'
    END AS tipo_venda
FROM dim_loja;


-- ============================================================
-- 04. CLASSIFICAÇÃO DE VENDAS UTILIZANDO IF
-- ============================================================
-- IF funciona como uma estrutura condicional simplificada.
--
-- Sintaxe:
-- IF(condição, valor_se_verdadeiro, valor_se_falso)
-- ============================================================

SELECT
    id_venda,
    valor_total,
    IF(valor_total >= 1000, 'Alto', 'Normal') AS faixa_valor
FROM fato_vendas
LIMIT 10;


-- ============================================================
-- 05. TRATAMENTO DE VALORES NULOS COM IFNULL
-- ============================================================
-- IFNULL retorna o segundo argumento caso o primeiro seja NULL.
--
-- Aqui, os identificadores de clientes ausentes são
-- substituídos por zero.
--
-- ORDER BY id_cliente ordena os registros considerando
-- os identificadores dos clientes.
-- ============================================================

SELECT
    id_venda,
    IFNULL(id_cliente, 0) AS id_cliente_ou_zero
FROM fato_vendas
ORDER BY id_cliente
LIMIT 10;


-- ============================================================
-- 06. CLASSIFICAÇÃO UTILIZANDO CASE ANINHADO
-- ============================================================
-- Um CASE pode ser utilizado dentro de outro CASE.

-- O CASE interno classifica o valor somente quando o pedido
-- atende à condição do CASE externo.
-- ============================================================

SELECT
    id_venda,
    status_pedido,
    valor_total,
    CASE
        WHEN status_pedido = 'Entregue' THEN
            CASE
                WHEN valor_total >= 1000
                    THEN 'Entregue - alto valor'
                ELSE 'Entregue - valor normal'
            END
        ELSE 'Devolvido'
    END AS classificacao
FROM fato_vendas
LIMIT 10;


-- ============================================================
-- 07. ORDENAÇÃO PERSONALIZADA UTILIZANDO CASE
-- ============================================================
-- CASE também pode ser utilizado dentro de ORDER BY
-- para definir uma ordem específica para os registros.

-- Dentro de cada grupo, as lojas são ordenadas alfabeticamente.
-- ============================================================

SELECT
    nome_loja,
    canal
FROM dim_loja
ORDER BY
    CASE canal
        WHEN 'Online' THEN 1
        WHEN 'App' THEN 2
        ELSE 3
    END,
    nome_loja
LIMIT 6;

-- ============================================================
-- ARQUIVO: joins_aggregations_and_sales_analysis.sql
-- TEMA: JOINs, agregações e análise de vendas
-- DESCRIÇÃO:
-- Consultas que combinam tabelas relacionais para analisar vendas,
-- clientes, produtos, lojas, canais e regiões.
--
-- CONCEITOS:
-- COALESCE, IFNULL, INNER JOIN, SUM, COUNT, COUNT DISTINCT,
-- AVG, ROUND, GROUP BY, HAVING, ORDER BY, LIMIT
--
-- BANCO DE DADOS: db_vendas
-- ============================================================

USE db_vendas;

-- ============================================================
-- 01. TRATAMENTO DE VALORES NULOS COM COALESCE
-- ============================================================
-- COALESCE retorna o primeiro valor não nulo entre os argumentos.
-- Aqui, caso o nome do cliente seja NULL, será exibida uma
-- mensagem alternativa.
--
-- O LEFT JOIN permite manter as vendas mesmo quando não há
-- correspondência na tabela de clientes.
-- ============================================================

SELECT
    f.id_venda,
    COALESCE(c.nome, 'Cliente não identificado') AS cliente
FROM fato_vendas AS f
LEFT JOIN dim_cliente AS c
    ON f.id_cliente = c.id_cliente
WHERE f.id_cliente IS NULL;


-- ============================================================
-- 02. TRATAMENTO DE VALORES NULOS COM IFNULL
-- ============================================================
-- IFNULL retorna o segundo argumento caso o primeiro seja NULL.
-- É uma alternativa ao COALESCE para tratar dois valores.
--
-- Neste exemplo, o nome do cliente será substituído por uma
-- mensagem caso não exista um valor disponível.
-- ============================================================

SELECT
    f.id_venda,
    IFNULL(c.nome, 'Cliente não identificado') AS cliente
FROM fato_vendas AS f
LEFT JOIN dim_cliente AS c
    ON f.id_cliente = c.id_cliente
WHERE f.id_cliente IS NULL;


-- ============================================================
-- 03. CONSULTA DE VENDAS COM INFORMAÇÕES RELACIONADAS
-- ============================================================
-- Combina a tabela de vendas com as dimensões de loja,
-- cliente e produto.
--
-- INNER JOIN retorna somente registros que possuem
-- correspondências em todas as tabelas relacionadas.
-- ============================================================

SELECT
    f.id_venda,
    f.valor_total,
    l.nome_loja,
    c.nome,
    p.nome_produto
FROM fato_vendas AS f
INNER JOIN dim_loja AS l
    ON f.id_loja = l.id_loja
INNER JOIN dim_cliente AS c
    ON f.id_cliente = c.id_cliente
INNER JOIN dim_produto AS p
    ON f.id_produto = p.id_produto;


-- ============================================================
-- 04. RECEITA TOTAL POR CANAL DE VENDA
-- ============================================================
-- Agrupa as vendas de acordo com o canal da loja e calcula
-- a receita total de cada grupo.
--
-- SUM calcula a soma dos valores das vendas.
-- GROUP BY cria um grupo para cada canal.
-- ============================================================

SELECT
    l.canal,
    SUM(f.valor_total) AS receita
FROM fato_vendas AS f
INNER JOIN dim_loja AS l
    ON f.id_loja = l.id_loja
GROUP BY l.canal;


-- ============================================================
-- 05. INDICADORES DE VENDAS POR CANAL
-- ============================================================
-- Calcula três indicadores para cada canal:
--
-- COUNT(*)                  -> quantidade de vendas
-- SUM(valor_total)          -> receita total
-- AVG(valor_total)          -> ticket médio
--
-- ROUND limita o ticket médio a duas casas decimais.
-- ============================================================

SELECT
    l.canal,
    COUNT(*) AS qtd_vendas,
    SUM(f.valor_total) AS receita,
    ROUND(AVG(f.valor_total), 2) AS ticket_medio
FROM fato_vendas AS f
INNER JOIN dim_loja AS l
    ON f.id_loja = l.id_loja
GROUP BY l.canal;


-- ============================================================
-- 06. INDICADORES DE VENDAS POR REGIÃO
-- ============================================================
-- Analisa o desempenho das regiões considerando:
-- quantidade de vendas, receita total e ticket médio.
--
-- ORDER BY receita DESC ordena os resultados da maior
-- para a menor receita.
-- ============================================================

SELECT
    l.regiao,
    COUNT(*) AS qtd_vendas,
    SUM(f.valor_total) AS receita,
    ROUND(AVG(f.valor_total), 2) AS ticket_medio
FROM fato_vendas AS f
INNER JOIN dim_loja AS l
    ON f.id_loja = l.id_loja
GROUP BY l.regiao
ORDER BY receita DESC;


-- ============================================================
-- 07. ANÁLISE DE VENDAS POR SUBCATEGORIA DE PRODUTO
-- ============================================================
-- Agrupa os produtos por subcategoria e calcula:
--
-- SUM(quantidade)           -> total de unidades vendidas
-- COUNT(DISTINCT ...)      -> quantidade de produtos diferentes
--
-- DISTINCT evita contar o mesmo produto mais de uma vez
-- dentro do grupo.
-- ============================================================

SELECT
    p.subcategoria,
    SUM(f.quantidade) AS unidades_vendidas,
    COUNT(DISTINCT p.id_produto) AS produtos_diferentes
FROM fato_vendas AS f
INNER JOIN dim_produto AS p
    ON f.id_produto = p.id_produto
GROUP BY p.subcategoria;


-- ============================================================
-- 08. TOP 5 PRODUTOS MAIS VENDIDOS
-- ============================================================
-- Agrupa as vendas por produto e soma as quantidades
-- vendidas de cada um.
--
-- ORDER BY unidades DESC ordena do maior volume de vendas
-- para o menor.
-- LIMIT 5 retorna apenas os cinco primeiros resultados.
-- ============================================================

SELECT
    p.nome_produto,
    SUM(f.quantidade) AS unidades
FROM fato_vendas AS f
INNER JOIN dim_produto AS p
    ON f.id_produto = p.id_produto
GROUP BY p.id_produto, p.nome_produto
ORDER BY unidades DESC
LIMIT 5;


-- ============================================================
-- 09. TOP 5 CLIENTES POR VALOR TOTAL GASTO
-- ============================================================
-- Calcula quanto cada cliente gastou no total.
--
-- GROUP BY identifica cada cliente.
-- SUM calcula o total gasto em suas compras.
-- ORDER BY DESC ordena os clientes por gasto total.
-- LIMIT 5 retorna os cinco clientes que mais gastaram.
-- ============================================================

SELECT
    c.nome,
    SUM(f.valor_total) AS gasto_total
FROM fato_vendas AS f
INNER JOIN dim_cliente AS c
    ON f.id_cliente = c.id_cliente
GROUP BY c.id_cliente, c.nome
ORDER BY gasto_total DESC
LIMIT 5;


-- ============================================================
-- 10. CLIENTES COM MAIS DE 40 COMPRAS
-- ============================================================
-- Conta a quantidade de compras realizadas por cliente.
--
-- HAVING filtra os grupos após a agregação, retornando
-- somente clientes com mais de 40 compras.
--
-- Diferentemente de WHERE, HAVING permite filtrar resultados
-- de funções de agregação, como COUNT.
-- ============================================================

SELECT
    c.nome,
    COUNT(*) AS compras
FROM fato_vendas AS f
INNER JOIN dim_cliente AS c
    ON f.id_cliente = c.id_cliente
GROUP BY c.id_cliente, c.nome
HAVING COUNT(*) > 40
ORDER BY compras DESC;

-- ============================================================
-- 12. RECEITA TOTAL POR ANO
-- ============================================================
-- Relaciona a tabela de vendas à dimensão de calendário
-- para identificar o ano de cada venda.
--
-- SUM calcula a receita anual.
-- GROUP BY cria um grupo para cada ano.
-- ORDER BY organiza os anos em ordem crescente.
-- ============================================================

SELECT
    d.ano,
    SUM(f.valor_total) AS receita
FROM fato_vendas AS f
INNER JOIN dim_calendario AS d
    ON f.id_data = d.id_data
GROUP BY d.ano
ORDER BY d.ano;


-- ============================================================
-- 13. RECEITA POR REGIÃO E CANAL
-- ============================================================
-- Analisa a receita considerando simultaneamente duas dimensões:
-- região e canal de venda.
--
-- GROUP BY l.regiao, l.canal cria grupos para cada combinação
-- entre região e canal.
--
-- ORDER BY l.regiao organiza os resultados por região e,
-- dentro de cada região, pela receita em ordem decrescente.
-- ============================================================

SELECT
    l.regiao,
    l.canal,
    SUM(f.valor_total) AS receita
FROM fato_vendas AS f
INNER JOIN dim_loja AS l
    ON f.id_loja = l.id_loja
GROUP BY l.regiao, l.canal
ORDER BY l.regiao, receita DESC;

/*
===============================================================================
ARQUIVO: 02_joins_and_table_relationships.sql
TEMA: Relacionamentos entre tabelas e operações de JOIN
DESCRIÇÃO:
    Conjunto de consultas SQL para explorar relacionamentos entre tabelas
    do banco de dados db_vendas, utilizando diferentes tipos de JOIN para
    combinar registros, consultar informações relacionadas e identificar
    registros sem correspondência.

CONCEITOS PRATICADOS:
    - DESCRIBE
    - INNER,LEFT e RIGHT JOIN
    - FULL JOIN (simulação utilizando LEFT JOIN, RIGHT JOIN e UNION): MySQL Não possui Full Join nativo
    - Aliases de tabelas
    - Condições para o JOIN (ON)
    - Filtragem de registros relacionados (WHERE)
    - UNION

BANCO DE DADOS: db_vendas
===============================================================================
*/

USE db_vendas;


/* =============================================================================
   01. ESTRUTURA DA TABELA DE VENDAS
   -----------------------------------------------------------------------------
   Objetivo:
       Inspecionar a estrutura da tabela fato_vendas, identificando suas
       colunas, tipos de dados, chaves e demais características.

   Conceito:
       - DESCRIBE

   Essa consulta auxilia na compreensão da estrutura da tabela e na identificação
   de possíveis chaves utilizadas nos relacionamentos com outras tabelas.
============================================================================= */

DESCRIBE fato_vendas;


/* =============================================================================
   02. INNER JOIN — VENDAS E LOJAS
   -----------------------------------------------------------------------------
   Objetivo:
       Recuperar o id e o valor de cada venda, junto do nome da loja responsável pela venda.

   Conceitos:
       - INNER JOIN
       - ON
       - Relacionamento entre tabelas

   INNER JOIN retorna somente registros que possuem correspondência ENTRE
   as tabelas de acordo com a condição especificada em ON.

   Neste caso, o identificador da loja presente na tabela fato_vendas
   corresponde ao identificador da loja na dimensão dim_loja.
============================================================================= */

SELECT
    fato_vendas.id_venda,
    fato_vendas.valor_total,
    dim_loja.nome_loja
FROM fato_vendas
INNER JOIN dim_loja
    ON dim_loja.id_loja = fato_vendas.id_loja -- Chave primária da dim_loja, que é tratata como chave estrangeira na fato_vendas
LIMIT 10;


/* =============================================================================
   03. INNER JOIN — RETORNO DE TODAS AS COLUNAS
   -----------------------------------------------------------------------------
   Objetivo:
       Explorar os registros de vendas associados às lojas, retornando TODAS
       as colunas das duas tabelas relacionadas.

   Conceitos:
       - INNER JOIN
       - SELECT *

   Esta abordagem é útil para explorar dados e conhecer a estrutura dos
   registros relacionados, embora em consultas analíticas seja geralmente
   preferível selecionar explicitamente as colunas necessárias.
============================================================================= */

SELECT *
FROM fato_vendas
INNER JOIN dim_loja
    ON dim_loja.id_loja = fato_vendas.id_loja
LIMIT 10;


/* =============================================================================
   04. INNER JOIN — UTILIZAÇÃO DE ALIASES
   -----------------------------------------------------------------------------
   Objetivo:
       Recuperar informações de vendas e lojas utilizando aliases (AS) para
       simplificar a escrita e a leitura da consulta.

   Conceitos:
       - INNER JOIN
       - Aliases de tabelas (Apelidos para as tabelas)
       - ON

   Os aliases f e l representam, respectivamente, fato_vendas e dim_loja.
   Eles permitem referenciar as tabelas de maneira mais concisa
============================================================================= */

SELECT
    f.id_venda,
    f.valor_total,
    l.nome_loja
FROM fato_vendas AS f
INNER JOIN dim_loja AS l
    ON l.id_loja = f.id_loja
LIMIT 10;


/* =============================================================================
   05. INNER JOIN — VENDAS E CLIENTES
   -----------------------------------------------------------------------------
   Objetivo:
       Recuperar os identificadores e valores das vendas juntamente com
       os nomes dos clientes que realizaram essas compras.

   Conceitos:
       - INNER JOIN
       - Aliases de tabelas
       - Relacionamento entre vendas e clientes

   A condição de junção relaciona o identificador do cliente presente na
   tabela fato_vendas ao identificador correspondente na dim_cliente.

   Somente vendas que possuem um cliente correspondente são retornadas.
============================================================================= */

SELECT
    f.id_venda,
    f.valor_total,
    c.nome
FROM fato_vendas AS f
INNER JOIN dim_cliente AS c
    ON c.id_cliente = f.id_cliente
LIMIT 10;


/* =============================================================================
   06. INNER JOIN — VENDAS REALIZADAS PELO CANAL ONLINE
   -----------------------------------------------------------------------------
   Objetivo:
       Recuperar vendas realizadas por lojas cujo canal de operação é Online,
       exibindo o id da venda, seu valor e o nome da loja.

   Conceitos:
       - INNER JOIN
       - WHERE
       - Aliases de tabelas

   A junção permite acessar o atributo canal da tabela dim_loja, enquanto
   WHERE filtra somente os registros associados ao canal Online.

   A filtragem é aplicada após o relacionamento entre as tabelas.
============================================================================= */

SELECT
    f.id_venda,
    f.valor_total,
    l.nome_loja
FROM fato_vendas AS f
INNER JOIN dim_loja AS l
    ON l.id_loja = f.id_loja
WHERE l.canal = 'Online'
LIMIT 10;


/* =============================================================================
   07. LEFT JOIN — VENDAS SEM CLIENTE CORRESPONDENTE
   -----------------------------------------------------------------------------
   Objetivo:
       Identificar vendas que não possuem um cliente correspondente
       na tabela dim_cliente.

   Conceitos:
       - LEFT JOIN
       - IS NULL
       - Identificação de registros sem correspondência

   LEFT JOIN retorna todos os registros da tabela à esquerda (fato_vendas)
   e os registros correspondentes da tabela à direita (dim_cliente).

   Quando não existe correspondência, as colunas da tabela à direita
   retornam NULL.
   
   É útil para quando quero TODOS os registros de uma tabela, relacionados e não relacionados
============================================================================= */

SELECT
    f.id_venda,
    f.valor_total,
    c.nome
FROM fato_vendas AS f
LEFT JOIN dim_cliente AS c
    ON f.id_cliente = c.id_cliente
WHERE c.id_cliente IS NULL;


/* =============================================================================
   08. RIGHT JOIN — VENDAS E CLIENTES
   -----------------------------------------------------------------------------
   Objetivo:
       Retornar todos os clientes cadastrados, incluindo aqueles que não
       possuem vendas, e apresentar as vendas correspondentes quando existirem.

   Conceitos:
       - RIGHT JOIN
       - Relacionamento entre tabelas

   RIGHT JOIN preserva todos os registros da tabela à direita (dim_cliente),
   trazendo os registros correspondentes de fato_vendas.

   Clientes sem vendas também são retornados. Para esses registros,
   as colunas provenientes da tabela fato_vendas apresentam NULL.

   Diferentemente da consulta anterior, esta consulta não filtra os registros
   sem correspondência: ela demonstra a preservação dos registros da tabela
   posicionada à DIREITA do JOIN.
============================================================================= */

SELECT
    f.id_venda,
    f.valor_total,
    c.nome
FROM fato_vendas AS f
RIGHT JOIN dim_cliente AS c
    ON f.id_cliente = c.id_cliente;


/* =============================================================================
   09. FULL JOIN — COMBINAÇÃO DE VENDAS E CLIENTES
   -----------------------------------------------------------------------------
   Objetivo:
       Combinar os registros de vendas e clientes, preservando tanto as vendas
       quanto os clientes, mesmo quando não existe correspondência entre eles.

   Conceitos:
       - LEFT JOIN
       - RIGHT JOIN
       - UNION
       - Simulação de FULL OUTER JOIN

   MySQL não oferece suporte nativo ao FULL JOIN.

   A primeira consulta LEFT JOIN retorna todas as vendas e seus clientes
   correspondentes, quando existentes.

   A segunda consulta RIGHT JOIN retorna todos os clientes e suas vendas
   correspondentes, quando existentes.

   UNION combina os resultados e elimina linhas duplicadas, simulando
   o comportamento de um FULL JOIN para os dados selecionados.
============================================================================= */

SELECT
    f.id_venda,
    f.valor_total,
    c.nome
FROM fato_vendas AS f
LEFT JOIN dim_cliente AS c
    ON f.id_cliente = c.id_cliente

UNION

SELECT
    f.id_venda,
    f.valor_total,
    c.nome
FROM fato_vendas AS f
RIGHT JOIN dim_cliente AS c
    ON f.id_cliente = c.id_cliente;


/* =============================================================================
   10. FULL JOIN — IDENTIFICAÇÃO DE REGISTROS SEM CORRESPONDÊNCIA
   -----------------------------------------------------------------------------
   Objetivo:
       Identificar tanto as vendas sem clientes correspondentes quanto os
       clientes que não possuem vendas.

   Conceitos:
       - LEFT JOIN
       - RIGHT JOIN
       - IS NULL
       - UNION

   Primeiro bloco:
       Identifica vendas que não possuem correspondência na dim_cliente.

   Segundo bloco:
       Identifica clientes que não possuem correspondência na fato_vendas.

   UNION combina os dois conjuntos de registros, permitindo visualizar
   inconsistências ou registros sem relacionamento entre as tabelas.

   Esta consulta não retorna todos os registros relacionados entre vendas
   e clientes. Ela retorna especificamente os registros sem correspondência
   de ambos os lados, funcionando como uma análise de integridade referencial
   e identificação de dados não relacionados.
============================================================================= */

SELECT
    f.id_venda,
    f.valor_total,
    c.nome
FROM fato_vendas AS f
LEFT JOIN dim_cliente AS c
    ON f.id_cliente = c.id_cliente
WHERE c.id_cliente IS NULL

UNION

SELECT
    f.id_venda,
    f.valor_total,
    c.nome
FROM fato_vendas AS f
RIGHT JOIN dim_cliente AS c
    ON f.id_cliente = c.id_cliente
WHERE f.id_venda IS NULL;

USE db_vendas;

-- ROUND ARREDONDA PARA UMA QUANTIDADE DE CASAS NUMÉRICAS. AVG CALCULA A MÉDIA
SELECT ROUND(AVG(valor_total), 2) AS ticket_medio 
FROM fato_vendas; 

SELECT MAX(valor_total) AS maior_venda, MIN(valor_total) AS menor_venda 
FROM fato_vendas; 

-- DISTINCT SELECIONA APENAS UM DE CADA VALOR, SEM CONTAR REPETIDOS
SELECT COUNT(DISTINCT( id_cliente)) AS clientes_que_compraram 
FROM fato_vendas;

SELECT estado, COUNT(*) AS quantidade_clientes
FROM dim_cliente
GROUP BY estado
ORDER BY quantidade_clientes;

SELECT id_loja, SUM(valor_total) AS receita
FROM fato_vendas
GROUP BY id_loja
ORDER BY receita DESC
LIMIT 5;

-- PARA SE CRIAR UMA CONDIÇÃO PODEMOS USAR WHERE OU HAVING - WHERE É SEMPRE EXECUTADO ANTES, ENQUANTO O HAVING CRIA UMA CONDIÇÃO DENTRO DO GROUP BY 
SELECT estado, COUNT(*) AS quantidade_clientes 
FROM dim_cliente
WHERE genero = 'Feminino'
GROUP BY estado
HAVING COUNT(*) > 15;

SELECT id_loja,
CONCAT('R$', FORMAT(SUM(valor_total), 2, 'pt_BR')) AS receita
FROM fato_vendas
GROUP BY id_loja
HAVING SUM(valor_total) > 300000; 

SELECT id_produto, DATE_FORMAT(data_venda, '%d/%m/%Y') AS data_venda
FROM fato_vendas
LIMIT 5;

/* =====================================================================
   SQL-05 - Lab SQL - 1  |  GenSocial
   Arquivo único (substitui table_creation.sql e 1.sql a 8.sql)
   ---------------------------------------------------------------------
   Como usar:
   1) Execute a PARTE 0 (preparação) no MySQL Command Line Client para
      criar o banco, a tabela e os dados.
   2) Complete as lacunas (___) de cada tarefa, uma de cada vez, e
      execute a consulta para conferir o resultado esperado do guia.
   3) Quando todas as lacunas estiverem preenchidas, o arquivo inteiro
      pode ser executado com:  source <caminho>\SQL-05_Lab_SQL_1_Arquivo_Unico_PT.sql
      (atenção: enquanto houver lacunas, o MySQL acusará erro de sintaxe).
   ===================================================================== */


/* =====================================================================
   PARTE 0 - PREPARAÇÃO (não precisa completar nada aqui)
   ===================================================================== */

CREATE DATABASE IF NOT EXISTS midia_social_db;
USE midia_social_db;

-- Tabela com os dados dos usuários da GenSocial
DROP TABLE IF EXISTS dados_usuarios;

CREATE TABLE dados_usuarios (
    id_usuario     INT AUTO_INCREMENT PRIMARY KEY,  -- identificador único do usuário
    nome_conta     VARCHAR(100),                    -- nome da conta (@) na rede social
    nome_usuario   VARCHAR(100),                    -- nome completo da pessoa
    idade          INT,                             -- idade em anos
    genero         VARCHAR(10),                     -- Feminino, Masculino ou Outro
    data_ingresso  DATE,                            -- data de entrada na rede (AAAA-MM-DD)
    publicacoes    INT,                             -- quantidade de publicações feitas
    curtidas       INT,                             -- quantidade de curtidas recebidas
    seguidores     INT,                             -- quantidade de seguidores
    seguindo       INT                              -- quantidade de contas que o usuário segue
);

INSERT INTO dados_usuarios (id_usuario, nome_conta, nome_usuario, idade, genero, data_ingresso, publicacoes, curtidas, seguidores, seguindo)
VALUES
(1, 'starlight_dancer', 'Emma Johnson',  28, 'Feminino',  '2020-05-15', 120, 450, 200, 150),
(2, 'zen_master',       'Chris Roberts', 30, 'Masculino', '2019-12-20',  80, 300, 150, 180),
(3, 'neon_ninja',       'Jordan Lee',    25, 'Outro',     '2021-02-10',  95, 600, 250, 220),
(4, 'sky_wanderer',     'Alex Smith',    32, 'Masculino', '2018-11-04', 200, 900, 350, 300),
(5, 'sunset_lover',     'Taylor Brown',  27, 'Feminino',  '2017-09-01', 150, 800, 400, 380);

-- Conferir se os dados foram carregados (opcional)
SELECT * FROM dados_usuarios;


/* =====================================================================
   PARTE 1 - TAREFAS (complete as lacunas ___ em cada consulta)
   ===================================================================== */

-- ---------------------------------------------------------------------
-- Tarefa 1
-- Obter todos os nomes de contas de usuários e seu número de seguidores,
-- classificados em ordem decrescente pelo número de seguidores.
-- ---------------------------------------------------------------------
SELECT nome_conta, seguidores
FROM dados_usuarios
ORDER BY seguidores DESC;


-- ---------------------------------------------------------------------
-- Tarefa 2
-- Recuperar os nomes de contas das usuárias do gênero feminino que
-- ingressaram antes de 2020.
-- ---------------------------------------------------------------------
SELECT nome_conta
FROM dados_usuarios
WHERE genero = 'Feminino' AND data_ingresso < '2020-01-01';


-- ---------------------------------------------------------------------
-- Tarefa 3
-- Encontrar todos os usuários que tenham mais de 100 publicações e
-- menos de 500 curtidas.
-- ---------------------------------------------------------------------
SELECT nome_conta, publicacoes, curtidas
FROM dados_usuarios
WHERE publicacoes > 100 AND curtidas < 500;


-- ---------------------------------------------------------------------
-- Tarefa 4
-- Contar o número de usuários que ingressaram após 1º de janeiro de 2020.
-- ---------------------------------------------------------------------
SELECT COUNT(id_usuario) AS total_usuarios
FROM dados_usuarios
WHERE data_ingresso > '2020-01-01';


-- ---------------------------------------------------------------------
-- Tarefa 5
-- Agrupar os usuários por gênero e mostrar o número total de curtidas
-- por gênero.
-- ---------------------------------------------------------------------
SELECT genero, SUM(curtidas) AS total_curtidas
FROM dados_usuarios
GROUP BY genero;


-- ---------------------------------------------------------------------
-- Tarefa 6
-- Encontrar o número total de publicações feitas por todos os usuários
-- combinados.
-- ---------------------------------------------------------------------
SELECT SUM(publicacoes) AS total_publicacoes
FROM dados_usuarios;


-- ---------------------------------------------------------------------
-- Tarefa 7
-- Encontrar o número médio de curtidas para usuários com mais de
-- 200 seguidores.
-- ---------------------------------------------------------------------
SELECT AVG(curtidas) AS media_curtidas
FROM dados_usuarios
WHERE seguidores > 200
GROUP BY seguidores;


-- ---------------------------------------------------------------------
-- Tarefa 8
-- Obter os nomes das contas e as curtidas dos três principais usuários
-- com mais curtidas.
-- ---------------------------------------------------------------------
SELECT nome_conta, curtidas
FROM dados_usuarios
ORDER BY curtidas DESC
LIMIT 3;

USE db_vendas;

DESCRIBE dim_produto;
DESCRIBE dim_cliente;

SELECT concat('[',nome, ']') AS antes, concat('[', TRIM(nome), ']') AS depois  
FROM dim_cliente
WHERE nome <> TRIM(nome)
LIMIT 10;

SELECT nome, email, telefone, data_cadastro FROM dim_cliente; 
 
 SELECT nome_produto, LEFT(nome_produto, 8) AS codigo, right(nome_produto, 5) AS ultimos_5
FROM dim_produto LIMIT 10;


-- Descobrir qual o 1° espaço dentro de 'nome_produto'
SELECT nome_produto,
	POSITION(' ' IN nome_produto) AS posicao_espaco,
    SUBSTRING(nome_produto, 10) AS nome_sem_codigo
FROM dim_produto
LIMIT 10;

SELECT nome_produto, preco_lista FROM dim_produto ORDER BY preco_lista DESC LIMIT 10;

-- Na consulta anterior a coluna 'preco_lista' está constando como VARCHAR, pois é o modo que foi criada, não resultando o que é esperaod
-- Para convertermos apenas nesta consulta utilzamos a função CAST, trasnformando-o emn DECIMAL
SELECT nome_produto, CAST(preco_lista AS DECIMAL(10,2)) AS preco
FROM dim_produto
ORDER BY preco;

-- FUNÇÕES PARA DATA (CALENDÁRIO) 

-- Função NOW() retorna o horário atual da consulta
-- CURDATE() Retorna a data de hoje, em formato americano
-- DATEDIFF() Retorna a diferença (Em dias) entre duas datas comparadas, nesse caso a data de hoje e a data da venda
SELECT data_venda, NOW() AS agora, CURDATE() AS hoje, 
	DATEDIFF(CURDATE(), data_venda) AS dias_desde_a_venda
FROM fato_vendas
LIMIT 10;

-- YEAR() MONTH() DAY() - Funções para selecionar Ano, Mês e Dia de uma data específica
SELECT data_venda, YEAR(data_venda) AS ano, MONTH(data_venda) AS mes, DAY(data_venda) AS dia
FROM fato_vendas
LIMIT 10; 

-- DATE_FORMAT() - Formata a data para um tipo específico
SELECT data_venda, DATE_FORMAT(data_venda, '%d/%m/%y') AS data_brasileira
FROM fato_vendas
LIMIT 10;

 SELECT valor_total, FORMAT(valor_total, 2) AS valor_formatado
 FROM fato_vendas
 LIMIT 10;
 
 -- FAXINA DOS DADOS
 
 SET SQL_SAFE_UPDATES = 0;
 
 -- Criação de BACKUP para segurançalter
CREATE TABLE dim_produto_bkp AS SELECT * FROM dim_produto;
CREATE TABLE dim_cliente_bkp AS SELECT * FROM dim_cliente;

-- Formatando o campo 'nome'
UPDATE dim_cliente
SET nome = CONCAT('Cliente ', id_cliente);

-- Formatando o campo 'email'
UPDATE dim_cliente
SET email = CONCAT('cliente_', id_cliente, '@cliente.com.br');


-- Formatando o campo 'telefone'
SELECT telefone, CONCAT(SUBSTRING(telefone, 2, 2), SUBSTRING(telefone, 6, 5), RIGHT(telefone, 4)) AS como_ficara
FROM dim_cliente
WHERE telefone LIKE '(%'
LIMIT 5;


SELECT CHAR_LENGTH(telefone)
FROM dim_cliente
WHERE telefone LIKE '(%'
LIMIT 5;


UPDATE dim_cliente
SET telefone = CONCAT(SUBSTRING(telefone, 2, 2), SUBSTRING(telefone, 6, 5), RIGHT(telefone, 4))
WHERE telefone LIKE '(%';


SELECT * FROM dim_cliente LIMIT 10;

-- ALTER TABLE é um comando DDL - Modifica a estrutura da tabela
-- Nesse caso estamos mudando a estrutura da coluna para DATE, utilizamos o ALTER TBALE junto do MODIFY para mudar o tipo de dado 
-- Além do MODIFY, temos o CHANGE, ADD E DROP
ALTER TABLE dim_cliente
MODIFY data_cadastro DATE NOT NULL;

-- Verificar o meio que os dados foram escritos para depois poder padronizá-los
-- Como o MYSQL é insensitivo, posteriormente criamos regras únicas dentro do CASE, que faz a busca e ajusta conforme requisitado após o THEN
SELECT categoria COLLATE utf8mb4_bin AS categoria_gravada, COUNT(*) AS qtd
FROM dim_produto
GROUP BY categoria COLLATE utf8mb4_bin
ORDER BY categoria_gravada;

UPDATE dim_produto
SET categoria = CASE categoria
                  WHEN 'Beleza'             THEN 'Beleza'
                  WHEN 'Casa e Decoração'   THEN 'Casa e Decoração'
                  WHEN 'Eletrônicos'        THEN 'Eletrônicos'
                  WHEN 'Esportes'           THEN 'Esportes'
                  WHEN 'Livros e Papelaria' THEN 'Livros e Papelaria'
                  WHEN 'Moda'               THEN 'Moda'
                  ELSE categoria
                END;
                
SELECT * FROM dim_produto;

-- Separar 'código' do 'produto' - Em 'nome_produto' está tudo junto, primeiro o código e depois produto (CAS-0031 Toalha de Banho Nórdica Verde)

SELECT LEFT(nome_produto, 
		POSITION(' ' IN nome_produto) - 1)   AS codigo,
		SUBSTRING(nome_produto, 
        POSITION(' ' IN nome_produto) + 1) AS nome
FROM dim_produto
LIMIT 5;

-- Necessário criar coluna com ALTER TABLE para inserir esses dados, que já foram separados na consulta anterior 
ALTER TABLE dim_produto
ADD COLUMN codigo_produto VARCHAR(10) AFTER id_produto;

-- Define o 'codigo_produto' como tudo que está a esquerda do espaço em nome_produto (0 -1 faz com que ele selecione tudo que está antes do espaço) 
UPDATE dim_produto
SET codigo_produto = LEFT(nome_produto, POSITION(' ' IN nome_produto) - 1);

-- Seleciona a partir do caractere vazio (espaço) + 1, ou seja, seleciona o que está após ele
UPDATE dim_produto
SET nome_produto = SUBSTRING(nome_produto, POSITION(' ' IN nome_produto) + 1);

SELECT * FROM dim_produto;

-- Além de não poder ser nulo o código do produto ainda deve ser ÚNICO
ALTER TABLE dim_produto
MODIFY codigo_produto VARCHAR(10) NOT NULL,
ADD UNIQUE (codigo_produto);


-- 'preco_lista' foi criado como VARCHAR, necessário utilizar ALTER TABLE para alterar o campo para DECIMAL
ALTER TABLE dim_produto
MODIFY preco_lista DECIMAL(10, 2) NOT NULL;

-- Identificar 'clientes não identificados'
-- Atribuir id -1 para todos os clientes cujo Id seja nulo
INSERT INTO dim_cliente
       (id_cliente, nome, email, telefone, genero, data_nascimento, cidade, estado, data_cadastro)
VALUES (-1, 'Cliente não identificado', 'nao.informado@semcadastro.com', '00000000000',
        'Não informado', '1900-01-01', 'Não informado', 'NA', '1900-01-01');
        
UPDATE fato_vendas
SET id_cliente = -1 
WHERE id_cliente IS NULL;

SELECT * FROM fato_vendas WHERE id_cliente = -1;
SELECT COUNT(*) FROM fato_vendas WHERE id_cliente = -1;
 
 -- Alterar campo de ID para proibir que novos clientes nulos sejam cadastrados
 ALTER TABLE fato_vendas
 MODIFY id_cliente INT NOT NULL; 
 
