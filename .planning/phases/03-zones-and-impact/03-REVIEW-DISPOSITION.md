---
phase: 03
review: 03-REVIEW.md
titles: json
findings:
  - id: WR-01
    severity: warning
    disposition: fixed
    title: "Falha na última hora do replay nunca é repetida (a abertura de STORAGE cai nessa hora)"
  - id: WR-02
    severity: warning
    disposition: open
    title: "`ReplayUntil` (ou `Today`) recusado vira \"replay complete\" e mantém as issues do replay anterior"
  - id: WR-03
    severity: warning
    disposition: fixed
    title: "Vínculo lote-zona vazio ou desatualizado é publicado como \"no exposed soft lots\""
  - id: WR-04
    severity: warning
    disposition: open
    title: "Rerodar o setup com a produção ativa pode gravar impacto errado em uma issue"
  - id: WR-05
    severity: warning
    disposition: fixed
    title: "A lista de produtos soft tem tamanho fixo de 5 em duas consultas"
  - id: WR-06
    severity: warning
    disposition: open
    title: "Os comandos da seção \"Check\" do README falham com os defaults e não restauram a demo"
  - id: WR-07
    severity: warning
    disposition: open
    title: "Já defendido em outro lugar: guarda de `asOf` em `CreateNew`"
  - id: IN-01
    severity: info
    disposition: open
    title: "`Exposure.MostExposedLot` não tem chamador de produção"
  - id: IN-02
    severity: info
    disposition: open
    title: "`preview_cycle.py` é uma ferramenta de decisão já cumprida"
  - id: IN-03
    severity: info
    disposition: open
    title: "`setup_zones.sh` recarrega os dados mesmo quando o modelo falha"
  - id: IN-04
    severity: info
    disposition: open
    title: "`check_humidity.sh` não confere cestas, lojas nem o texto da manchete"
  - id: IN-05
    severity: info
    disposition: open
    title: "O gabarito de zonas não registra o hash das entradas"
  - id: IN-06
    severity: info
    disposition: open
    title: "Os testes dependem de um CSV gerado que `run_tests.sh` não gera"
  - id: IN-07
    severity: info
    disposition: open
    title: "Parte do conteúdo da issue não acompanha mudanças posteriores"
  - id: IN-08
    severity: info
    disposition: open
    title: "Comentário desatualizado sobre o gabarito"
open: 12
total: 15
recorded: 2026-12-03T12:05:15.699Z
---

# Phase 03: Code Review Disposition

| Finding | Severity | Disposition | Source |
|---------|----------|-------------|--------|
| WR-01 | warning | fixed | 04-02 |
| WR-02 | warning | open | - |
| WR-03 | warning | fixed | 04-01 |
| WR-04 | warning | open | - |
| WR-05 | warning | fixed | 04-01 |
| WR-06 | warning | open | - |
| WR-07 | warning | open | - |
| IN-01 | info | open | - |
| IN-02 | info | open | - |
| IN-03 | info | open | - |
| IN-04 | info | open | - |
| IN-05 | info | open | - |
| IN-06 | info | open | - |
| IN-07 | info | open | - |
| IN-08 | info | open | - |

Dispositions: `open` (recorded, not yet triaged), `fixed`, `skipped`, `deferred`.
Set `deferred` by hand and put the reason in the Source cell; both are preserved. A `|` in the reason is kept as prose and escaped on the next run.
Re-running the gate keeps every row it can. A row the current review no longer reports is kept and its Source cell flagged, so a finding does not leave this record silently. ONE exception: when a finding id is REUSED by a different finding, the earlier decision cannot keep a row — the id is taken — and it is dropped. A RECORDED decision (anything but `open`) is named on the console when that happens; a row still at `open` is replaced silently, because `open` records no decision to lose.
