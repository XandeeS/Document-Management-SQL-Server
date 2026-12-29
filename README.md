# Document Management System (DMS) — SQL Server

A relational database that keeps track of an organization's documents, such as invoices and certificates: what they are, what state they are in, and who changed them and when. Designed from the conceptual model to the implementation in **Microsoft SQL Server (T-SQL)**.

**Authors:** Alexandre Sousa and Pedro Nora

![Physical data model](diagrams/Modelo_Fisico_drawio.png)

---

## Database Architecture

The physical model organizes **14 tables** across **3 functional schemas** (`ref`, `proc`, and `doc`):

| Schema | Tables | Purpose |
|---|---|---|
| `ref` | `TipoDocumento`, `Estado`, `UnidadeOrganica`, `Utilizador` | Reference catalogs, initial/final workflow states, and organizational hierarchy. |
| `proc` | `CampoReferencia`, `Processo`, `RegraEncaminhamento`, `AcaoRegra` | Metadata definitions, workflows, routing rules, and deadline escalation (data model only). |
| `doc` | `Documento`, `Fatura`, `Certidao`, `ValorCampo`, `HistoricoEstado`, `Notificacao` | Core document entity, specializations, field values, state audit logs, and alerts. |

---

## Implemented T-SQL Features

- **Data integrity and constraints:** Primary, foreign, and unique keys, `CHECK` constraints (NIF/NIPC format, dates, mutually exclusive initial/final states, and physical archive pairing), a filtered unique index (`UQ_Documento_Referencia`), and `AFTER INSERT, UPDATE` triggers enforcing disjoint specialization for `Fatura` and `Certidao`.
- **Transactions and stored procedures:** Atomic procedures using `BEGIN TRANSACTION` and `TRY/CATCH` (`sp_RegistarDocumento`, `sp_RegistarFatura`, `sp_RegistarCertidao`, and `sp_MudarEstadoDocumento`) to keep document records and `HistoricoEstado` consistent.
- **Reporting views:** `vw_DocumentosArquivados`, `vw_DocumentosUltimos30Dias`, `vw_CertidoesNascimento`, and `vw_DocumentosDepartamentoFinanceiro`.
- **Functions:** `fn_HistoricoDocumento` (inline table-valued), `fn_UltimoEstado` (scalar), and `fn_ContagemPorEstado` (table-valued).
- **Operational procedures:** `sp_DocumentosConfidenciais`, `sp_DocumentosJuridico`, and `sp_ContarAcoesHistorico`.
- **Soft delete:** The `INSTEAD OF DELETE` trigger `tr_Documento_NaoApagar` intercepts deletions on `doc.Documento` and sets `Hiden = 1` instead of removing rows.

---

## Repository Structure

```text
├── diagrams/
│   ├── ER_Chen_drawio.png           # Entity-Relationship Diagram (Chen notation)
│   └── Modelo_Fisico_drawio.png     # Physical data model
├── docs/
│   └── Identificação_entidades.pdf  # Entity definitions and modeling notes (in Portuguese)
├── sql/
│   └── document_management.sql      # Complete T-SQL script (schema, seed data, objects, and tests)
├── .gitignore
└── README.md
```

---

## How to Run

1. Open a **Microsoft SQL Server** instance (local, Docker, or GitHub Codespaces).
2. Load and execute `sql/document_management.sql`.
3. The script recreates the `projeto` database, creates schemas, tables, and programmable objects, loads sample data, and runs verification queries.

> **Warning:** the script drops and recreates any existing database named `projeto`.

---

## Known Limitations and Next Steps

- Routing rules and deadline escalation are modeled in the schema but not automated yet.
- Notifications are sample data; no process generates them.
- `Confidencial` is a flag and does not restrict access.
- Some history and listing queries still return soft-deleted documents.
