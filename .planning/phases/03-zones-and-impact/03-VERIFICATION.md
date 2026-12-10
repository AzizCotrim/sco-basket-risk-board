---
phase: 03-zones-and-impact
verified: 2026-12-10T21:30:00Z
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
covered_digest: "v4:sha256:9d288137c179cd0ac0e88e3c615edb97e2151c62d8ec3c0f57dcbb6c9c12de9d"
behavior_unverified: 0
overrides_applied: 0
re_verification:
  previous_status: human_needed
  previous_score: 9/11
  gaps_closed:
    - "D-17: leitura ausente em replay (agora coberta de ponta a ponta por MissingReadingTest)"
    - "03-08: check_humidity.sh na produção em execução (CHECK-HUMIDITY-OK reexecutado nesta verificação)"
  gaps_remaining: []
  regressions: []
---

# Fase 3: Zones and Impact - Relatório de Verificação

**Objetivo da fase:** As Sam, I want each humidity issue to list exposed lots, the baskets using them and the open orders hit, so that I know what is at risk.
**Verificado em:** 2026-12-10T21:30:00Z
**Status:** passed
**Re-verificação:** Sim, após mudanças posteriores nos arquivos cobertos (relatório anterior de 2026-12-03, `human_needed`)

## Nota sobre o modo MVP

O objetivo é "As Sam, ...", e a regex do `user-story.validate` exige "As a ...". Mantive o julgamento do relatório anterior: o texto tem papel, capacidade e resultado, e verifiquei o resultado ("I know what is at risk"). Para cumprir a regra à risca, rode `/gsd-mvp-phase 3`.

## O que mudou desde 2026-12-03 e o que reverifiquei

Os arquivos cobertos mudaram nas Fases 4 a 7 e nas correções da Fase 2. O que pode afetar esta fase:

| Mudança posterior | Risco para a Fase 3 | Resultado |
|---|---|---|
| `Issue/Details.cls` e `Operation.Texts`: `issueData` passou de JSON curto para texto com partes marcadas (`fbe5a37`, `d4ff84f`) | A issue deixar de listar lotes, cestas e pedidos | Não quebrou. A issue DOCK ao vivo traz `EXPOSED: 15 lots, 11,563 units`, `ORDERS AT RISK: 29`, `BASKETS (orders): PROD007 (13), ...`, `STORES (orders, first due): ...`, e o título `DOCK 62.4% critical: 15 lots, 5 baskets, 29 orders` |
| `Exposure.CheckLinks`, `%INLIST` com a lista soft inteira | Regra de lote exposto | Igual ao gabarito (ver abaixo) |
| `Impact.WindowEnd/Orders/OrderList/StoreList` públicos para o briefing | Regra de janela de pedidos duplicada | Segue em um só lugar (`Impact`) |
| `Process`/`Service`: `CheckSettings`, `BoardState`, reenvio da última hora, placar | Regressão do replay e do D-17 | `ServiceTest`, `PipelineTest`, `ProductionTest`, `ReplayRetryTest` aprovados (orquestrador) e `MissingReadingTest` aprovado aqui |
| Produção reconstruída (contêineres reiniciados há 9 minutos) | Dados e issues perdidos | Quadro completo: 4 zonas, 2112 leituras, 120 vínculos, 3 issues abertas, `check_humidity.sh` OK |

## User Flow Coverage

| Passo | Esperado | Evidência | Status |
|---|---|---|---|
| A zona fica úmida no replay | Uma issue por zona, aberta pela produção | 3 issues `BasketRisk-humidity-*` abertas (DOCK critical, RECEIVING critical, STORAGE alert); `check_humidity.sh` com 19 transições | ✓ |
| Lotes expostos | Só lotes soft, com estoque e não vencidos, da zona | `Exposure.ExposedLots` (SQL parametrizado, `%INLIST`); gabarito: DOCK 15 lotes / 11563 unidades, STORAGE 23 / 24309 | ✓ |
| Cestas que usam os lotes | Via BOM | `Impact.Baskets`; DOCK: PROD007 13, PROD008 12, PROD002 10, PROD004 8, PROD001 7 | ✓ |
| Pedidos abertos atingidos | OPEN, antes de Today + 7 dias, vencidos incluídos | `zone_oracle.py key --check`: 29 pedidos, 5 cestas, 9 lojas em DOCK e STORAGE | ✓ |
| Resultado: "I know what is at risk" | Sam lê isso na issue | Título e `issueData` gerados da cadeia; UAT 1 aprovado pelo autor com prints do Workbench | ✓ |

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidência |
|---|---|---|---|
| 1 | SC1: `data/zones.csv` define as zonas com fator de corrente de ar e elas existem como objeto customizado no modelo SCO | ✓ VERIFIED | `SC_Data.BasketRiskZone` ao vivo: DOCK .8, RECEIVING .5, STORAGE .25 (5 vagas, overflow DOCK), PICKING .1, iguais ao CSV; `ZoneDataTest#TestZonesEqualCsv` passou nesta verificação; `DataModel.cls` no IRIS igual ao repositório |
| 2 | SC2: o gerador produz `data/sensor-readings.csv`, carregado e disponível ao pipeline | ✓ VERIFIED | 2112 linhas em `SC_Data.BasketRiskSensorReading`; `test_sensor_readings.py` 9 OK; `Zones.TempAt` ligado ao `Process` (classe igual à do IRIS) |
| 3 | SC3: todo lote ligado a uma zona, overflow de itens soft no dock, regra documentada | ✓ VERIFIED | 120 vínculos para 120 lotes (DOCK 15, RECEIVING 45, STORAGE 30, PICKING 30); `Exposure.CheckLinks` devolve OK, `unlinked=0`; `LotZoneTest` passou; regra em `docs/guide.md` seção "Zones and impact" |
| 4 | SC4: umidade vale só para PART001, 003, 004, 005, 006 | ✓ VERIFIED | `Exposure.SOFTPRODUCTS` com os 5 itens, usado por `ExposedLots`, `CheckLinks` e `Impact.Baskets`; `ImpactTest` passou nesta verificação |
| 5 | SC5 / ISS-03: a issue aberta mostra lotes expostos, cestas e pedidos abertos | ✓ VERIFIED | `Operation.Upsert` chama `Impact.Chain` e grava título e `issueData` (`Details.Build`); issues ao vivo com `EXPOSED`, `ORDERS AT RISK`, `BASKETS`, `STORES`; `check_humidity.sh` confere lotes, unidades e pedidos de cada issue contra `zone-expected.json` (impact=3); `IssueTest` e `PipelineTest` aprovados |
| 6 | `ReplayUntil` para o relógio do tempo sem mudar Today; valor inválido é recusado | ✓ VERIFIED | `@@SOURCE ... today=2026-12-11 until=2026-11-26T17:00`; `WeatherTest` passou; ver WR-01 abaixo sobre o texto do log no caso recusado |
| 7 | Modelo de dados e carga por script, idempotentes, sem tocar tabelas da CrunchCo | ✓ VERIFIED | `ZoneDataTest` e `LotZoneTest` (idempotência) passaram; `ProductInventory` 120, BOM 39, 3620 pedidos e 7161 linhas no dump do gabarito |
| 8 | Impacto reescrito em open/raise/lower/reopen; descrição <= 128, `issueData` <= 512; fecha mesmo com cadeia longa; objeto impactado é o primeiro lote ou a linha da zona | ✓ VERIFIED | `Operation.Texts` corta a descrição em 128, `Details.Fit` limita a 512 e deixa linhas de fora; `CreateNew` usa `chain.firstLot` ou `BasketRiskZone`; `IssueTest` aprovado (orquestrador). O `check_humidity.sh` confere `dlen`, `jlen` e `lot=` |
| 9 | README documenta regras, settings, check e o que é sintético | ✓ VERIFIED | README (seção `check_humidity.sh`, tabela de dados, "Derived" para `zone-expected.json`) e `docs/guide.md` ("Zones and impact", regra de overflow, comandos do check) |
| 10 | D-17: dado ausente em replay não avança a hora nem muda issue ou estado | ✓ VERIFIED | Antes era PRESENT_BEHAVIOR_UNVERIFIED. Agora `MissingReadingTest#TestMissingReadingKeepsHourAndState` passou nesta verificação: duas execuções do ciclo real Service -> Process com hora sem leitura; erro logado nos dois ciclos, mesma hora reenviada, cursor 0, `NeedsReset` ainda 1, estado de zonas e issues idêntico antes e depois, vínculo restaurado após o rollback |
| 11 | Os dois replays na produção passam no `check_humidity.sh` com impacto | ✓ VERIFIED | Antes só registro do executor. Reexecutei duas vezes (antes e depois dos testes): `CHECK-HUMIDITY-OK today=2026-12-11 until=2026-11-26T17:00 transitions=19 issues=3 impact=3`. A forma `--until` de fim de Today é coberta pelo gabarito `humidity-expected.json` e por `test_check_humidity.py` (26 OK) |

**Score:** 11/11 verdades verificadas, 0 presentes sem comportamento comprovado.

### Required Artifacts

| Artefato | Status | Detalhes |
|---|---|---|
| `src/BasketRisk/Humidity/Impact.cls`, `Exposure.cls` | ✓ VERIFIED | Substantivos, SQL com parâmetros, usados por `Operation`, briefing e Lot API; iguais aos do IRIS |
| `src/BasketRisk/Issue/Operation.cls`, `Details.cls` | ✓ VERIFIED | `Operation` igual ao IRIS; `Details` difere só pela codificação do marcador nos comentários do terminal |
| `src/BasketRisk/Humidity/Zones.cls`, `Process.cls`, `Service.cls`, `Weather.cls` | ✓ VERIFIED | `Zones`, `Service`, `Weather` iguais; `Process` difere só pelo bloco `Storage` gerado |
| `src/BasketRisk/Setup/DataModel.cls`, `ZoneData.cls`, `LotZone.cls` | ✓ VERIFIED | Iguais ao IRIS; chamados por `scripts/setup_zones.sh` |
| `scripts/zone_oracle.py`, `data/zone-expected.json` | ✓ VERIFIED | Dump novo do IRIS -> `ZONE-ORACLE-MATCH` |
| `scripts/humidity_oracle.py`, `data/humidity-expected.json` | ✓ VERIFIED | Usado por `check_humidity.sh`, que passou |
| `data/zones.csv`, `item-zones.csv`, `sensor-model.json`, `scripts/gen_sensor_readings.py` | ✓ VERIFIED | Zonas iguais às do IRIS; testes do gerador OK |
| `src/BasketRisk/Test/MissingReadingTest.cls` | ✓ VERIFIED | Novo desde a verificação anterior; cobre D-17 e D-30 de ponta a ponta com rollback guardado |

### Key Link Verification

| De | Para | Via | Status |
|---|---|---|---|
| `Service` | `Weather.ReplayStop`/`ReplayIndex` | parada do replay por `ReplayUntil` | ✓ WIRED |
| `Process` | `Zones.TempAt`, `Exposure.CheckLinks` (preflight D-30) | leitura da zona e vínculo antes do reset | ✓ WIRED |
| `Operation.Upsert` | `Impact.Chain` -> `Exposure.ExposedLots` | cadeia gravada na issue | ✓ WIRED |
| `Operation.Texts` | `Details.Build`/`Fit` | `issueData` com lotes, cestas, pedidos e lojas | ✓ WIRED |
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
| Testes de host | `python3 -I -B scripts/test_sensor_readings.py`, `test_zone_oracle.py`, `test_check_humidity.py` | 9, 17, 26 OK | ✓ PASS |
| Gabarito de zonas contra o IRIS atual | `zone_oracle.py dump` + `key --check data/zone-expected.json --today 2026-12-11` | `ZONE-ORACLE-MATCH` | ✓ PASS |
| Estado de demo | `bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --other 0` | `CHECK-HUMIDITY-OK ... transitions=19 issues=3 impact=3` | ✓ PASS |
| Vínculos lote-zona | `Exposure.CheckLinks` | OK, `unlinked=0` | ✓ PASS |
| Testes IRIS: Impact, LotZone, ZoneData, Weather | `scripts/run_tests.sh ImpactTest LotZoneTest ZoneDataTest WeatherTest` | All PASSED | ✓ PASS |
| Teste IRIS: D-17 | `scripts/run_tests.sh MissingReadingTest` | All PASSED | ✓ PASS |
| Testes IRIS: Service, Production, Pipeline, Zone, Issue | executados pelo orquestrador após o compile | PASSED (não reexecutei) | ✓ PASS (informado) |
| Código em execução | `GetTextAsString` de 11 classes contra o repositório | 9 iguais; `Process` e `Details` diferem só por bloco `Storage` e codificação do marcador em comentários | ✓ PASS |

### Probe Execution

Nenhuma probe `scripts/*/tests/probe-*.sh` declarada ou existente.

### Requirements Coverage

| Requisito | Planos | Status | Evidência |
|---|---|---|---|
| ZONE-01 | 01, 03, 06, 08 | ✓ SATISFIED | verdades 1, 7 |
| ZONE-02 | 01, 03, 04, 06, 08 | ✓ SATISFIED | verdade 2 |
| ZONE-03 | 01, 04, 05, 08 | ✓ SATISFIED | verdades 3, 9 |
| ZONE-04 | 04, 05, 07, 08 | ✓ SATISFIED | verdade 4 |
| ISS-03 | 02, 04, 05, 07, 08 | ✓ SATISFIED | verdades 5, 8 |

Os 5 IDs do pedido aparecem em REQUIREMENTS.md (marcados `[x]`, "Phase 3 / Complete") e nos planos. Nenhum requisito órfão para a Fase 3.

### Anti-Patterns Found

Nenhum `TBD`, `FIXME`, `XXX`, `TODO`, `HACK` ou `PLACEHOLDER` nos arquivos da fase. Nenhum teste pulado.

### Achados da revisão (03-REVIEW.md, 0 críticos, 2 warnings, 2 info)

Nenhum bloqueia o objetivo. Disposição `open` em `03-REVIEW-DISPOSITION.md`.

| Achado | Confirmado aqui | Severidade | Efeito |
|---|---|---|---|
| WR-01 `ReplayUntil` ou `Today` recusado vira "replay complete" | Sim, no código: `Service.cls` registra `replay complete at ` com a hora vazia e `Production.Report` lê esse log para `@@COMPLETE 1`. O quadro do Lot API, porém, só é salvo como completo quando `LastHour=stop` | ⚠️ Warning | Só por valor digitado errado em `SetSetting`; engana o Event Log e o relatório, não grava issue nem estado errado. Não é erro no lado inseguro (critério da rodada de gap), vai para a Fase 6 |
| WR-02 guarda de `asOf` em `CreateNew` inalcançável | Sim: `Chain` recusa antes | ⚠️ Warning (necessidade) | Código morto, sem efeito |
| IN-01 asserção tautológica em `PipelineTest` | Não reavaliado | ℹ️ Info | Cobertura real igual |
| IN-02 `Exposure.MostExposedLot` só usado em teste | Sim | ℹ️ Info | Regra D-20 em dois lugares |

### Verificação humana

Nenhum item pendente. Os três itens do relatório anterior estão fechados em `03-UAT.md` (3/3 aprovados: quadro no Workbench com prints do autor, check do estado de demo, D-17 por `MissingReadingTest`). Reexecutei o segundo e o terceiro de forma independente.

## Gaps Summary

Sem gaps. A cadeia lote -> cesta -> pedido continua ligada à issue depois da troca do formato do `issueData` e das mudanças das Fases 4 a 7, bate com um gabarito independente em Python sobre um dump novo do IRIS, e o estado de demo passa no `check_humidity.sh`. As duas verdades antes "presentes sem comportamento comprovado" agora têm teste e check passando.

---

_Verificado em: 2026-12-10T21:30:00Z_
_Verificador: Claude (gsd-verifier)_
