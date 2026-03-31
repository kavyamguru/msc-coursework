# Web_Bioinformatics_Tool

PHP/MySQL bioinformatics web application for sequence retrieval, conservation analysis, and motif scanning.

## Objective
Provide a user-friendly interface for common protein-sequence analysis tasks while preserving reproducible backend logic.

## Core Features
- Protein sequence retrieval by family and taxonomy
- Sequence comparison/alignment workflows
- Conservation and motif/domain scanning
- Example dataset exploration
- User login and saved-job revisit functionality

## Technical Stack
- PHP (modular feature pages)
- MySQL (PDO-backed persistence)
- Python + shell helpers for processing
- EMBOSS / alignment tool integrations

## Repository Structure
- `src/` — web app pages, feature modules, styles
- `docs/` — coursework planning documentation
- `database/` — schema and example dataset SQL

## Typical Workflow
1. Select protein family and target taxonomy
2. Retrieve sequences
3. Run alignment/conservation analysis
4. Perform motif scan and inspect outputs
5. Save and revisit analysis jobs

## Why this matters
This project demonstrates practical scientific-software skills valued in bioinformatics teams:
- full-stack tool delivery
- integration of analysis utilities into usable interfaces
- persistence, traceability, and user-centric workflow design
