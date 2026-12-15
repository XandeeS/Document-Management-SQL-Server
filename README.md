# Document Management System (DMS) — SQL Server

Conceptual, logical, and physical design of a relational database in **Microsoft SQL Server (T-SQL)** for a **Document Management System (SGD / DMS)**, developed for the **Databases** course (2026/2027) at **Universidade Lusófona**.

**Authors (Group AN):** Alexandre Sousa (`a22405223`) and Pedro Nora (`a22405827`)

---

## Database Architecture

The physical model organizes **14 tables** across **3 functional schemas** (`ref`, `proc`, and `doc`), supporting the complete document lifecycle, routing rules, state history tracking, and notifications:

| Schema | Tables | Purpose |
|---|---|---|
| `ref` | `TipoDocumento`, `Estado`, `UnidadeOrganica`, `Utilizador` | Reference lookups, initial/final workflow states, and organizational hierarchy. |
| `proc` | `CampoReferencia`, `Processo`, `RegraEncaminhamento`, `AcaoRegra` | Dynamic metadata definitions, predefined workflows, routing rules, and deadline escalation. |
| `doc` | `Documento`, `Fatura`, `Certidao`, `ValorCampo`, `HistoricoEstado`, `Notificacao` | Core document entity, ISA specializations, OCR/manual field values, state audit logs, and alerts. |

---

## Implemented T-SQL Features

- **Data Integrity & Constraints (Stage 1):** Primary, foreign, and unique keys, `CHECK` constraints (NIF/NIPC format validation, dates, mutually exclusive initial/final states, and physical archive pairing), a filtered unique index (`UQ_Documento_Referencia`), and `AFTER INSERT, UPDATE` triggers enforcing disjoint specialization for `Fatura` and `Certidao`.
- **Transactions & Stored Procedures (Stage 2):** Atomic procedures using `BEGIN TRANSACTION` and `TRY/CATCH` (`sp_RegistarDocumento`, `sp_RegistarFatura`, `sp_RegistarCertidao`, and `sp_MudarEstadoDocumento`) to guarantee consistency between document updates and `HistoricoEstado` records.
- **Views, Functions & Logical Deletion (Stage 3):**
  - **Views:** `vw_DocumentosArquivados`, `vw_DocumentosUltimos30Dias`, `vw_CertidoesNascimento`, and `vw_DocumentosDepartamentoFinanceiro`.
  - **Functions:** `fn_HistoricoDocumento` (inline table-valued), `fn_UltimoEstado` (scalar), and `fn_ContagemPorEstado` (table-valued).
  - **Query Procedures:** `sp_DocumentosConfidenciais`, `sp_DocumentosJuridico`, and `sp_ContarAcoesHistorico`.
  - **Soft Delete (`INSTEAD OF DELETE`):** Trigger `tr_Documento_NaoApagar` prevents physical deletion in `doc.Documento`, setting `Hiden = 1` instead.

---

## Repository Structure

```text
├── diagrams/
│   ├── ER_Chen_drawio.jpg           # Entity-Relationship Diagram (Chen Notation)
│   └── Modelo_Fisico_drawio.jpg     # Physical Data Model
├── docs/
│   └── Identificacao_entidades.pdf  # Entity definitions and modeling decisions (in Portuguese)
├── sql/
│   └── BD26_GrupoAN_P3.sql          # Full T-SQL script (DDL, seed data, programmable objects, and tests)
├── .gitignore
└── README.md
