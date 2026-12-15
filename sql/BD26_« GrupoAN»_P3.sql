/*
   Bases de Dados - Trabalho prático de avaliação contínua - Novembro 2026
   Ficheiro: BD26_GrupoAN_P3.sql
   Pedro Nora-a22405827
   Alexandre Sousa-a22405223

 */

-- ETAPA 1

-- Necessários para o índice filtrado (também funcionam em sqlcmd)

USE master;
GO
IF DB_ID('projeto') IS NOT NULL
BEGIN
    ALTER DATABASE projeto SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE projeto;
END
GO
CREATE DATABASE projeto;
GO
USE projeto;
GO

CREATE SCHEMA ref;
GO
CREATE SCHEMA [proc];
GO
CREATE SCHEMA doc;
GO

-- TABELAS DE REFERÊNCIA

CREATE TABLE ref.TipoDocumento (
    Id_Tipo_Documento INT NOT NULL,
    Nome NVARCHAR(100) NOT NULL,
    Descricao NVARCHAR(255) NULL,
    CONSTRAINT PK_TipoDocumento PRIMARY KEY (Id_Tipo_Documento),
    CONSTRAINT UQ_TipoDocumento_Nome UNIQUE (Nome), -- Ex. 1.4
    CONSTRAINT CK_TipoDocumento_Nome CHECK (LEN(LTRIM(RTRIM(Nome))) > 0)
);
GO

CREATE TABLE ref.Estado (
    Id_Estado INT NOT NULL,
    Nome NVARCHAR(100) NOT NULL,
    Estado_Inicial BIT NOT NULL CONSTRAINT DF_Estado_Inicial DEFAULT 0,
    Estado_Final BIT NOT NULL CONSTRAINT DF_Estado_Final DEFAULT 0,
    CONSTRAINT PK_Estado PRIMARY KEY (Id_Estado),
    CONSTRAINT UQ_Estado_Nome UNIQUE (Nome), -- Ex. 1.4
    CONSTRAINT CK_Estado_Nome CHECK (LEN(LTRIM(RTRIM(Nome))) > 0),
    CONSTRAINT CK_Estado_InicialFinal CHECK (NOT (Estado_Inicial = 1 AND Estado_Final = 1))
);
GO

CREATE TABLE ref.UnidadeOrganica (
    Id_UO INT NOT NULL,
    Nome NVARCHAR(150) NOT NULL,
    CONSTRAINT PK_UnidadeOrganica PRIMARY KEY (Id_UO),
    CONSTRAINT UQ_UnidadeOrganica_Nome UNIQUE (Nome), -- Ex. 1.4
    CONSTRAINT CK_UnidadeOrganica_Nome CHECK (LEN(LTRIM(RTRIM(Nome))) > 0)
);
GO

CREATE TABLE ref.Utilizador (
    Id_Utilizador INT NOT NULL,
    Nome NVARCHAR(150) NOT NULL,
    Email NVARCHAR(150) NOT NULL,
    Telemovel NVARCHAR(20) NULL,
    Id_UO INT NOT NULL,
    Id_Superior INT NULL,
    CONSTRAINT PK_Utilizador PRIMARY KEY (Id_Utilizador),
    CONSTRAINT UQ_Utilizador_Email UNIQUE (Email),
    CONSTRAINT FK_Utilizador_UO FOREIGN KEY (Id_UO) REFERENCES ref.UnidadeOrganica (Id_UO),
    CONSTRAINT FK_Utilizador_Superior FOREIGN KEY (Id_Superior) REFERENCES ref.Utilizador (Id_Utilizador),
    CONSTRAINT CK_Utilizador_Email CHECK (Email LIKE '%_@_%._%'),
    CONSTRAINT CK_Utilizador_Superior CHECK (Id_Superior IS NULL OR Id_Superior <> Id_Utilizador)
);
GO

-- PROCESSOS E REGRAS

CREATE TABLE [proc].CampoReferencia (
    Id_Campo INT NOT NULL,
    Id_Tipo_Documento INT NOT NULL,
    Nome NVARCHAR(100) NOT NULL,
    Tipo_Dado VARCHAR(10) NOT NULL,
    CONSTRAINT PK_CampoReferencia PRIMARY KEY (Id_Campo),
    CONSTRAINT FK_CampoReferencia_Tipo FOREIGN KEY (Id_Tipo_Documento) REFERENCES ref.TipoDocumento (Id_Tipo_Documento),
    CONSTRAINT UQ_CampoReferencia_TipoNome UNIQUE (Id_Tipo_Documento, Nome),
    CONSTRAINT CK_CampoReferencia_TipoDado CHECK (Tipo_Dado IN ('TEXTO','NUMERO','DATA','VALOR'))
);
GO

CREATE TABLE [proc].Processo (
    Id_Processo INT NOT NULL,
    Id_Tipo_Documento INT NOT NULL,
    Nome NVARCHAR(150) NOT NULL,
    Descricao NVARCHAR(255) NULL,
    CONSTRAINT PK_Processo PRIMARY KEY (Id_Processo),
    CONSTRAINT FK_Processo_Tipo FOREIGN KEY (Id_Tipo_Documento) REFERENCES ref.TipoDocumento (Id_Tipo_Documento),
    CONSTRAINT UQ_Processo_TipoNome UNIQUE (Id_Tipo_Documento, Nome)
);
GO

-- Id_UO_Destino NULL = UO a que o próprio documento foi classificado
CREATE TABLE [proc].RegraEncaminhamento (
    Id_Regra INT NOT NULL,
    Id_Processo INT NOT NULL,
    Id_UO_Destino INT NULL,
    Modo_Envio VARCHAR(12) NOT NULL,
    Valor_Minimo DECIMAL(12,2) NULL,
    CONSTRAINT PK_RegraEncaminhamento PRIMARY KEY (Id_Regra),
    CONSTRAINT FK_Regra_Processo FOREIGN KEY (Id_Processo) REFERENCES [proc].Processo (Id_Processo),
    CONSTRAINT FK_Regra_UO FOREIGN KEY (Id_UO_Destino) REFERENCES ref.UnidadeOrganica (Id_UO),
    CONSTRAINT CK_Regra_Modo CHECK (Modo_Envio IN ('COPIA','NOTIFICACAO')),
    CONSTRAINT CK_Regra_Valor CHECK (Valor_Minimo IS NULL OR Valor_Minimo >= 0)
);
GO

CREATE TABLE [proc].AcaoRegra (
    Id_Acao INT NOT NULL,
    Id_Regra INT NOT NULL,
    Tipo_Acao VARCHAR(25) NOT NULL,
    Prazo_Dias INT NULL,
    Escala_Para_Superior BIT NOT NULL CONSTRAINT DF_Acao_Escala DEFAULT 0,
    Id_Acao_Condicionante INT NULL,
    CONSTRAINT PK_AcaoRegra PRIMARY KEY (Id_Acao),
    CONSTRAINT FK_Acao_Regra FOREIGN KEY (Id_Regra) REFERENCES [proc].RegraEncaminhamento (Id_Regra),
    CONSTRAINT FK_Acao_Condicionante FOREIGN KEY (Id_Acao_Condicionante) REFERENCES [proc].AcaoRegra (Id_Acao),
    CONSTRAINT CK_Acao_Tipo CHECK (Tipo_Acao IN ('VALIDAR','INFORMAR','AUTORIZAR_PAGAMENTO')),
    CONSTRAINT CK_Acao_Prazo CHECK (Prazo_Dias IS NULL OR Prazo_Dias > 0),
    CONSTRAINT CK_Acao_Escala CHECK (Escala_Para_Superior = 0 OR Prazo_Dias IS NOT NULL),
    CONSTRAINT CK_Acao_Condicionante CHECK (Id_Acao_Condicionante IS NULL OR Id_Acao_Condicionante <> Id_Acao)
);
GO

-- DOCUMENTOS

CREATE TABLE doc.Documento (
    Id_Documento INT NOT NULL,
    Descricao NVARCHAR(500) NOT NULL,
    DataCriacao DATE NOT NULL
        CONSTRAINT DF_Documento_DataCriacao DEFAULT ('2020-01-01'),
    DataHoraInsercao DATETIME2(0) NOT NULL
        CONSTRAINT DF_Documento_DataHoraInsercao DEFAULT (SYSDATETIME()),
    Origem NVARCHAR(30) NOT NULL,
    Referencia_Catalogo NVARCHAR(50) NULL,
    Localizacao NVARCHAR(150) NULL,
    Id_Tipo_Documento INT NOT NULL,
    Id_Estado_Atual INT NOT NULL,
    Id_UO INT NULL,
    Id_Processo INT NULL,
    -- Etapa 3 (2.4): documento confidencial. Por defeito não é (0)
    Confidencial BIT NOT NULL CONSTRAINT DF_Documento_Confidencial DEFAULT 0,
    -- Etapa 3 (3.1): "apagado" lógico. Por defeito é False (0)
    Hiden BIT NOT NULL CONSTRAINT DF_Documento_Hiden DEFAULT 0,
    CONSTRAINT PK_Documento PRIMARY KEY (Id_Documento),
    CONSTRAINT FK_Documento_Tipo FOREIGN KEY (Id_Tipo_Documento) REFERENCES ref.TipoDocumento (Id_Tipo_Documento),
    CONSTRAINT FK_Documento_Estado FOREIGN KEY (Id_Estado_Atual) REFERENCES ref.Estado (Id_Estado),
    CONSTRAINT FK_Documento_UO FOREIGN KEY (Id_UO) REFERENCES ref.UnidadeOrganica (Id_UO),
    CONSTRAINT FK_Documento_Processo FOREIGN KEY (Id_Processo) REFERENCES [proc].Processo (Id_Processo),
    -- Ex. 1.1: descrição sempre preenchida
    CONSTRAINT CK_Documento_Descricao CHECK (LEN(LTRIM(RTRIM(Descricao))) > 0),
    -- Ex. 1.2: data de criação sempre 01-01-2020
    CONSTRAINT CK_Documento_DataCriacao CHECK (DataCriacao = '2020-01-01'),
    -- Ex. 1.3: DataHoraInsercao = momento da inserção (DEFAULT SYSDATETIME())
    CONSTRAINT CK_Documento_Origem CHECK (Origem IN
        (N'Correio Convencional', N'Fax', N'Email', N'Upload Digital', N'Entrega em Mão', N'Portal Web')),
    -- arquivo físico: ou tem referência e localização, ou não tem nenhuma
    CONSTRAINT CK_Documento_Arquivo CHECK (
        (Referencia_Catalogo IS NULL AND Localizacao IS NULL) OR
        (Referencia_Catalogo IS NOT NULL AND Localizacao IS NOT NULL))
);
GO

-- referência de catálogo única (apenas entre os documentos arquivados fisicamente)
CREATE UNIQUE INDEX UQ_Documento_Referencia ON doc.Documento (Referencia_Catalogo)
    WHERE Referencia_Catalogo IS NOT NULL;
GO

-- Ex. 2.6: Fatura com apenas 5 campos
CREATE TABLE doc.Fatura (
    Num_Documento INT NOT NULL,
    NIPC_Vendedor CHAR(9) NOT NULL,
    NIF_Comprador CHAR(9) NOT NULL,
    Data_Fatura DATE NOT NULL,
    Valor_Total DECIMAL(12,2) NOT NULL,
    CONSTRAINT PK_Fatura PRIMARY KEY (Num_Documento),
    CONSTRAINT FK_Fatura_Documento FOREIGN KEY (Num_Documento) REFERENCES doc.Documento (Id_Documento),
    CONSTRAINT CK_Fatura_NIPC_Vendedor CHECK (NIPC_Vendedor NOT LIKE '%[^0-9]%'),
    CONSTRAINT CK_Fatura_NIF_Comprador CHECK (NIF_Comprador NOT LIKE '%[^0-9]%'),
    CONSTRAINT CK_Fatura_Valor_Total CHECK (Valor_Total >= 0)
);
GO

-- Ex. 2.7: Certidão com apenas 3 campos
CREATE TABLE doc.Certidao (
    Num_Documento INT NOT NULL,
    Nome_Certidao NVARCHAR(150) NOT NULL,
    Data_Expiracao DATE NOT NULL,
    CONSTRAINT PK_Certidao PRIMARY KEY (Num_Documento),
    CONSTRAINT FK_Certidao_Documento FOREIGN KEY (Num_Documento) REFERENCES doc.Documento (Id_Documento),
    CONSTRAINT CK_Certidao_Nome CHECK (LEN(LTRIM(RTRIM(Nome_Certidao))) > 0)
);
GO

-- Integridade: uma Fatura só pode ligar a um Documento do tipo Fatura
-- (um CHECK não consegue olhar para outra tabela, por isso usa-se um trigger)
CREATE TRIGGER doc.tr_Fatura_TipoValido
ON doc.Fatura
AFTER INSERT, UPDATE
AS
BEGIN
    IF EXISTS (SELECT 1
               FROM inserted i
               JOIN doc.Documento d ON d.Id_Documento = i.Num_Documento
               JOIN ref.TipoDocumento t ON t.Id_Tipo_Documento = d.Id_Tipo_Documento
               WHERE t.Nome <> N'Fatura')
        THROW 50001, 'O documento associado a uma Fatura tem de ser do tipo Fatura.', 1;
END;
GO

-- Integridade: uma Certidão só pode ligar a um Documento do tipo Certidão
CREATE TRIGGER doc.tr_Certidao_TipoValido
ON doc.Certidao
AFTER INSERT, UPDATE
AS
BEGIN
    IF EXISTS (SELECT 1
               FROM inserted i
               JOIN doc.Documento d ON d.Id_Documento = i.Num_Documento
               JOIN ref.TipoDocumento t ON t.Id_Tipo_Documento = d.Id_Tipo_Documento
               WHERE t.Nome <> N'Certidão')
        THROW 50002, 'O documento associado a uma Certidão tem de ser do tipo Certidão.', 1;
END;
GO

CREATE TABLE doc.ValorCampo (
    Id_Documento INT NOT NULL,
    Id_Campo INT NOT NULL,
    Valor NVARCHAR(500) NOT NULL,
    Metodo VARCHAR(6) NOT NULL CONSTRAINT DF_ValorCampo_Metodo DEFAULT 'MANUAL',
    CONSTRAINT PK_ValorCampo PRIMARY KEY (Id_Documento, Id_Campo),
    CONSTRAINT FK_ValorCampo_Documento FOREIGN KEY (Id_Documento) REFERENCES doc.Documento (Id_Documento),
    CONSTRAINT FK_ValorCampo_Campo FOREIGN KEY (Id_Campo) REFERENCES [proc].CampoReferencia (Id_Campo),
    CONSTRAINT CK_ValorCampo_Metodo CHECK (Metodo IN ('OCR','MANUAL'))
);
GO

-- WORKFLOW E NOTIFICAÇÕES

CREATE TABLE doc.HistoricoEstado (
    Id_Historico INT NOT NULL,
    Id_Documento INT NOT NULL,
    Id_Estado_Anterior INT NULL,
    Id_Estado_Novo INT NOT NULL,
    Data_Hora DATETIME2(0) NOT NULL CONSTRAINT DF_Historico_DataHora DEFAULT (SYSDATETIME()),
    Id_Utilizador INT NOT NULL,
    Observacoes NVARCHAR(500) NULL,
    CONSTRAINT PK_HistoricoEstado PRIMARY KEY (Id_Historico),
    CONSTRAINT FK_Historico_Documento FOREIGN KEY (Id_Documento) REFERENCES doc.Documento (Id_Documento),
    CONSTRAINT FK_Historico_EstadoAnt FOREIGN KEY (Id_Estado_Anterior) REFERENCES ref.Estado (Id_Estado),
    CONSTRAINT FK_Historico_EstadoNovo FOREIGN KEY (Id_Estado_Novo) REFERENCES ref.Estado (Id_Estado),
    CONSTRAINT FK_Historico_Utilizador FOREIGN KEY (Id_Utilizador) REFERENCES ref.Utilizador (Id_Utilizador),
    CONSTRAINT CK_Historico_Estados CHECK (Id_Estado_Anterior IS NULL OR Id_Estado_Anterior <> Id_Estado_Novo)
);
GO

CREATE TABLE doc.Notificacao (
    Id_Notificacao INT NOT NULL,
    Id_Documento INT NOT NULL,
    Id_Historico INT NULL,
    Id_Acao INT NULL,
    Id_Utilizador_Destino INT NOT NULL,
    Canal VARCHAR(5) NOT NULL,
    Tipo_Notificacao VARCHAR(25) NOT NULL,
    Mensagem NVARCHAR(500) NOT NULL,
    Data_Hora_Envio DATETIME2(0) NOT NULL CONSTRAINT DF_Notificacao_DataHora DEFAULT (SYSDATETIME()),
    Data_Limite DATE NULL,
    CONSTRAINT PK_Notificacao PRIMARY KEY (Id_Notificacao),
    CONSTRAINT FK_Notif_Documento FOREIGN KEY (Id_Documento) REFERENCES doc.Documento (Id_Documento),
    CONSTRAINT FK_Notif_Historico FOREIGN KEY (Id_Historico) REFERENCES doc.HistoricoEstado (Id_Historico),
    CONSTRAINT FK_Notif_Acao FOREIGN KEY (Id_Acao) REFERENCES [proc].AcaoRegra (Id_Acao),
    CONSTRAINT FK_Notif_Utilizador FOREIGN KEY (Id_Utilizador_Destino) REFERENCES ref.Utilizador (Id_Utilizador),
    CONSTRAINT CK_Notif_Canal CHECK (Canal IN ('EMAIL','SMS')),
    CONSTRAINT CK_Notif_Tipo CHECK (Tipo_Notificacao IN ('COPIA','INFORMATIVA','VALIDACAO','FALHA_PRAZO','AUTORIZACAO_PAGAMENTO'))
);
GO

-- ETAPA 2

/* PROCEDURES (Etapa 2)
   Procedures simples com TRANSACTION + TRY/CATCH.
   No CATCH: ROLLBACK e apresentação da mensagem de erro. */

-- Regista um documento novo no estado inicial e cria a 1.ª linha do histórico
CREATE PROCEDURE [proc].sp_RegistarDocumento
    @Descricao NVARCHAR(500),
    @Origem NVARCHAR(30),
    @Id_Tipo_Documento INT,
    @Id_Utilizador INT, -- quem regista (fica no histórico)
    @Id_UO INT = NULL,
    @Id_Processo INT = NULL,
    @Referencia_Catalogo NVARCHAR(50) = NULL,
    @Localizacao NVARCHAR(150) = NULL
AS
BEGIN
    DECLARE @Id_Documento INT, @Id_Estado_Inicial INT, @Id_Historico INT;

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT TOP (1) @Id_Estado_Inicial = Id_Estado
        FROM ref.Estado WHERE Estado_Inicial = 1 ORDER BY Id_Estado;

        IF @Id_Estado_Inicial IS NULL
        BEGIN
            ROLLBACK TRANSACTION;
            PRINT 'Não existe nenhum estado inicial definido.';
            RETURN;
        END

        SELECT @Id_Documento = ISNULL(MAX(Id_Documento), 0) + 1
        FROM doc.Documento;

        INSERT INTO doc.Documento (Id_Documento, Descricao, Origem, Referencia_Catalogo, Localizacao,
                                   Id_Tipo_Documento, Id_Estado_Atual, Id_UO, Id_Processo)
        VALUES (@Id_Documento, @Descricao, @Origem, @Referencia_Catalogo, @Localizacao,
                @Id_Tipo_Documento, @Id_Estado_Inicial, @Id_UO, @Id_Processo);

        SELECT @Id_Historico = ISNULL(MAX(Id_Historico), 0) + 1
        FROM doc.HistoricoEstado;

        INSERT INTO doc.HistoricoEstado (Id_Historico, Id_Documento, Id_Estado_Anterior, Id_Estado_Novo, Id_Utilizador, Observacoes)
        VALUES (@Id_Historico, @Id_Documento, NULL, @Id_Estado_Inicial, @Id_Utilizador, N'Registo do documento');

        COMMIT TRANSACTION;
        PRINT 'Documento registado com o id ' + CAST(@Id_Documento AS VARCHAR(10)) + '.';
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        PRINT 'Erro: ' + ERROR_MESSAGE();
    END CATCH
END;
GO

-- Ex. 2.6: regista Documento (tipo Fatura) + os 5 campos da Fatura, de forma atómica
CREATE PROCEDURE [proc].sp_RegistarFatura
    @Descricao NVARCHAR(500),
    @Origem NVARCHAR(30),
    @Id_Utilizador INT,
    @NIPC_Vendedor CHAR(9),
    @NIF_Comprador CHAR(9),
    @Data_Fatura DATE,
    @Valor_Total DECIMAL(12,2),
    @Id_UO INT = NULL,
    @Id_Processo INT = NULL
AS
BEGIN
    DECLARE @Id_Documento INT, @Id_Historico INT, @Id_Estado_Inicial INT;
    DECLARE @Id_Tipo INT = (SELECT Id_Tipo_Documento FROM ref.TipoDocumento WHERE Nome = N'Fatura');

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT TOP (1) @Id_Estado_Inicial = Id_Estado
        FROM ref.Estado WHERE Estado_Inicial = 1 ORDER BY Id_Estado;

        IF @Id_Estado_Inicial IS NULL OR @Id_Tipo IS NULL
        BEGIN
            ROLLBACK TRANSACTION;
            PRINT 'Falta o estado inicial ou o tipo de documento Fatura.';
            RETURN;
        END

        SELECT @Id_Documento = ISNULL(MAX(Id_Documento), 0) + 1
        FROM doc.Documento;

        INSERT INTO doc.Documento (Id_Documento, Descricao, Origem, Id_Tipo_Documento, Id_Estado_Atual, Id_UO, Id_Processo)
        VALUES (@Id_Documento, @Descricao, @Origem, @Id_Tipo, @Id_Estado_Inicial, @Id_UO, @Id_Processo);

        INSERT INTO doc.Fatura (Num_Documento, NIPC_Vendedor, NIF_Comprador, Data_Fatura, Valor_Total)
        VALUES (@Id_Documento, @NIPC_Vendedor, @NIF_Comprador, @Data_Fatura, @Valor_Total);

        SELECT @Id_Historico = ISNULL(MAX(Id_Historico), 0) + 1
        FROM doc.HistoricoEstado;

        INSERT INTO doc.HistoricoEstado (Id_Historico, Id_Documento, Id_Estado_Anterior, Id_Estado_Novo, Id_Utilizador, Observacoes)
        VALUES (@Id_Historico, @Id_Documento, NULL, @Id_Estado_Inicial, @Id_Utilizador, N'Registo da fatura');

        COMMIT TRANSACTION;
        PRINT 'Fatura registada com o id ' + CAST(@Id_Documento AS VARCHAR(10)) + '.';
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        PRINT 'Erro: ' + ERROR_MESSAGE();
    END CATCH
END;
GO

-- Ex. 2.7: regista Documento (tipo Certidão) + os 3 campos da Certidão, de forma atómica
CREATE PROCEDURE [proc].sp_RegistarCertidao
    @Descricao NVARCHAR(500),
    @Origem NVARCHAR(30),
    @Id_Utilizador INT,
    @Nome_Certidao NVARCHAR(150),
    @Data_Expiracao DATE,
    @Id_UO INT = NULL,
    @Id_Processo INT = NULL
AS
BEGIN
    DECLARE @Id_Documento INT, @Id_Historico INT, @Id_Estado_Inicial INT;
    DECLARE @Id_Tipo INT = (SELECT Id_Tipo_Documento FROM ref.TipoDocumento WHERE Nome = N'Certidão');

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT TOP (1) @Id_Estado_Inicial = Id_Estado
        FROM ref.Estado WHERE Estado_Inicial = 1 ORDER BY Id_Estado;

        IF @Id_Estado_Inicial IS NULL OR @Id_Tipo IS NULL
        BEGIN
            ROLLBACK TRANSACTION;
            PRINT 'Falta o estado inicial ou o tipo de documento Certidão.';
            RETURN;
        END

        SELECT @Id_Documento = ISNULL(MAX(Id_Documento), 0) + 1
        FROM doc.Documento;

        INSERT INTO doc.Documento (Id_Documento, Descricao, Origem, Id_Tipo_Documento, Id_Estado_Atual, Id_UO, Id_Processo)
        VALUES (@Id_Documento, @Descricao, @Origem, @Id_Tipo, @Id_Estado_Inicial, @Id_UO, @Id_Processo);

        INSERT INTO doc.Certidao (Num_Documento, Nome_Certidao, Data_Expiracao)
        VALUES (@Id_Documento, @Nome_Certidao, @Data_Expiracao);

        SELECT @Id_Historico = ISNULL(MAX(Id_Historico), 0) + 1
        FROM doc.HistoricoEstado;

        INSERT INTO doc.HistoricoEstado (Id_Historico, Id_Documento, Id_Estado_Anterior, Id_Estado_Novo, Id_Utilizador, Observacoes)
        VALUES (@Id_Historico, @Id_Documento, NULL, @Id_Estado_Inicial, @Id_Utilizador, N'Registo da certidão');

        COMMIT TRANSACTION;
        PRINT 'Certidão registada com o id ' + CAST(@Id_Documento AS VARCHAR(10)) + '.';
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        PRINT 'Erro: ' + ERROR_MESSAGE();
    END CATCH
END;
GO

-- Muda o estado de um documento: valida, atualiza Documento e grava no histórico (atómico).
-- A alteração do estado e o respetivo histórico são guardados na mesma transação.
CREATE PROCEDURE [proc].sp_MudarEstadoDocumento
    @Id_Documento INT,
    @Id_Estado_Novo INT,
    @Id_Utilizador INT,
    @Observacoes NVARCHAR(500) = NULL
AS
BEGIN
    DECLARE @Id_Estado_Atual INT, @Atual_Final BIT, @Id_Historico INT;

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @Id_Estado_Atual = Id_Estado_Atual
        FROM doc.Documento
        WHERE Id_Documento = @Id_Documento AND Hiden = 0; -- documento "apagado" conta como inexistente

        IF @Id_Estado_Atual IS NULL
        BEGIN
            ROLLBACK TRANSACTION;
            PRINT 'Documento inexistente.';
            RETURN;
        END
        IF NOT EXISTS (SELECT 1 FROM ref.Estado WHERE Id_Estado = @Id_Estado_Novo)
        BEGIN
            ROLLBACK TRANSACTION;
            PRINT 'Estado novo inexistente.';
            RETURN;
        END
        IF NOT EXISTS (SELECT 1 FROM ref.Utilizador WHERE Id_Utilizador = @Id_Utilizador)
        BEGIN
            ROLLBACK TRANSACTION;
            PRINT 'Utilizador inexistente.';
            RETURN;
        END
        IF @Id_Estado_Atual = @Id_Estado_Novo
        BEGIN
            ROLLBACK TRANSACTION;
            PRINT 'O documento já se encontra nesse estado.';
            RETURN;
        END

        SELECT @Atual_Final = Estado_Final FROM ref.Estado WHERE Id_Estado = @Id_Estado_Atual;
        IF @Atual_Final = 1
        BEGIN
            ROLLBACK TRANSACTION;
            PRINT 'O workflow do documento já terminou (estado final).';
            RETURN;
        END

        UPDATE doc.Documento SET Id_Estado_Atual = @Id_Estado_Novo WHERE Id_Documento = @Id_Documento;

        SELECT @Id_Historico = ISNULL(MAX(Id_Historico), 0) + 1
        FROM doc.HistoricoEstado;

        INSERT INTO doc.HistoricoEstado (Id_Historico, Id_Documento, Id_Estado_Anterior, Id_Estado_Novo, Id_Utilizador, Observacoes)
        VALUES (@Id_Historico, @Id_Documento, @Id_Estado_Atual, @Id_Estado_Novo, @Id_Utilizador, @Observacoes);

        COMMIT TRANSACTION;
        PRINT 'Estado do documento alterado com sucesso.';
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        PRINT 'Erro: ' + ERROR_MESSAGE();
    END CATCH
END;
GO

-- DADOS
/* Todos os dados base são inseridos numa única transação: ou entra tudo ou nada. */
BEGIN TRY
    BEGIN TRANSACTION;

-- Ex. 2.1 Pelo menos 8 tipos de documento
INSERT INTO ref.TipoDocumento (Id_Tipo_Documento, Nome, Descricao) VALUES
 (1, N'Fatura',N'Documento de facturação de fornecedores'),
 (2, N'Certidão',N'Certidões emitidas por entidades externas'),
 (3, N'Nota Informativa',N'Comunicações internas de carácter informativo'),
 (4, N'Informação de Suporte à Gestão', N'Relatórios e mapas de apoio à decisão'),
 (5, N'Contrato',N'Contratos com fornecedores e parceiros'),
 (6, N'Requerimento',N'Pedidos formais de colaboradores ou terceiros'),
 (7, N'Ofício',N'Correspondência oficial de entidades externas'),
 (8, N'Ata de Reunião',N'Atas de reuniões de órgãos e unidades');

-- Ex. 2.2 Pelo menos 6 estados (finais: Arquivado e Cancelado)
INSERT INTO ref.Estado (Id_Estado, Nome, Estado_Inicial, Estado_Final) VALUES
 (1, N'Em Análise',1, 0),
 (2, N'Em Validação',0, 0),
 (3, N'Em Aprovação',0, 0),
 (4, N'Em Execução', 0, 0),
 (5, N'Arquivado', 0, 1),
 (6, N'Cancelado',0, 1);

-- Ex. 2.3 Pelo menos 8 Unidades Orgânicas (nomes alinhados com o enunciado: Departamento Financeiro, Departamento Jurídico)
INSERT INTO ref.UnidadeOrganica (Id_UO, Nome) VALUES
 (1, N'Direcção Geral'),
 (2, N'Departamento Financeiro'),
 (3, N'Departamento de Recursos Humanos'),
 (4, N'Departamento de Operações'),
 (5, N'Departamento Comercial'),
 (6, N'Departamento de Marketing'),
 (7, N'Departamento de Tecnologia da Informação'),
 (8, N'Departamento Jurídico');

-- Ex. 2.4 Pelo menos 15 utilizadores
-- (o utilizador 1 é o topo da hierarquia, por isso é inserido sem superior)
INSERT INTO ref.Utilizador (Id_Utilizador, Nome, Email, Telemovel, Id_UO, Id_Superior) VALUES
 (1, N'João Silva', N'joao.silva@empresa.com', N'912345678', 1, NULL),
 (2, N'Maria Santos', N'maria.santos@empresa.com', N'912345679', 2, 1),
 (3, N'Pedro Oliveira', N'pedro.oliveira@empresa.com', N'912345680', 3, 1),
 (4, N'Ana Costa', N'ana.costa@empresa.com', N'912345681', 4, 1),
 (5, N'Carlos Rodrigues', N'carlos.rodrigues@empresa.com', N'912345682', 5, 1),
 (6, N'Marta Lima', N'marta.lima@empresa.com', N'912345683', 6, 1),
 (7, N'Francisco Almeida',N'francisco.almeida@empresa.com',N'912345684', 7, 1),
 (8, N'Catarina Mendes', N'catarina.mendes@empresa.com', N'912345685', 8, 1),
 (9, N'Rui Ferreira', N'rui.ferreira@empresa.com', N'912345686', 1, 1),
 (10, N'Inês Martins', N'ines.martins@empresa.com', N'912345687', 2, 1),
 (11, N'Joana Pereira', N'joana.pereira@empresa.com', N'912345688', 3, 1),
 (12, N'Ricardo Sousa', N'ricardo.sousa@empresa.com', N'912345689', 4, 1),
 (13, N'Beatriz Costa', N'beatriz.costa@empresa.com', N'912345690', 5, 1),
 (14, N'Vasco Nunes', N'vasco.nunes@empresa.com', N'912345691', 6, 1),
 (15, N'Leonor Carvalho', N'leonor.carvalho@empresa.com', N'912345692', 7, 1);

/* Ex. 2.5 Pelo menos 12 documentos:
     i)   1 de cada tipo (tipos 1 a 8)
     ii)  6 estados diferentes (1 a 6)
     iii) 3 com workflow terminado: documentos 1 e 3 (Arquivado) e 8 (Cancelado)
     iv)  3 no mesmo estado não inicial: Em Validação (documentos 2, 7 e 9)
   DataCriacao e DataHoraInsercao preenchem-se pelos DEFAULT (Ex. 1.2 e 1.3).
   Origem: Correio Convencional, Fax e Entrega em Mão são suportes físicos, por
   isso os documentos 1, 2, 5 e 7 têm referência de catálogo e localização de arquivo. */
INSERT INTO doc.Documento (Id_Documento, Descricao, Id_Tipo_Documento, Origem, Id_Estado_Atual, Id_UO,
                       Referencia_Catalogo, Localizacao) VALUES
 (1, N'Fatura de Fornecedor A', 1, N'Correio Convencional', 5, 2, N'ARQ-2026-0001', N'Arquivo Central - Estante A1'),
 (2, N'Certidão de Entidade B', 2, N'Fax', 2, 8, N'ARQ-2026-0002', N'Arquivo Central - Estante A1'),
 (3, N'Nota Informativa Interna', 3, N'Email', 5, 3, NULL, NULL),
 (4, N'Relatório de Suporte à Gestão', 4, N'Upload Digital', 4, 1, NULL, NULL),
 (5, N'Contrato com Parceiro C', 5, N'Entrega em Mão', 3, 8, N'ARQ-2026-0003', N'Arquivo Central - Estante B2'),
 (6, N'Requerimento de Colaborador D', 6, N'Portal Web', 1, 3, NULL, NULL),
 (7, N'Ofício de Entidade E', 7, N'Correio Convencional', 2, 2, N'ARQ-2026-0004', N'Arquivo Central - Estante B2'),
 (8, N'Ata de Reunião do Órgão F', 8, N'Email', 6, 1, NULL, NULL),
 (9, N'Fatura de Fornecedor G', 1, N'Portal Web', 2, 7, NULL, NULL),
 (10, N'Certidão de Entidade H', 2, N'Email', 3, 2, NULL, NULL),
 (11, N'Nota Informativa Interna I', 3, N'Upload Digital', 1, NULL, NULL, NULL),
 (12, N'Relatório de Suporte à Gestão J', 4, N'Upload Digital', 4, 5, NULL, NULL);

-- Ex. 2.6 Faturas: documentos do tipo Fatura (1 e 9)
INSERT INTO doc.Fatura (Num_Documento, NIPC_Vendedor, NIF_Comprador, Data_Fatura, Valor_Total) VALUES
 (1, '501234567','509876543','2026-10-15', 350.00),
 (9, '502345678','509876543','2026-11-03', 7800.00);

-- Ex. 2.7 Certidões: documentos do tipo Certidão (2 e 10)
INSERT INTO doc.Certidao (Num_Documento, Nome_Certidao, Data_Expiracao) VALUES
 (2, N'Certidão Permanente','2027-03-31'),
 (10, N'Certidão de Situação Tributária Regularizada','2026-12-31');

-- Ex. 2.8 Dados adicionais: histórico dos documentos e 5 notificações.
-- Registo inicial e mudanças necessárias até ao estado atual.
INSERT INTO doc.HistoricoEstado (Id_Historico, Id_Documento, Id_Estado_Anterior, Id_Estado_Novo, Data_Hora, Id_Utilizador)
SELECT v.Id_Historico, v.Id_Documento, v.Ant, v.Novo, DATEADD(SECOND, v.Passo, d.DataHoraInsercao), v.Id_Utilizador
FROM (VALUES
 (1, 1, NULL, 1, 9, 0),
 (2, 1, 1, 2, 2, 1),
 (3, 1, 2, 3, 2, 2),
 (4, 1, 3, 5, 2, 3),
 (5, 2, NULL, 1, 9, 0),
 (6, 2, 1, 2, 8, 1),
 (7, 3, NULL, 1, 9, 0),
 (8, 3, 1, 5, 3, 1),
 (9, 4, NULL, 1, 9, 0),
 (10, 4, 1, 4, 1, 1),
 (11, 5, NULL, 1, 9, 0),
 (12, 5, 1, 3, 8, 1),
 (13, 6, NULL, 1, 9, 0),
 (14, 7, NULL, 1, 9, 0),
 (15, 7, 1, 2, 2, 1),
 (16, 8, NULL, 1, 9, 0),
 (17, 8, 1, 6, 1, 1),
 (18, 9, NULL, 1, 9, 0),
 (19, 9, 1, 2, 7, 1),
 (20, 10, NULL, 1, 9, 0),
 (21, 10, 1, 3, 2, 1),
 (22, 11, NULL, 1, 9, 0),
 (23, 12, NULL, 1, 9, 0),
 (24, 12, 1, 4, 5, 1)
) AS v(Id_Historico, Id_Documento, Ant, Novo, Id_Utilizador, Passo)
JOIN doc.Documento d ON d.Id_Documento = v.Id_Documento;

INSERT INTO doc.Notificacao (Id_Notificacao, Id_Documento, Id_Historico, Id_Utilizador_Destino, Canal, Tipo_Notificacao, Mensagem) VALUES
 (1, 1, 2, 2, 'EMAIL', 'COPIA', N'Documento 1 encaminhado para validação.'),
 (2, 2, 6, 8, 'EMAIL', 'COPIA', N'Documento 2 encaminhado para validação.'),
 (3, 1, 4, 2, 'EMAIL', 'INFORMATIVA', N'Documento 1 arquivado.'),
 (4, 1, 3, 2, 'SMS', 'AUTORIZACAO_PAGAMENTO', N'Fatura validada: pagamento autorizado.'),
 (5, 12, 24, 5, 'EMAIL', 'INFORMATIVA', N'Documento 12 em execução.');

UPDATE n
SET n.Data_Hora_Envio = h.Data_Hora
FROM doc.Notificacao n
JOIN doc.HistoricoEstado h
ON n.Id_Historico = h.Id_Historico
WHERE n.Data_Hora_Envio < h.Data_Hora;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT 'Erro ao inserir os dados: ' + ERROR_MESSAGE();
END CATCH
GO

-- LISTAGENS (Etapa 2)

-- Ex. 3.1 Documentos de uma UO com os respetivos estados
SELECT d.Id_Documento, d.Descricao, uo.Nome AS UO, e.Nome AS Estado
FROM doc.Documento d
JOIN ref.UnidadeOrganica uo ON uo.Id_UO = d.Id_UO
JOIN ref.Estado e ON e.Id_Estado = d.Id_Estado_Atual
WHERE uo.Nome = N'Departamento Financeiro'
ORDER BY d.Id_Documento;
GO

-- Ex. 3.2 Documentos num determinado estado e respetivas UO
SELECT d.Id_Documento, d.Descricao, e.Nome AS Estado, uo.Nome AS UO
FROM doc.Documento d
JOIN ref.Estado e ON e.Id_Estado = d.Id_Estado_Atual
LEFT JOIN ref.UnidadeOrganica uo ON uo.Id_UO = d.Id_UO
WHERE e.Nome = N'Em Validação'
ORDER BY d.Id_Documento;
GO

-- Ex. 3.3 Workflow completo de um documento
SELECT h.Id_Historico, d.Descricao,
       ea.Nome AS Estado_Anterior, en.Nome AS Estado_Novo,
       h.Data_Hora, u.Nome AS Efetuado_Por
FROM doc.HistoricoEstado h
JOIN doc.Documento d ON d.Id_Documento = h.Id_Documento
JOIN ref.Estado en ON en.Id_Estado = h.Id_Estado_Novo
LEFT JOIN ref.Estado ea ON ea.Id_Estado = h.Id_Estado_Anterior
JOIN ref.Utilizador u ON u.Id_Utilizador = h.Id_Utilizador
WHERE h.Id_Documento = 1
ORDER BY h.Data_Hora, h.Id_Historico;
GO

-- Ex. 3.4 Documentos entrados num determinado dia (hoje)
SELECT d.Id_Documento, d.Descricao, d.DataHoraInsercao
FROM doc.Documento d
WHERE CAST(d.DataHoraInsercao AS DATE) = CAST(SYSDATETIME() AS DATE)
ORDER BY d.Id_Documento;
GO

-- Ex. 3.5 Documentos entrados num determinado dia com o estado atual e a UO
SELECT d.Id_Documento, d.Descricao, d.DataHoraInsercao,
       e.Nome AS Estado_Atual, uo.Nome AS UO
FROM doc.Documento d
JOIN ref.Estado e ON e.Id_Estado = d.Id_Estado_Atual
LEFT JOIN ref.UnidadeOrganica uo ON uo.Id_UO = d.Id_UO
WHERE CAST(d.DataHoraInsercao AS DATE) = CAST(SYSDATETIME() AS DATE)
ORDER BY d.Id_Documento;
GO

-- Ex. 3.6 Notificações associadas a um documento
SELECT n.Id_Notificacao, d.Descricao, u.Nome AS Destinatario, u.Email,
       n.Canal, n.Tipo_Notificacao, n.Mensagem, n.Data_Hora_Envio, n.Data_Limite
FROM doc.Notificacao n
JOIN doc.Documento d ON d.Id_Documento = n.Id_Documento
JOIN ref.Utilizador u ON u.Id_Utilizador = n.Id_Utilizador_Destino
WHERE n.Id_Documento = 1
ORDER BY n.Data_Hora_Envio, n.Id_Notificacao;
GO

-- Ex. 3.7 Notificações associadas a uma ação (mudança de estado)
SELECT h.Id_Historico, d.Descricao,
       ea.Nome AS Estado_Anterior, en.Nome AS Estado_Novo, h.Data_Hora AS Data_Mudanca,
       n.Id_Notificacao, u.Nome AS Destinatario, n.Canal, n.Tipo_Notificacao, n.Mensagem
FROM doc.Notificacao n
JOIN doc.HistoricoEstado h ON h.Id_Historico = n.Id_Historico
JOIN doc.Documento d ON d.Id_Documento = h.Id_Documento
JOIN ref.Estado en ON en.Id_Estado = h.Id_Estado_Novo
LEFT JOIN ref.Estado ea ON ea.Id_Estado = h.Id_Estado_Anterior
JOIN ref.Utilizador u ON u.Id_Utilizador = n.Id_Utilizador_Destino
WHERE en.Nome = N'Em Validação'
ORDER BY h.Id_Historico, n.Id_Notificacao;
GO

-- ETAPA 3

-- PREPARAÇÃO
-- As colunas Confidencial (2.4) e Hiden (3.1) já são criadas no CREATE TABLE de Documento.
-- Estes blocos garantem que existem (só criam se faltarem), como pede o enunciado.
IF COL_LENGTH('doc.Documento', 'Confidencial') IS NULL
    ALTER TABLE doc.Documento ADD Confidencial BIT NOT NULL CONSTRAINT DF_Documento_Confidencial DEFAULT 0;
GO
IF COL_LENGTH('doc.Documento', 'Hiden') IS NULL
    ALTER TABLE doc.Documento ADD Hiden BIT NOT NULL CONSTRAINT DF_Documento_Hiden DEFAULT 0;
GO

-- 1.3: novo tipo + um documento desse tipo (a procedure cria também a 1.ª linha do histórico)
INSERT INTO ref.TipoDocumento (Id_Tipo_Documento, Nome, Descricao)
VALUES (9, N'Certidão de Nascimento', N'Certidão de registo de nascimento');
GO

EXEC [proc].sp_RegistarDocumento
     @Descricao = N'Certidão de Nascimento de Colaborador K',
     @Origem = N'Email', @Id_Tipo_Documento = 9, @Id_Utilizador = 3, @Id_UO = 3; -- fica com o id 13

-- Dá mais histórico ao documento 13 (usado nos exemplos de 2.1, 2.2 e 2.6)
EXEC [proc].sp_MudarEstadoDocumento @Id_Documento = 13, @Id_Estado_Novo = 2, @Id_Utilizador = 3, @Observacoes = N'Enviado para validação';
EXEC [proc].sp_MudarEstadoDocumento @Id_Documento = 13, @Id_Estado_Novo = 3, @Id_Utilizador = 3, @Observacoes = N'Validado, segue para aprovação';

-- Demonstração dos procedures de Fatura e Certidão (Ex. 2.6 e 2.7); UO 4 para não alterar as listagens da Financeira/Jurídico
EXEC [proc].sp_RegistarFatura
     @Descricao = N'Fatura de Fornecedor L', @Origem = N'Email', @Id_Utilizador = 9,
     @NIPC_Vendedor = '503456789', @NIF_Comprador = '509876543',
     @Data_Fatura = '2026-12-01', @Valor_Total = 1250.00, @Id_UO = 4; -- fica com o id 14

EXEC [proc].sp_RegistarCertidao
     @Descricao = N'Certidão de Entidade M', @Origem = N'Portal Web', @Id_Utilizador = 9,
     @Nome_Certidao = N'Certidão Comercial', @Data_Expiracao = '2027-06-30', @Id_UO = 4; -- fica com o id 15
GO

-- 1.2: o documento 12 "entrou" há 45 dias, para a vista dos últimos 30 dias mostrar a diferença.
-- Recua-se também o histórico e as notificações desse documento, para ficarem coerentes com a inserção.
-- 2.4: pelo menos 1 documento confidencial (documentos 5 e 7).
-- Tudo na mesma transação.
BEGIN TRY
    BEGIN TRANSACTION;

    UPDATE doc.Documento SET DataHoraInsercao = DATEADD(DAY, -45, DataHoraInsercao) WHERE Id_Documento = 12;
    UPDATE doc.HistoricoEstado SET Data_Hora = DATEADD(DAY, -45, Data_Hora) WHERE Id_Documento = 12;
    UPDATE doc.Notificacao SET Data_Hora_Envio = DATEADD(DAY, -45, Data_Hora_Envio),
     Data_Limite = DATEADD(DAY, -45, Data_Limite) WHERE Id_Documento = 12;

    UPDATE doc.Documento SET Confidencial = 1 WHERE Id_Documento IN (5, 7);

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT 'Erro na preparação dos dados da Etapa 3: ' + ERROR_MESSAGE();
END CATCH
GO

-- VIEWS
-- Ex. 1.1 Documentos em estado Arquivado
CREATE VIEW doc.vw_DocumentosArquivados AS
SELECT d.Id_Documento, d.Descricao, t.Nome AS Tipo, uo.Nome AS UO, d.DataHoraInsercao
FROM doc.Documento d
JOIN ref.Estado e ON e.Id_Estado = d.Id_Estado_Atual
JOIN ref.TipoDocumento t ON t.Id_Tipo_Documento = d.Id_Tipo_Documento
LEFT JOIN ref.UnidadeOrganica uo ON uo.Id_UO = d.Id_UO
WHERE e.Nome = N'Arquivado' AND d.Hiden = 0;
GO
SELECT * FROM doc.vw_DocumentosArquivados; -- documentos 1 e 3
GO

-- Ex. 1.2 Documentos inseridos nos últimos 30 dias (a data é automática, não vem do utilizador)
CREATE VIEW doc.vw_DocumentosUltimos30Dias AS
SELECT d.Id_Documento, d.Descricao, d.DataHoraInsercao, e.Nome AS Estado
FROM doc.Documento d
JOIN ref.Estado e ON e.Id_Estado = d.Id_Estado_Atual
WHERE d.DataHoraInsercao >= DATEADD(DAY, -30, SYSDATETIME()) AND d.Hiden = 0;
GO
SELECT * FROM doc.vw_DocumentosUltimos30Dias ORDER BY DataHoraInsercao; -- o documento 12 (há 45 dias) não aparece
GO

-- Ex. 1.3 Documentos do tipo Certidão de Nascimento
CREATE VIEW doc.vw_CertidoesNascimento AS
SELECT d.Id_Documento, d.Descricao, e.Nome AS Estado, d.DataHoraInsercao
FROM doc.Documento d
JOIN ref.TipoDocumento t ON t.Id_Tipo_Documento = d.Id_Tipo_Documento
JOIN ref.Estado e ON e.Id_Estado = d.Id_Estado_Atual
WHERE t.Nome = N'Certidão de Nascimento' AND d.Hiden = 0;
GO
SELECT * FROM doc.vw_CertidoesNascimento; -- documento 13
GO

-- Ex. 1.4 Documentos atualmente a cargo do Departamento Financeiro
CREATE VIEW doc.vw_DocumentosDepartamentoFinanceiro AS
SELECT d.Id_Documento, d.Descricao, t.Nome AS Tipo, e.Nome AS Estado
FROM doc.Documento d
JOIN ref.UnidadeOrganica uo ON uo.Id_UO = d.Id_UO
JOIN ref.TipoDocumento t ON t.Id_Tipo_Documento = d.Id_Tipo_Documento
JOIN ref.Estado e ON e.Id_Estado = d.Id_Estado_Atual
WHERE uo.Nome = N'Departamento Financeiro' AND d.Hiden = 0;
GO
SELECT * FROM doc.vw_DocumentosDepartamentoFinanceiro; -- documentos 1, 7 e 10
GO

-- FUNÇÕES
-- Ex. 2.1 Histórico completo de um documento (pela chave Id_Documento)
CREATE FUNCTION doc.fn_HistoricoDocumento (@Id_Documento INT)
RETURNS TABLE
AS RETURN
(
    SELECT h.Id_Historico, h.Id_Documento,
           ea.Nome AS Estado_Anterior, en.Nome AS Estado_Novo,
           h.Data_Hora, u.Nome AS Efetuado_Por, h.Observacoes
    FROM doc.HistoricoEstado h
    JOIN ref.Estado en ON en.Id_Estado = h.Id_Estado_Novo
    LEFT JOIN ref.Estado ea ON ea.Id_Estado = h.Id_Estado_Anterior
    JOIN ref.Utilizador u ON u.Id_Utilizador = h.Id_Utilizador
    WHERE h.Id_Documento = @Id_Documento
);
GO
SELECT * FROM doc.fn_HistoricoDocumento(13) ORDER BY Data_Hora, Id_Historico;
GO

-- Ex. 2.2 Último estado de um documento (pela chave). Se ainda não tiver histórico, usa o estado atual
CREATE FUNCTION doc.fn_UltimoEstado (@Id_Documento INT)
RETURNS NVARCHAR(100)
AS
BEGIN
    DECLARE @Estado NVARCHAR(100);

    SELECT TOP (1) @Estado = e.Nome
    FROM doc.HistoricoEstado h
    JOIN ref.Estado e ON e.Id_Estado = h.Id_Estado_Novo
    WHERE h.Id_Documento = @Id_Documento
    ORDER BY h.Data_Hora DESC, h.Id_Historico DESC;

    IF @Estado IS NULL
        SELECT @Estado = e.Nome
        FROM doc.Documento d
        JOIN ref.Estado e ON e.Id_Estado = d.Id_Estado_Atual
        WHERE d.Id_Documento = @Id_Documento;

    RETURN @Estado;
END;
GO
SELECT doc.fn_UltimoEstado(13) AS Ultimo_Estado_Doc13, doc.fn_UltimoEstado(1) AS Ultimo_Estado_Doc1;
GO

-- Ex. 2.3 Número total de documentos em cada estado (inclui estados com 0 documentos)
CREATE FUNCTION doc.fn_ContagemPorEstado ()
RETURNS TABLE
AS RETURN
(
    SELECT e.Id_Estado, e.Nome AS Estado, COUNT(d.Id_Documento) AS Total_Documentos
    FROM ref.Estado e
    LEFT JOIN doc.Documento d ON d.Id_Estado_Atual = e.Id_Estado AND d.Hiden = 0
    GROUP BY e.Id_Estado, e.Nome
);
GO
SELECT * FROM doc.fn_ContagemPorEstado() ORDER BY Id_Estado;
GO

-- PROCEDIMENTOS
-- Ex. 2.4 Lista de todos os documentos Confidenciais
CREATE PROCEDURE [proc].sp_DocumentosConfidenciais
AS
BEGIN
    SELECT d.Id_Documento, d.Descricao, t.Nome AS Tipo, uo.Nome AS UO, e.Nome AS Estado
    FROM doc.Documento d
    JOIN ref.TipoDocumento t ON t.Id_Tipo_Documento = d.Id_Tipo_Documento
    JOIN ref.Estado e ON e.Id_Estado = d.Id_Estado_Atual
    LEFT JOIN ref.UnidadeOrganica uo ON uo.Id_UO = d.Id_UO
    WHERE d.Confidencial = 1 AND d.Hiden = 0
    ORDER BY d.Id_Documento;
END;
GO
EXEC [proc].sp_DocumentosConfidenciais; -- documentos 5 e 7
GO

-- Ex. 2.5 Documentos a cargo do Departamento Jurídico, com o estado dado pela função 2.2
CREATE PROCEDURE [proc].sp_DocumentosJuridico
AS
BEGIN
    SELECT d.Id_Documento, d.Descricao, doc.fn_UltimoEstado(d.Id_Documento) AS Estado
    FROM doc.Documento d
    JOIN ref.UnidadeOrganica uo ON uo.Id_UO = d.Id_UO
    WHERE uo.Nome = N'Departamento Jurídico' AND d.Hiden = 0
    ORDER BY d.Id_Documento;
END;
GO
EXEC [proc].sp_DocumentosJuridico; -- documentos 2 e 5
GO

-- Ex. 2.6 Número total de ações do histórico de um documento (pela chave)
CREATE PROCEDURE [proc].sp_ContarAcoesHistorico
    @Id_Documento INT
AS
BEGIN
    SELECT @Id_Documento AS Id_Documento, COUNT(*) AS Total_Acoes
    FROM doc.HistoricoEstado
    WHERE Id_Documento = @Id_Documento;
END;
GO
EXEC [proc].sp_ContarAcoesHistorico @Id_Documento = 13; -- 3 ações: registo + 2 mudanças de estado
GO

-- TRIGGER
-- Ex. 3.1 Apagar um documento não o apaga: marca Hiden = 1 (sem avisar o utilizador)
CREATE TRIGGER doc.tr_Documento_NaoApagar
ON doc.Documento
INSTEAD OF DELETE
AS
BEGIN
    UPDATE d SET d.Hiden = 1
    FROM doc.Documento d
    JOIN deleted x ON x.Id_Documento = d.Id_Documento;
END;
GO

-- Teste: o documento 11 "desaparece" das vistas e funções mas continua na tabela
SELECT Id_Documento, Descricao, Hiden FROM doc.Documento WHERE Id_Documento = 11; -- Hiden = 0
GO
BEGIN TRY
    BEGIN TRANSACTION;
    DELETE FROM doc.Documento WHERE Id_Documento = 11;
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    PRINT 'Erro no teste do trigger: ' + ERROR_MESSAGE();
END CATCH
GO
SELECT Id_Documento, Descricao, Hiden FROM doc.Documento WHERE Id_Documento = 11; -- continua lá, com Hiden = 1
GO

