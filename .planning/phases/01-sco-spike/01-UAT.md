---
status: complete
phase: 01-sco-spike
source: [01-01-SUMMARY.md, 01-02-SUMMARY.md, 01-03-SUMMARY.md, 01-04-SUMMARY.md, 01-05-SUMMARY.md]
started: 2026-12-01T19:10:00Z
updated: 2026-12-01T19:21:16.389Z
---

## Current Test

[testing complete]

## Tests

### 1. Ciclo de vida de issues a partir de ObjectScript
expected: Criar, atualizar, fechar (duas rotas), reabrir e apagar uma issue pelo ObjectScript funciona e SC_Data.Issue termina com 0 linhas.
result: pass
source: automated
coverage_id: SPK-01
evidence: issue-tracer.sh terminou em TRACER-OK e issue-lifecycle.sh em LIFECYCLE-OK; issue-readback.sh 0 deu total=0 e cubo com 0 fatos (reexecutado em 2026-12-01 depois de religar os containers).

### 2. Lotes e BOM lidos do ObjectScript batem com os CSVs
expected: ProductInventory e BOM lidos por SQL parametrizado têm as mesmas contagens dos CSVs.
result: pass
source: automated
coverage_id: SPK-02
evidence: ProductInventory 120=120, BOM 39=39, PART001 8 lotes, PROD002 4 componentes; SPK-02-OK.

### 3. Dataset remapeado confere com o SC_Data vivo
expected: Cabeçalhos, contagens de linhas e colunas não vazias das 17 tabelas batem com o banco, e a lista de colunas descartadas é explícita.
result: pass
source: automated
coverage_id: SPK-03
evidence: verify_dataset.py terminou com VERIFY-OK tables=17; HEADER_MAP changed: no; descartadas ImageUrl e Type.

### 4. Embedded Python roda no container
expected: Uma chamada em Python incorporado devolve um valor para o ObjectScript.
result: pass
source: automated
coverage_id: D-10
evidence: Python 3.12.3, sqrt16=4, sqrt16-ok=1.

### 5. Issue de demonstração legível no Workbench
expected: Uma issue com descrição de 120 caracteres e issueData de 500 caracteres aparece na página Issue Management do Workbench (http://localhost:3000) de forma legível: o texto quebra ou rola, sem cortar nem quebrar o layout, e o issueData (um JSON em texto) dá para ler.
result: pass
reported: "screenshot of the issue detail page (no text; read by the orchestrator, not typed by the user)"
observation: A página usa a description como título grande (os 120 caracteres quebram em 3 linhas) e mostra o issueData inteiro em DETAILS, quebrando linhas sem cortar nem romper o layout. O texto termina no meio ('{"item":"P' e '"exp":"2028-08-2') porque o demo foi recortado em 120 e 500 caracteres, não por corte da interface. Urgency aparece como "Not set".

### 6. Estado do Workbench com o override de dataset
expected: Você aceita que o Workbench só ofereça o conjunto basketrisk (o conjunto CrunchCo Holiday Rush some da lista enquanto o override estiver ativo), ou prefere reverter agora com o comando da seção "Load path" de SPK-03-remap-verify.md.
result: pass
reported: "pass (depois da recomendação de manter o override; reverter só se for usar o conjunto original pela interface ou antes de testar o bootstrap da Fase 6)"

## Summary

total: 6
passed: 6
issues: 0
pending: 0
skipped: 0
blocked: 0

## Gaps

[none yet]
