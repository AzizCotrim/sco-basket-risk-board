---
phase: 01-sco-spike
verified: 2026-12-01T00:40:00Z
status: passed
score: 3/3 must-haves verified
covered_files: [".planning/phases/01-sco-spike/01-01-PLAN.md", ".planning/phases/01-sco-spike/01-01-SUMMARY.md", ".planning/phases/01-sco-spike/01-02-PLAN.md", ".planning/phases/01-sco-spike/01-02-SUMMARY.md", ".planning/phases/01-sco-spike/01-03-PLAN.md", ".planning/phases/01-sco-spike/01-03-SUMMARY.md", ".planning/phases/01-sco-spike/01-04-PLAN.md", ".planning/phases/01-sco-spike/01-04-SUMMARY.md", ".planning/phases/01-sco-spike/01-05-PLAN.md", ".planning/phases/01-sco-spike/01-05-SUMMARY.md", "scripts/remap_dataset.py"]
covered_digest: "v4:sha256:e15e524bbe950bd587af7187642b9da36297b26363ec2f9627aaa788b2f0b8cc"
behavior_unverified: 0
overrides_applied: 0
---

# Fase 1: SCO Spike - Relatório de Verificação

**Objetivo da fase:** As the developer, I want to drive SCO issues, lots and BOM from ObjectScript, so that later phases build on verified SCO APIs.
**Verificado em:** 2026-12-01
**Status:** passed
**Re-verificação:** Não, verificação inicial
**Modo:** mvp (o objetivo está no formato User Story; o resultado "later phases build on verified SCO APIs" é verificado como evidência + notas, que é o que a fase promete: não há código de produto nesta fase)

## Goal Achievement

### Verdades observáveis (Success Criteria do ROADMAP + must_haves dos PLANs)

| # | Verdade | Status | Evidência |
|---|---------|--------|-----------|
| 1 | Uma chamada ObjectScript cria uma issue SCO, uma segunda atualiza e uma terceira fecha; cada mudança visível no SCO; campos documentados para a Fase 2 (SPK-01) | VERIFIED | Reexecutei `bash build/spike/issue-lifecycle.sh` ao vivo: saiu com `LIFECYCLE-OK`, EXIT=0. Create (201) -> UpdateIssue severity 4 (200, parcial) -> CloseIssue (200, status=closed, resolutionType=manual) -> close por UpdateIssue (noLongerValid) -> reabertura -> delete; cada passo relido por SQL, REST SCO e Workbench (`@@REST`/`@@WB`). Depois `bash build/spike/issue-readback.sh 0` -> `prefix=0 source=0 total=0`; contagem direta `SC_Data.Issue` = 0 linhas. Campos documentados em `SPK-01-issue-lifecycle.md`, `SPK-01-issue-fields.md`, `SPK-01-issue-payload.md`. |
| 2 | De ObjectScript é possível listar lotes de `SC_Data.ProductInventory` e componentes de `SC_Data.BOM`, e as contagens batem com os CSVs (SPK-02) | VERIFIED | `bash build/spike/lots-bom-check.sh`: `ProductInventory db=120 csv=120 ok`, `BOM db=39 csv=39 ok`, `lots PART001 db=8 csv=8`, `bom PROD002 db=4 csv=4`, `SPK-02-OK`, EXIT=0. `lots-bom.cos` usa `%SQL.Statement` `%Prepare` com `?` e `%Execute(valor)` (SQL parametrizado). Relatório D-11 em `SPK-02-lots-bom.md`. |
| 3 | Após carregar o dataset remapeado, cada tabela `SC_Data` tem a mesma contagem de linhas do CSV e nenhuma coluna foi perdida silenciosamente (remap checado contra o schema real) (SPK-03) | VERIFIED | `python3 build/spike/verify_dataset.py build/sco-data/basketrisk` -> 17 tabelas, todas `rows db=N csv=N` e `headers=N/N`, `VERIFY-OK tables=17`, EXIT=0. O mesmo verificador contra `dataset/` cru sai com exit 1 (capaz de falhar). `build/sco-data/basketrisk` tem 17 arquivos; `build/workbench.override.yml` monta `build/sco-data` em `/sample-data` e o container Workbench enxerga `basketrisk` com `SAMPLE_DATA_DIR=/sample-data`. Ressalva abaixo sobre carga em tabela vazia. |

### Must_haves adicionais dos PLANs (verificados)

| Plano | Verdade | Status | Evidência |
|-------|---------|--------|-----------|
| 01-01 | Runner falha (exit != 0) em erro IRIS/STEP-FAIL/ausência de SCRIPT-END; 0 linhas `BasketRisk-spike-*` após cada execução | VERIFIED | `run-cos.sh` usado com sucesso em todas as execuções acima (`SCRIPT-END` presente); readback final 0. |
| 01-02 | Tabela com 21 colunas de `SC_Data.Issue` (D-04) | VERIFIED | `INFORMATION_SCHEMA.COLUMNS` ao vivo retorna 21 colunas; `SPK-01-issue-fields.md` tem 21 linhas numeradas 1-21 com quem preenche, valor usado, valores aceitos e efeito SCO. |
| 01-02 | Bandas de severity/urgency registradas sem decidir mapeamento alert/critical | VERIFIED | Seção "Severity and urgency as the Workbench shows them"; handoff pergunta 1 deixa a direção para o autor. |
| 01-02 | Limites de tamanho de description/issueData/resolutionNote registrados (D-03) | VERIFIED | `SPK-01-issue-payload.md` (128/512/512, recusa 400 `ERROR #9406`, payload de 8861 caracteres). |
| 01-02 | `SC_Data.Issue` termina com 0 linhas (D-02) | VERIFIED | Confirmado por mim: 0 linhas antes e depois da minha reexecução do lifecycle. |
| 01-03 | Relatório D-11 só por SQL; Embedded Python roda (D-10) | VERIFIED | `SPK-02-lots-bom.md` seção D-11. `bash build/spike/run-cos.sh build/spike/embedded-python.cos` reexecutado: `version=3.12.3`, `sqrt16=4`, `STEP-OK python`. Nenhuma classe criada no namespace. |
| 01-04 | Verificador triplo, drops list explícita, saída em `build/sco-data/basketrisk`, `dataset/` intacto | VERIFIED | Verificador passa/falha como descrito; `SPK-03-remap-verify.md` lista 2 drops (`ImageUrl`, `Type`) com motivo; `git status` sem mudança em `dataset/` ou `scripts/`. |
| 01-05 | Carga lê `build/sco-data` via override fora de `sco-workbench/`; wipe só se HEADER_MAP mudou | VERIFIED | Override presente e ativo no container; `HEADER_MAP changed: no` e nenhum wipe; `sco-workbench/` e `sco-ce-setup/` são gitignored e `git status` limpo. |
| 01-05 | `SPK-handoff.md` indexa achados e lista perguntas abertas sem respondê-las | VERIFIED | 7 notas indexadas, 15 perguntas abertas ao autor, nenhuma respondida pelo executor. |

**Score:** 3/3 verdades do ROADMAP verificadas (0 present, behavior-unverified).

### Artefatos obrigatórios

| Artefato | Esperado | Status | Detalhes |
|----------|----------|--------|----------|
| `build/spike/run-cos.sh`, `issue-readback.sh`, `issue-tracer.sh`, `issue-lifecycle.sh`, `issue-final-gate.sh` | Scripts de SPK-01 | VERIFIED | Existem, substantivos, executados com sucesso (gitignored por D-09) |
| `build/spike/lots-bom-check.sh`, `lots-bom.cos`, `embedded-python.cos` | SPK-02 / D-10 | VERIFIED | Executados com sucesso |
| `build/spike/verify_dataset.py`, `schema-dump.cos` | SPK-03 | VERIFIED | Executados com sucesso |
| `build/sco-data/basketrisk/` | 17 CSVs remapeados | VERIFIED | 17 arquivos |
| `build/workbench.override.yml` | Override de compose | VERIFIED | Contém `SAMPLE_DATA_DIR` e bind read-only |
| `SPK-01-issue-lifecycle.md`, `SPK-01-issue-fields.md`, `SPK-01-issue-payload.md`, `SPK-02-lots-bom.md`, `SPK-03-remap-verify.md`, `SPK-spike-notes.md`, `SPK-handoff.md` | Notas commitadas | VERIFIED | Todas presentes com as seções exigidas (`## Close routes compared`, `## D-11 integrity report`, `HEADER_MAP changed:`, `## Open questions for the author`, etc.) |

### Key Links

| De | Para | Via | Status |
|----|------|-----|--------|
| `issue-tracer.sh` / `issue-lifecycle.sh` | `run-cos.sh`, `issue-readback.sh` | chamadas diretas no script | WIRED (lifecycle executado) |
| `lots-bom-check.sh` | `run-cos.sh`, `dataset/productInventory.csv` | rodou, comparou 120 = 120 | WIRED |
| `verify_dataset.py` | `scripts/remap_dataset.py`, `run-cos.sh` | importa HEADER_MAP, roda schema-dump | WIRED (execução ok) |
| `workbench.override.yml` | `build/sco-data/basketrisk` | bind mount; `ls /sample-data` no container mostra `basketrisk` | WIRED |

### Data-Flow Trace (Level 4)

Não aplicável como renderização de UI; os "dados" são leituras SQL ao vivo. Contagens vêm de `SC_Data.*` reais e são comparadas com os CSVs de `dataset/` (fonte independente), nada hardcoded.

### Behavioral Spot-Checks

| Comportamento | Comando | Resultado | Status |
|---------------|---------|-----------|--------|
| Ciclo de vida completo de issue + limpeza | `bash build/spike/issue-lifecycle.sh` | `LIFECYCLE-OK`, EXIT=0, cubo 0 | PASS |
| Readback limpo | `bash build/spike/issue-readback.sh 0` | `total=0` | PASS |
| Lotes/BOM vs CSV | `bash build/spike/lots-bom-check.sh` | `SPK-02-OK` | PASS |
| Dataset remapeado vs schema vivo | `python3 build/spike/verify_dataset.py build/sco-data/basketrisk` | `VERIFY-OK tables=17` | PASS |
| Verificador consegue falhar | `python3 build/spike/verify_dataset.py dataset` | exit 1 | PASS |
| Embedded Python | `bash build/spike/run-cos.sh build/spike/embedded-python.cos ep` | 3.12.3, sqrt16=4 | PASS |
| 21 colunas e 0 linhas em `SC_Data.Issue` | SQL ao vivo | `ISSUE-COLS=21`, `ISSUE-ROWS=0` | PASS |

### Probe Execution

Nenhum probe `scripts/*/tests/probe-*.sh` declarado ou existente; os scripts de `build/spike/` foram tratados como evidência e executados acima.

### Requirements Coverage

| Requisito | Plano(s) | Descrição | Status | Evidência |
|-----------|----------|-----------|--------|-----------|
| SPK-01 | 01-01, 01-02 | Criar, atualizar e fechar issue SCO de ObjectScript, com campos registrados | SATISFIED | Lifecycle reexecutado; tabela de 21 colunas |
| SPK-02 | 01-03 | Ler lotes (`ProductInventory`) e BOM de ObjectScript | SATISFIED | `lots-bom-check.sh` OK |
| SPK-03 | 01-04, 01-05 | Dataset carrega sem perda silenciosa de colunas; contagens comparadas aos CSVs | SATISFIED | Verificador 17/17; 2 drops explícitos |

Requisitos órfãos: nenhum. REQUIREMENTS.md mapeia apenas SPK-01..03 à Fase 1 e todos aparecem nos PLANs.

### Anti-Patterns

Arquivos modificados na fase são só `.planning/*.md` (commitados) e `build/` (gitignored). Varredura de TBD/FIXME/XXX nos arquivos de notas: nenhum marcador sem referência encontrado que bloqueie. Nenhum código em `src/` e nenhuma mudança em `scripts/remap_dataset.py` (conforme D-09). `git status`: apenas `.planning/config.json` (M) e `.planning/state.json` (??), que não devem ser commitados, conforme orientação.

### Ressalvas (WARNING, não bloqueiam)

1. **Carga em tabela vazia não exercitada.** `HEADER_MAP` não mudou, então nenhum wipe rodou (D-08 permite) e todas as linhas da carga a partir de `build/sco-data` foram ignoradas por `uid` já existente. A igualdade do conteúdo vivo com os CSVs remapeados (contagem de linhas e de não vazios por coluna, D-07) foi provada; a inserção a partir de `build/sco-data` em tabela vazia não. O handoff registra isso como pergunta 5 ao autor; fica para o bootstrap da Fase 6 (PKG-01).
2. **Override do Workbench ativo.** Enquanto ativo, o Workbench lista só `basketrisk` e não oferece o conjunto `CrunchCo Holiday Rush` (handoff, pergunta 6, comando de reversão em `SPK-03-remap-verify.md`).
3. **Visual do payload no Workbench não visto** (pergunta 8): como a página Issue Management mostra 500 caracteres em `issueData`. Não é must-have; o roadmap pede os campos escritos para a Fase 2.
4. **Padrão D-09:** as notas commitadas contêm linhas ObjectScript coladas (pergunta 3 ao autor); os scripts continuam não commitados.

### Human Verification Required

Nenhum item bloqueante. Decisões do autor (15 perguntas em `SPK-handoff.md`, p.ex. direção de severity, impactedObject de uma issue de umidade, limite de 512 caracteres para ISS-03) são insumos para a Fase 2, não falhas desta fase.

### Gaps Summary

Sem gaps. O objetivo da fase (evidência verificada das APIs SCO de issue, lotes e BOM, e do dataset, para as fases seguintes projetarem a partir dela) foi alcançado e reexecutado ao vivo; `SC_Data.Issue` ficou em 0 linhas e `sco-workbench/`, `sco-ce-setup/` e `dataset/` não foram alterados.

---

_Verificado: 2026-12-01_
_Verificador: Claude (gsd-verifier)_
