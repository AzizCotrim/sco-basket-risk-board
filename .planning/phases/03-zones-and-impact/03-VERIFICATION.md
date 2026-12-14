---
phase: 03-zones-and-impact
verified: 2026-12-14T09:30:00Z
status: passed
score: 11/11 must-haves verified
covered_files:
  - .gitignore
  - .planning/phases/03-zones-and-impact/03-01-PLAN.md
  - .planning/phases/03-zones-and-impact/03-01-SUMMARY.md
  - .planning/phases/03-zones-and-impact/03-02-PLAN.md
  - .planning/phases/03-zones-and-impact/03-02-SUMMARY.md
  - .planning/phases/03-zones-and-impact/03-03-PLAN.md
  - .planning/phases/03-zones-and-impact/03-03-SUMMARY.md
  - .planning/phases/03-zones-and-impact/03-04-PLAN.md
  - .planning/phases/03-zones-and-impact/03-04-SUMMARY.md
  - .planning/phases/03-zones-and-impact/03-05-PLAN.md
  - .planning/phases/03-zones-and-impact/03-05-SUMMARY.md
  - .planning/phases/03-zones-and-impact/03-06-PLAN.md
  - .planning/phases/03-zones-and-impact/03-06-SUMMARY.md
  - .planning/phases/03-zones-and-impact/03-07-PLAN.md
  - .planning/phases/03-zones-and-impact/03-07-SUMMARY.md
  - .planning/phases/03-zones-and-impact/03-08-PLAN.md
  - .planning/phases/03-zones-and-impact/03-08-SUMMARY.md
  - README.md
  - data/humidity-expected.json
  - data/item-zones.csv
  - data/sensor-model.json
  - data/weather-replay.json
  - data/zone-expected.json
  - data/zones.csv
  - scripts/check_humidity.sh
  - scripts/gen_sensor_readings.py
  - scripts/humidity_oracle.py
  - scripts/preview_cycle.py
  - scripts/setup_zones.sh
  - scripts/test_check_humidity.py
  - scripts/test_sensor_readings.py
  - scripts/test_zone_oracle.py
  - scripts/zone_oracle.py
  - src/BasketRisk/Humidity/BoardState.cls
  - src/BasketRisk/Humidity/Exposure.cls
  - src/BasketRisk/Humidity/Impact.cls
  - src/BasketRisk/Humidity/Process.cls
  - src/BasketRisk/Humidity/SampleResponse.cls
  - src/BasketRisk/Humidity/Service.cls
  - src/BasketRisk/Humidity/Weather.cls
  - src/BasketRisk/Humidity/Zones.cls
  - src/BasketRisk/Issue/Details.cls
  - src/BasketRisk/Issue/Operation.cls
  - src/BasketRisk/Setup/DataModel.cls
  - src/BasketRisk/Setup/LotZone.cls
  - src/BasketRisk/Setup/Production.cls
  - src/BasketRisk/Setup/ZoneData.cls
  - src/BasketRisk/Test/ImpactTest.cls
  - src/BasketRisk/Test/IssueTest.cls
  - src/BasketRisk/Test/LotZoneTest.cls
  - src/BasketRisk/Test/MissingReadingTest.cls
  - src/BasketRisk/Test/PipelineTest.cls
  - src/BasketRisk/Test/ProductionTest.cls
  - src/BasketRisk/Test/RuleTest.cls
  - src/BasketRisk/Test/ServiceTest.cls
  - src/BasketRisk/Test/WeatherTest.cls
  - src/BasketRisk/Test/ZoneDataTest.cls
  - src/BasketRisk/Test/ZoneTest.cls
covered_digest: "v4:sha256:e69fbbf40155612de610ef9bc93591d30baf16de0e1072e783e53584be6afd0b"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: passed
  previous_score: 11/11
  gaps_closed: []
  gaps_remaining: []
  regressions: []
---

# Fase 3: Zones and Impact - Relatório de Verificação

**Objetivo da fase:** As Sam, I want each humidity issue to list exposed lots, the baskets using them and the open orders hit, so that I know what is at risk.
**Verificado em:** 2026-12-14T09:30:00Z
**Status:** passed
**Re-verificação:** Sim. O relatório de 2026-12-10 ficou velho porque `src/BasketRisk/Issue/Operation.cls` e `src/BasketRisk/Test/IssueTest.cls` mudaram depois (Fase 4 WR-02 e as Details legíveis da Fase 6). Julguei a Fase 3 contra o código como está hoje.

## Nota sobre o modo MVP

O objetivo é "As Sam, ...", e a regex do `user-story.validate` exige "As a ...". Mantive o julgamento dos relatórios anteriores: o texto tem papel, capacidade e resultado, e verifiquei o resultado ("I know what is at risk"). Para cumprir a regra à risca, rode `/gsd-mvp-phase 3`.

## Onde fases posteriores mudaram decisões da Fase 3 (legítimo)

| Decisão da Fase 3 | O que aconteceu | Julgamento |
|---|---|---|
| D-22: `issueData` é um JSON curto (zona, lotes, cestas, pedidos por loja, `more:N`) | Em 2026-12-08 o autor decidiu que os Details da issue são texto legível: partes marcadas com `▸`, rótulos `STATUS`, `PEAK`, `EXPOSED`, `ORDERS AT RISK`, `BASKETS (orders)`, `STORES (orders, first due)` e `NOT LISTED` no lugar de `more:N` (`Details.cls`, `.planning/phases/06-packaging-and-demo/deferred-items.md`) | Decisão do autor, não regressão. O conteúdo que D-22 pede (lotes e unidades, total de pedidos, cestas com pedidos, lojas com contagem e data mais cedo, o que ficou de fora) continua inteiro. O limite de 512 caracteres e a ordem de corte (lojas primeiro, depois cestas, nunca no meio de um item) continuam valendo em `Details.Fit` |
| D-21: o impacto é reescrito em cada transição (abrir, subir, descer, reabrir) | Fase 4 WR-02 (`efa7ce0`, `455ecea`): só uma issue `closed` é reaberta; `open`, `workflow*` ou vazio permanecem como estão (`Operation.Upsert`, `reopen=(status="closed")`) | Refina a "reabertura" de D-21 e não a contradiz. O impacto continua reescrito em `description` e `issueData` em todo `Upsert`; `IssueTest` cobre o caso |
| D-23: `description` com cabeçalho | Mantido: `DOCK 62.4% critical: 15 lots, 5 baskets, 29 orders`, ou `...: no exposed soft lots`, cortado em 128 | Igual à decisão |

Nenhum limite, duração, fator de zona, lista de produtos soft ou definição de KPI foi alterado por mim.

## User Flow Coverage

| Passo | Esperado | Evidência | Status |
|---|---|---|---|
| A zona fica úmida no replay | Uma issue por zona, aberta pela produção | 3 issues `BasketRisk-humidity-*` abertas (DOCK critical, RECEIVING critical, STORAGE alert); `check_humidity.sh` com 19 transições | ✓ |
| Lotes expostos | Só lotes soft, com estoque e não vencidos, da zona | `Exposure.ExposedLots` (SQL parametrizado, `%INLIST` com a lista inteira); gabarito: DOCK 15 lotes / 11563 unidades, STORAGE 23 / 24309 | ✓ |
| Cestas que usam os lotes | Via BOM | `Impact.Baskets`; DOCK: PROD007 13, PROD008 12, PROD002 10, PROD004 8, PROD001 7 | ✓ |
| Pedidos abertos atingidos | OPEN, antes de Today + 7 dias, vencidos incluídos | `zone_oracle.py key --check`: 29 pedidos, 5 cestas, 9 lojas em DOCK e em STORAGE | ✓ |
| Resultado: "I know what is at risk" | Sam lê isso na issue | Título e Details gerados da cadeia (texto ao vivo abaixo); UAT 1 aprovado pelo autor | ✓ |

Details da issue DOCK ao vivo (484 de 512 caracteres, `▸` aparece como `?` no terminal):

`▸ STATUS: critical, 62.4% RH since Nov 25 19:00 UTC (checked Nov 26 06:00) ▸ PEAK: 72.3% on Nov 22 10:00, 3 critical episodes ▸ EXPOSED: 15 lots, 11,563 units ▸ ORDERS AT RISK: 29 ▸ BASKETS (orders): PROD007 (13), PROD008 (12), PROD002 (10), PROD004 (8), PROD001 (7) ▸ STORES (orders, first due): CUST007 (3, Dec 10), CUST009 (7, Dec 10), ...`

RECEIVING, sem lote soft, traz `no exposed soft lots` no título e `EXPOSED: 0 lots, 0 units ▸ ORDERS AT RISK: 0` (D-20).

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidência |
|---|---|---|---|
| 1 | SC1 / ZONE-01: `data/zones.csv` define as zonas com fator de corrente de ar e elas existem como objeto customizado no modelo SCO | ✓ VERIFIED | `SC_Data.BasketRiskZone` ao vivo: DOCK .8, RECEIVING .5, STORAGE .25 (5 vagas, overflow DOCK), PICKING .1, iguais ao CSV; `ZoneDataTest` passou |
| 2 | SC2 / ZONE-02: o gerador produz `data/sensor-readings.csv`, carregado e disponível ao pipeline | ✓ VERIFIED | Rodei `gen_sensor_readings.py` para um arquivo à parte: 2112 linhas, byte a byte igual a `data/sensor-readings.csv` (gitignored, D-15); 2112 linhas em `SC_Data.BasketRiskSensorReading`; `test_sensor_readings.py` 9 OK; `ZoneTest#TestZoneInputsReplay` lê a leitura da hora |
| 3 | SC3 / ZONE-03: todo lote ligado a uma zona, overflow de itens soft no dock, regra documentada | ✓ VERIFIED | 120 vínculos para 120 lotes (DOCK 15, RECEIVING 45, STORAGE 30, PICKING 30); `Exposure.CheckLinks` devolve OK com `unlinked=0`; `LotZoneTest` passou; regra em `docs/guide.md` seção "Zones and impact" ("Overflow rule") e no README |
| 4 | SC4 / ZONE-04: umidade vale só para PART001, 003, 004, 005, 006 | ✓ VERIFIED | `Exposure.SOFTPRODUCTS` com os 5 itens, ligado inteiro por `%INLIST` em `ExposedLots`, `CheckLinks` e `Impact.Baskets`; `ImpactTest` passou |
| 5 | SC5 / ISS-03: a issue aberta mostra lotes expostos, cestas e pedidos abertos | ✓ VERIFIED | `Operation.Upsert` chama `Impact.Chain` e grava título e Details (`Texts` -> `Details.Build`/`Fit`); issues ao vivo com `EXPOSED`, `ORDERS AT RISK`, `BASKETS`, `STORES`; `check_humidity.sh` confere lotes, unidades e pedidos de cada issue contra `zone-expected.json` (impact=3); `IssueTest` e `PipelineTest` passaram nesta verificação |
| 6 | `ReplayUntil` para o relógio do tempo sem mudar Today; valor inválido é recusado | ✓ VERIFIED | `@@SOURCE ... today=2026-12-11 until=2026-11-26T17:00`; `WeatherTest` passou. Ver WR-01 sobre o texto do log no caso recusado |
| 7 | Modelo de dados e carga por script, idempotentes, sem tocar tabelas da CrunchCo | ✓ VERIFIED | `ZoneDataTest` e `LotZoneTest` (idempotência) passaram; dump do gabarito: 120 lotes, BOM 39, 3620 pedidos, 7161 linhas, iguais às contagens da Fase 1 |
| 8 | Impacto reescrito em open/raise/lower/reopen; descrição <= 128, Details <= 512; fecha mesmo com cadeia longa; objeto impactado é o primeiro lote ou a linha da zona | ✓ VERIFIED | `Operation.Upsert` reescreve `description` e `issueData` em cada chamada; reabre só issue `closed` (WR-02 da Fase 4); `Texts` corta a descrição em 128 e `Details.Fit` limita a 512; `CreateNew` usa `chain.firstLot` ou `BasketRiskZone`. `IssueTest` passou (reexecutado após o compile). `check_humidity.sh` confere `dlen`, `jlen` e `lot=` |
| 9 | README documenta regras, settings, check e o que é sintético | ✓ VERIFIED | README (tabela de dados com "Synthetic"/"Derived", linha do Bonus de dataset próprio, seção do check) e `docs/guide.md` ("Zones and impact", regra de overflow, comandos do check) |
| 10 | D-17: dado ausente em replay não avança a hora nem muda issue ou estado | ✓ VERIFIED | `MissingReadingTest#TestMissingReadingKeepsHourAndState` passou: ciclo real Service -> Process com hora sem leitura, mesma hora reenviada, estado de zonas e issues idêntico antes e depois, vínculo restaurado após o rollback |
| 11 | Os dois replays na produção passam no `check_humidity.sh` com impacto | ✓ VERIFIED | Reexecutado depois dos testes: `CHECK-HUMIDITY-OK today=2026-12-11 until=2026-11-26T17:00 transitions=19 issues=3 impact=3`. A forma `--until` de fim de Today é coberta pelo gabarito `humidity-expected.json` e por `test_check_humidity.py` (26 OK) |

**Score:** 11/11 verdades verificadas, 0 presentes sem comportamento comprovado.

As verdades que dependem de comportamento (6, 8, 10) têm teste que exercita a transição ou o invariante, não só presença de símbolo. Nenhuma `coincidental-reliance` encontrada: as pré-condições (vínculo lote-zona, leitura da hora) são checadas pelo próprio código (`CheckLinks` no preflight, erro D-17).

### Required Artifacts

| Artefato | Status | Detalhes |
|---|---|---|
| `src/BasketRisk/Humidity/Impact.cls`, `Exposure.cls` | ✓ VERIFIED | Substantivos, SQL com parâmetros, usados por `Operation`, briefing e Lot API |
| `src/BasketRisk/Issue/Operation.cls`, `Details.cls` | ✓ VERIFIED | Compilados do repositório nesta verificação (0 erros); `Upsert`, `Texts`, `CreateNew`, `Fit` lidos |
| `src/BasketRisk/Humidity/Zones.cls`, `Process.cls`, `Service.cls`, `Weather.cls` | ✓ VERIFIED | Compilados; `ZoneTest`, `ServiceTest`, `PipelineTest`, `WeatherTest` passaram |
| `src/BasketRisk/Setup/DataModel.cls`, `ZoneData.cls`, `LotZone.cls` | ✓ VERIFIED | Chamados por `scripts/setup_zones.sh`; testes de carga passaram |
| `scripts/zone_oracle.py`, `data/zone-expected.json` | ✓ VERIFIED | Dump novo do IRIS -> `ZONE-ORACLE-MATCH` |
| `scripts/humidity_oracle.py`, `data/humidity-expected.json` | ✓ VERIFIED | Usado por `check_humidity.sh`, que passou |
| `data/zones.csv`, `item-zones.csv`, `sensor-model.json`, `scripts/gen_sensor_readings.py` | ✓ VERIFIED | Zonas iguais às do IRIS; saída do gerador igual ao arquivo carregado |
| `src/BasketRisk/Test/MissingReadingTest.cls` | ✓ VERIFIED | Cobre D-17 e D-30 de ponta a ponta |

### Key Link Verification

| De | Para | Via | Status |
|---|---|---|---|
| `Service` | `Weather.ReplayStop`/`ReplayIndex` | parada do replay por `ReplayUntil` | ✓ WIRED |
| `Process` | `Zones.TempAt`, `Exposure.CheckLinks` (preflight D-30) | leitura da zona e vínculo antes do reset | ✓ WIRED |
| `Operation.Upsert` | `Impact.Chain` -> `Exposure.ExposedLots` | cadeia gravada na issue | ✓ WIRED |
| `Operation.Texts` | `Details.Build`/`Fit` | Details com lotes, cestas, pedidos e lojas | ✓ WIRED |
| `ZoneData`/`LotZone` | `scripts/setup_zones.sh` | carga e vínculo idempotentes | ✓ WIRED |

### Data-Flow Trace (Level 4)

| Dado | Fonte | Dados reais | Status |
|---|---|---|---|
| Entradas de zona | `zones.csv` -> `BasketRiskZone` -> `Zones.Get` -> Process | Sim (4 linhas ao vivo) | ✓ FLOWING |
| Temperatura horária | gerador -> `BasketRiskSensorReading` (2112) -> `Zones.TempAt` | Sim | ✓ FLOWING |
| Lotes expostos | `item-zones.csv` + `ProductInventory` -> `BasketRiskLotZone` (120) -> `ExposedLots` | Sim (DOCK 15, STORAGE 23) | ✓ FLOWING |
| Cestas e pedidos | `BOM`, `SalesOrder`, `SalesOrderLine` -> `Chain` -> `Details` -> issue | Sim (29 pedidos, 9 lojas) | ✓ FLOWING |

### Behavioral Spot-Checks

| Comportamento | Comando | Resultado | Status |
|---|---|---|---|
| Compilação | `bash scripts/compile.sh` | `@@COMPILE-ERRORS=0` | ✓ PASS |
| Testes IRIS do impacto e dados | `scripts/run_tests.sh ImpactTest LotZoneTest ZoneDataTest WeatherTest ZoneTest RuleTest` | All PASSED | ✓ PASS |
| Testes IRIS da issue e do pipeline | `scripts/run_tests.sh IssueTest PipelineTest ServiceTest ProductionTest MissingReadingTest` | All PASSED (641 asserções) | ✓ PASS |
| Testes de host | `python3 -I -B scripts/test_sensor_readings.py`, `test_zone_oracle.py`, `test_check_humidity.py` | 9, 17, 26 OK | ✓ PASS |
| Gabarito de zonas contra o IRIS atual | `zone_oracle.py dump` + `key --check data/zone-expected.json --today 2026-12-11` | `ZONE-ORACLE-MATCH` | ✓ PASS |
| Estado de demo | `bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --other 0` | `CHECK-HUMIDITY-OK ... transitions=19 issues=3 impact=3` | ✓ PASS |
| Vínculos lote-zona | `Exposure.CheckLinks` | OK, `unlinked=0` | ✓ PASS |
| Gerador determinístico | `gen_sensor_readings.py --out <tmp>` e `cmp` com `data/sensor-readings.csv` | iguais | ✓ PASS |

### Probe Execution

Nenhuma probe `scripts/*/tests/probe-*.sh` declarada nos planos da fase.

### Requirements Coverage

| Requisito | Planos | Status | Evidência |
|---|---|---|---|
| ZONE-01 | 01, 03, 06, 08 | ✓ SATISFIED | verdades 1, 7 |
| ZONE-02 | 01, 03, 04, 06, 08 | ✓ SATISFIED | verdade 2 |
| ZONE-03 | 01, 04, 05, 08 | ✓ SATISFIED | verdades 3, 9 |
| ZONE-04 | 04, 05, 07, 08 | ✓ SATISFIED | verdade 4 |
| ISS-03 | 02, 04, 05, 07, 08 | ✓ SATISFIED | verdades 5, 8 |

Os 5 IDs do pedido estão em REQUIREMENTS.md (marcados `[x]`, "Phase 3 / Complete") e nos planos. Nenhum requisito órfão para a Fase 3.

### Anti-Patterns Found

Nenhum `TBD`, `FIXME`, `XXX`, `TODO`, `HACK` ou `PLACEHOLDER` nos arquivos de `src/`, `scripts/` e `data/` cobertos. Nenhum teste pulado.

### Achados da revisão (03-REVIEW.md, 0 críticos, 2 warnings, 2 info)

Disposição `open` em `03-REVIEW-DISPOSITION.md`; nenhum bloqueia o objetivo.

| Achado | Severidade | Efeito |
|---|---|---|
| WR-01 `ReplayUntil` ou `Today` recusado vira "replay complete" no log | ⚠️ Warning | Só por valor digitado errado em `SetSetting`; engana o Event Log e o relatório, não grava issue nem estado errado. Não é erro de código do lado inseguro (critério da rodada de gap), vai para a Fase 6 |
| WR-02 guarda de `asOf` em `CreateNew` inalcançável | ⚠️ Warning | Código morto, sem efeito |
| IN-01 asserção tautológica em `PipelineTest` | ℹ️ Info | Cobertura real igual |
| IN-02 `Exposure.MostExposedLot` só usado em teste | ℹ️ Info | Regra D-20 em dois lugares |

### Verificação humana

Nenhum item pendente. Os itens de `03-UAT.md` (3/3 aprovados) seguem fechados; o segundo (estado de demo) e o terceiro (D-17) foram reexecutados aqui de forma independente.

## Gaps Summary

Sem gaps. A cadeia lote -> cesta -> pedido continua ligada à issue depois da troca do formato dos Details (decisão do autor de 2026-12-08) e da correção WR-02 da Fase 4. Bate com um gabarito independente em Python sobre um dump novo do IRIS, e o estado de demo passa no `check_humidity.sh`.

---

_Verificado em: 2026-12-14T09:30:00Z_
_Verificador: Claude (gsd-verifier)_
