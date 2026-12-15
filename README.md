# Document Management System (DMS) — SQL Server

Conceptual, logical, and physical design of a relational database in **Microsoft SQL Server (T-SQL)** for a **Document Management System (DMS)**, covering document lifecycle management, workflow routing, state auditing, and notifications.

**Authors:** Alexandre Sousa and Pedro Nora

---

## Database Architecture

The physical model organizes **14 tables** across **3 functional schemas** (`ref`, `proc`, and `doc`):

| Schema | Tables | Purpose |
|---|---|---|
| `ref` | `TipoDocumento`, `Estado`, `UnidadeOrganica`, `Utilizador` | Reference catalogs, initial/final workflow states, and organizational hierarchy. |
| `proc` | `CampoReferencia`, `Processo`, `RegraEncaminhamento`, `AcaoRegra` | Dynamic metadata definitions, predefined workflows, routing rules, and deadline escalation. |
| `doc` | `Documento`, `Fatura`, `Certidao`, `ValorCampo`, `HistoricoEstado`, `Notificacao` | Core document entity, ISA specializations, OCR/manual field values, state audit logs, and alerts. |

---

## Implemented T-SQL Features

- **Data Integrity & Constraints:** Primary, foreign, and unique keys, `CHECK` constraints (NIF/NIPC format validation, dates, mutually exclusive initial/final states, and physical archive pairing), a filtered unique index (`UQ_Documento_Referencia`), and `AFTER INSERT, UPDATE` triggers enforcing disjoint specialization for `Fatura` and `Certidao`.
- **Transactions & Stored Procedures:** Atomic stored procedures using `BEGIN TRANSACTION` and `TRY/CATCH` (`sp_RegistarDocumento`, `sp_RegistarFatura`, `sp_RegistarCertidao`, and `sp_MudarEstadoDocumento`) to keep document records and `HistoricoEstado` consistent.
- **Reporting Views & Functions:**
  - **Views:** `vw_DocumentosArquivados`, `vw_DocumentosUltimos30Dias`, `vw_CertidoesNascimento`, and `vw_DocumentosDepartamentoFinanceiro`.
  - **Functions:** `fn_HistoricoDocumento` (inline table-valued), `fn_UltimoEstado` (scalar), and `fn_ContagemPorEstado` (table-valued).
- **Operational Procedures & Soft Delete:**
  - **Procedures:** `sp_DocumentosConfidenciais`, `sp_DocumentosJuridico`, and `sp_ContarAcoesHistorico`.
  - **Logical Deletion (`INSTEAD OF DELETE`):** Trigger `tr_Documento_NaoApagar` intercepts deletions on `doc.Documento` and sets `Hiden = 1` instead of removing rows physically.

---

## Repository Structure

```text
├── diagrams/
│   ├── ER_Chen_drawio.jpg           # Entity-Relationship Diagram (Chen Notation)
│   └── Modelo_Fisico_drawio.jpg     # Physical Data Model
├── docs/
│   └── Identificacao_entidades.pdf  # Entity definitions and modeling notes (in Portuguese)
├── sql/
│   └── BD26_GrupoAN_P3.sql          # Complete T-SQL script (schema, seed data, objects, and tests)
├── .gitignore
└── README.md
```

---

## How to Run

1. Open a **Microsoft SQL Server** instance (local, Docker, or GitHub Codespaces).
2. Load and execute `sql/BD26_GrupoAN_P3.sql`.
3. The script recreates the `projeto` database, creates schemas, tables, and programmable objects, loads sample data, and runs verification queries.

---

*Academic project developed for the Databases course at Universidade Lusófona.*
