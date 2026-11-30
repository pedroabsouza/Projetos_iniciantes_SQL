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
