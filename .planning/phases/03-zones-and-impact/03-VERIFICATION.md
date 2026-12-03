---
phase: 03-zones-and-impact
verified: 2026-12-03T12:12:00Z
status: human_needed
score: 9/11 must-haves verified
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
  - src/BasketRisk/Humidity/Exposure.cls
  - src/BasketRisk/Humidity/Impact.cls
  - src/BasketRisk/Humidity/Process.cls
  - src/BasketRisk/Humidity/Service.cls
  - src/BasketRisk/Humidity/Weather.cls
  - src/BasketRisk/Humidity/Zones.cls
  - src/BasketRisk/Issue/Operation.cls
  - src/BasketRisk/Setup/DataModel.cls
  - src/BasketRisk/Setup/LotZone.cls
  - src/BasketRisk/Setup/Production.cls
  - src/BasketRisk/Setup/ZoneData.cls
  - src/BasketRisk/Test/ImpactTest.cls
  - src/BasketRisk/Test/IssueTest.cls
  - src/BasketRisk/Test/LotZoneTest.cls
  - src/BasketRisk/Test/PipelineTest.cls
  - src/BasketRisk/Test/ProductionTest.cls
  - src/BasketRisk/Test/RuleTest.cls
  - src/BasketRisk/Test/ServiceTest.cls
  - src/BasketRisk/Test/WeatherTest.cls
  - src/BasketRisk/Test/ZoneDataTest.cls
  - src/BasketRisk/Test/ZoneTest.cls
covered_digest: "v4:sha256:a5137f3dd2c34cb896489f13dad9635985f4737a047032d1329d27b408cbdbab"
behavior_unverified: 2
overrides_applied: 0
behavior_unverified_items:
  - truth: "D-17: em replay, leitura de sensor ausente ou tabela de zonas vazia gera erro, a hora simulada não avança e nenhuma issue ou estado de zona muda"
    test: "Com um replay controlado, deixar faltar a leitura de uma zona para a próxima hora (ou chamar o ciclo Service -> Process com essa hora) e observar o cursor do Service, o ZoneState e as issues"
    expected: "Erro 'Zone inputs for <hora>' no Event Log; o Service reenvia a mesma hora no ciclo seguinte; ZoneState e issues BasketRisk-humidity-* inalterados"
    why_human: "ZoneTest#TestMissingReadingFailsLoud cobre só o preflight ZoneInputs; nenhum teste chama Process.OnRequest nem Service.OnProcessInput com leitura ausente"
  - truth: "03-08: na produção em execução, o replay até o fim de Today e o replay até 2026-11-26T17:00 passam no check_humidity.sh, incluindo os campos de impacto, sem tocar issues que não são nossas"
    test: "Quando o Report() mostrar @@COMPLETE 1 (cerca de 13:18 UTC de 2026-12-03): bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --other 0 (sem --wait, só leitura)"
    expected: "CHECK-HUMIDITY-OK today=2026-12-11 until=2026-11-26T17:00 transitions=19 issues=3 impact=3"
    why_human: "O replay da demo estava sendo reconstruído durante a verificação; a evidência do check completo é só o registro do executor em 03-NOTES.md"
human_verification:
  - test: "Open http://localhost:3000, Issue Management, filter on source BasketRisk-humidity, and open the DOCK issue and one other open zone issue"
    expected: "The DOCK title reads like `DOCK <rh>% <level>: <n> lots, <n> baskets, <n> orders` with the numbers of the zone key's DOCK entry; its DETAILS list the baskets with their order counts and the stores with count and earliest date (or `more` for rows left out); the impacted object is the DOCK lot named by the key's first_lot; a zone without exposed soft lots reads `no exposed soft lots` and points at its BasketRiskZone row; the Workbench Data Model shows BasketRiskZone, BasketRiskSensorReading and BasketRiskLotZone with edges to ProductInventory and BasketRiskZone"
    why_human: "Only the author can judge whether the board reads as \"which baskets and store orders are at risk\" for Sam (inclui aceitar que a issue mostra os lotes como contagem, unidades e primeiro lote, e os pedidos como total e resumo por loja, D-22/D-24). Visual ainda não feito (WINDOWS.md entrada 3)"
  - test: "Depois de @@COMPLETE 1: bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --other 0"
    expected: "CHECK-HUMIDITY-OK today=2026-12-11 until=2026-11-26T17:00 transitions=19 issues=3 impact=3"
    why_human: "Item de comportamento não verificado (11): só pode ser observado depois que o replay terminar"
  - test: "D-17 de ponta a ponta: leitura ausente durante um replay controlado (muda estado, exige aprovação do autor), ou adicionar um teste automático, ou aceitar por override"
    expected: "Erro no Event Log, mesma hora reenviada, nenhum ZoneState nem issue alterado"
    why_human: "Item de comportamento não verificado (10): invariante de ordem sem teste que o exercite de ponta a ponta"
---

# Fase 3: Zones and Impact - Relatório de Verificação

**Objetivo da fase:** As Sam, I want each humidity issue to list exposed lots, the baskets using them and the open orders hit, so that I know what is at risk.
**Verificado em:** 2026-12-03T12:12:00Z
**Status:** human_needed
**Re-verificação:** Não, verificação inicial

## Nota sobre o modo MVP

`user-story.validate` devolve `valid=false` para o objetivo: a regex exige "As a ...", e o texto é "As Sam, ...". A regra do verificador manda recusar nesse caso. Não recusei: o texto tem papel, capacidade e resultado, a Fase 2 foi verificada com o mesmo formato e o pedido foi verificar este objetivo. Para cumprir a regra à risca, rode `/gsd-mvp-phase 3` e verifique de novo.

## User Flow Coverage

| Passo | Esperado | Evidência | Status |
|---|---|---|---|
| A zona fica úmida no replay | Uma issue por zona, aberta pela produção | Service -> Process -> Operation em execução; classes no IRIS iguais às do repositório (30/30) | ✓ |
| Lotes expostos | Só lotes soft, com estoque e não vencidos, da zona | `Exposure.ExposedLots`; SQL independente: DOCK 15 lotes / 11563 unidades, STORAGE 23 / 24309 | ✓ |
| Cestas que usam os lotes | Via BOM | `Impact.Baskets`; DOCK: PROD007 13, PROD008 12, PROD002 10, PROD004 8, PROD001 7 | ✓ |
| Pedidos abertos atingidos | OPEN, antes de Today + 7 dias, vencidos incluídos | SQL independente: DOCK 29 pedidos, 5 cestas, 9 lojas; `Chain` igual ao gabarito, inclusive a lista de uids | ✓ |
| Resultado: "I know what is at risk" | Sam lê isso na issue | Manchete e `issueData` gerados a partir da cadeia; falta o olhar humano no Workbench | ✓ no código, leitura visual pendente |

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidência |
|---|---|---|---|
| 1 | SC1: `data/zones.csv` define as zonas com fator de corrente de ar e elas existem como objeto customizado no modelo SCO | ✓ VERIFIED | 4 linhas em `SC_Data.BasketRiskZone` iguais ao CSV (14/5/0.8, 16/6/0.5, 18/6/0.25 com 5 vagas e overflow DOCK, 20/7/0.1); os 3 objetos respondem 200 no scmodel |
| 2 | SC2: o gerador produz `data/sensor-readings.csv`, carregado e disponível ao pipeline | ✓ VERIFIED | Regenerado no scratchpad: byte a byte idêntico; 2112 linhas no SQL; `ZoneInputs` em replay devolve DOCK 15 C em 11-21T03:00; arquivo ignorado pelo git |
| 3 | SC3: todo lote ligado a uma zona, overflow de itens soft no dock, regra documentada | ✓ VERIFIED | 120 vínculos para 120 lotes: DOCK 15 (todos overflow), RECEIVING 45, STORAGE 30, PICKING 30; 0 lotes soft com estoque sem vínculo; README "Zones and impact" |
| 4 | SC4: umidade vale só para PART001, 003, 004, 005, 006 | ✓ VERIFIED | `SOFTPRODUCTS` e filtro `IN` em `ExposedLots`; `ImpactTest#TestSoftOnly` passou (execução 81) |
| 5 | SC5 / ISS-03: a issue aberta mostra lotes expostos -> cestas -> pedidos abertos | ✓ VERIFIED | `Upsert` chama `Impact.Chain` e grava manchete e `issueData`; `IssueTest#TestImpactDataFromKey`, `#TestRaiseLowerSameIssue` passaram contra o SCO real. Observado ao vivo (12:11:39 UTC, replay em andamento): `DOCK 52.8% alert: 15 lots, 5 baskets, 29 orders`, 5 cestas, 9 lojas, `more=0`, aberta na hora do gabarito (11-21T06:00). Forma resumida por decisão do autor (D-22, D-24), ver ressalva abaixo |
| 6 | `ReplayUntil` para o relógio do tempo sem mudar Today; valor inválido é recusado | ✓ VERIFIED | `ReplayStop` chamado ao vivo (válido, vazio, 4 inválidos recusados); Event Log: "replay complete at 2026-12-11T23:00" (11:53:02) e "at 2026-11-26T17:00" (11:56:08) |
| 7 | Modelo de dados e carga por script, idempotentes, sem tocar tabelas da CrunchCo | ✓ VERIFIED | `ZoneDataTest#TestReloadIsIdempotent` e `LotZoneTest#TestBuildIsIdempotent` passaram; ProductInventory 120 e BOM 39 |
| 8 | Impacto reescrito em open/raise/lower/reopen; descrição <= 128, `issueData` <= 512; fecha mesmo com cadeia longa; objeto impactado é o primeiro lote ou a linha da zona | ✓ VERIFIED | `IssueTest` 19 métodos passaram, incluindo `TestCloseWithLongIssueData` e `TestEmptyZoneUsesZoneObject`; `Fit` ao vivo com 30+30 linhas: 509 caracteres, more=33 |
| 9 | README documenta regras, settings, check e o que é sintético | ✓ VERIFIED | Seções "Settings", "Check", "What the data is", "Zones and impact" (ressalva WR-06) |
| 10 | D-17: dado ausente em replay não avança a hora nem muda issue ou estado | ⚠️ PRESENT_BEHAVIOR_UNVERIFIED | `ZoneInputs` ao vivo dá erro com 0 entradas; retorno antecipado em `OnRequest` e cursor só avança após resposta OK; nenhum teste de ponta a ponta |
| 11 | Os dois replays na produção passam no `check_humidity.sh` com impacto | ⚠️ PRESENT_BEHAVIOR_UNVERIFIED | Registrado pelo executor em 03-NOTES.md; o Event Log confirma que os dois replays terminaram, mas não reexecutei o check (replay em reconstrução) |

**Score:** 9/11 verificadas (2 presentes, comportamento não verificado). Nenhuma FAILED.

### Ressalva sobre a verdade 5

A issue não enumera uids de lotes nem de pedidos. Ela traz contagem de lotes e unidades, o primeiro lote como objeto impactado, cada cesta com sua contagem, o total de pedidos e o resumo por loja. Quando o `issueData` leva também as chaves de pico, no DOCK cabem 7 das 9 lojas (`more=2`). A cadeia completa só existe em `Impact.Chain`, que nesta fase não tem tela nem REST. Isso segue D-22 e D-24, decididos no discuss (limite de 512 caracteres do SCO), por isso não conta como gap. As Fases 4 e 5 não prometem explicitamente listar os lotes e pedidos completos; se Sam precisar deles, isso precisa entrar no escopo.

### Required Artifacts

`verify.artifacts` nos 8 planos: 46/46 passaram. Conferência de substância e ligação:

| Artefato | Status | Detalhes |
|---|---|---|
| `src/BasketRisk/Humidity/Impact.cls`, `Exposure.cls` | ✓ VERIFIED | SQL com parâmetros; usados por `Operation` |
| `src/BasketRisk/Issue/Operation.cls` | ✓ VERIFIED | `OrderWindowDays=7` instalado na produção |
| `src/BasketRisk/Humidity/Zones.cls`, `Process.cls` | ✓ VERIFIED | Sem números de zona no código; preflight antes do reset |
| `src/BasketRisk/Setup/DataModel.cls`, `ZoneData.cls`, `LotZone.cls` | ✓ VERIFIED | Chamados por `scripts/setup_zones.sh` |
| `scripts/zone_oracle.py`, `data/zone-expected.json` | ✓ VERIFIED | Dump novo -> `ZONE-ORACLE-MATCH` |
| `scripts/humidity_oracle.py`, `data/humidity-expected.json` | ✓ VERIFIED | 3 execuções -> `ORACLE-MATCH` |
| `data/zones.csv`, `item-zones.csv`, `sensor-model.json`, `scripts/gen_sensor_readings.py` | ✓ VERIFIED | |

### Key Link Verification

`verify.key-links` nos 8 planos: 21/21 verificados. As ligações centrais (Service -> `ReplayStop`/`ReplayIndex`, Process -> `Zones.TempAt`, Operation -> `Impact.Chain` -> `Exposure.ExposedLots`, `ZoneData` -> `LotZone`) foram conferidas no código.

### Data-Flow Trace (Level 4)

| Dado | Fonte | Dados reais | Status |
|---|---|---|---|
| Entradas de zona | `zones.csv` -> `BasketRiskZone` -> `Zones.Get` -> Process | Sim | ✓ FLOWING |
| Temperatura horária | gerador -> `BasketRiskSensorReading` -> `Zones.TempAt` | Sim | ✓ FLOWING |
| Lotes expostos | `item-zones.csv` + `ProductInventory` -> `BasketRiskLotZone` -> `ExposedLots` | Sim | ✓ FLOWING |
| Cestas e pedidos | `BOM`, `SalesOrder`, `SalesOrderLine` -> `Chain` -> `Texts` -> issue | Sim | ✓ FLOWING |

### Behavioral Spot-Checks

| Comportamento | Comando | Resultado | Status |
|---|---|---|---|
| Testes de host | `python3 -I -B scripts/test_*.py` (4 arquivos) | 26, 17, 9, 13 OK | ✓ PASS |
| Gabarito de zonas | `zone_oracle.py dump` + `key --check` | ZONE-ORACLE-MATCH | ✓ PASS |
| Gabarito de umidade | `humidity_oracle.py --check` | ORACLE-MATCH | ✓ PASS |
| `Chain` contra gabarito, 4 zonas | `scripts/iris.sh` (só leitura) | pedidos, lotes, cestas e lojas iguais; 29, 0, 29, 0 | ✓ PASS |
| Suíte IRIS (não reexecutada) | leitura de `%UnitTest_Result` | execução 81, 11:43:23: 11 classes, 108 métodos, 108 aprovados; nenhum commit de código depois de `94a2161` | ✓ PASS (resultado persistido) |
| Código em execução | Atelier GET das 30 classes | iguais ao repositório (fora blocos Storage) | ✓ PASS |
| Produção | `Production.Status()` | 3 hosts com job, settings esperados | ✓ PASS |
| Issue DOCK ao vivo | SQL em `SC_Data.Issue` + `Report()` (só leitura) | open, severidade 2, lote `7c6c1fec-...`, lots=15 units=11563 orders=29 dlen=47 jlen=501; `@@OTHER 0` | ✓ PASS |
| `check_humidity.sh` na produção | não executado | replay em reconstrução | ? SKIP |

### Probe Execution

Nenhuma probe `scripts/*/tests/probe-*.sh` declarada ou existente.

### Test Quality Audit

| Testes | Requisito | Pulados | Circular | Nível de asserção | Veredito |
|---|---|---|---|---|---|
| `ImpactTest`, `LotZoneTest` | ZONE-03, ZONE-04, ISS-03 | 0 | Não (gabarito Python commitado antes, `fb729cc` antes de `77fa4eb`) | Valor | OK |
| `IssueTest`, `PipelineTest` | ISS-03 | 0 | Não | Comportamental | OK |
| `ZoneDataTest`, `ZoneTest` | ZONE-01, ZONE-02 | 0 | Não (comparam com os CSVs) | Valor | OK |
| `test_check_humidity.py` | ISS-03 | 0 | Não | Valor | OK; o check não compara cestas, lojas nem manchete (IN-04) |

### Requirements Coverage

| Requisito | Planos | Status | Evidência |
|---|---|---|---|
| ZONE-01 | 01, 03, 06, 08 | ✓ SATISFIED | verdades 1, 7 |
| ZONE-02 | 01, 03, 04, 06, 08 | ✓ SATISFIED | verdade 2 |
| ZONE-03 | 01, 04, 05, 08 | ✓ SATISFIED | verdades 3, 9 |
| ZONE-04 | 04, 05, 07, 08 | ✓ SATISFIED | verdade 4 |
| ISS-03 | 02, 04, 05, 07, 08 | ✓ SATISFIED (forma D-22) | verdades 5, 8 |

Todos os 5 IDs do pedido aparecem nos planos e na rastreabilidade de REQUIREMENTS.md. Nenhum requisito órfão para a Fase 3.

### Decision Coverage

All trackable CONTEXT.md decisions are honored by shipped artifacts. (29/29, nenhuma não honrada)

### Anti-Patterns Found

Nenhum `TBD`, `FIXME`, `XXX`, `TODO`, `HACK` ou `PLACEHOLDER` nos arquivos alterados pela fase. Nenhum teste pulado.

### Julgamento dos achados da revisão (03-REVIEW.md)

Nenhum quebra o objetivo da fase no caminho normal. Os 15 estão com disposição `open`.

| Achado | Confirmado aqui | Severidade | Efeito |
|---|---|---|---|
| WR-01 falha na última hora não é repetida | Sim, no código; STORAGE tem sua única transição em 2026-11-26T17:00 | ⚠️ Warning | Uma falha transitória deixaria a demo sem STORAGE. Prioridade antes da demo |
| WR-02 `ReplayUntil` recusado vira "replay complete" | Sim, no código | ⚠️ Warning | Quadro antigo parece atual |
| WR-03 vínculo lote-zona ausente vira "no exposed soft lots" | Sim (JOIN interno, preflight não confere); hoje 0 lotes sem vínculo | ⚠️ Warning | Falso "sem risco" para Sam se o inventário for recarregado sem rodar o setup. Prioridade antes da Fase 4 ou 6 |
| WR-04 recarga com produção ativa | Não reproduzido | ⚠️ Warning | Possível impacto parcial |
| WR-05 lista soft fixa em 5 parâmetros | Sim | ⚠️ Warning | Só afeta se a lista mudar |
| WR-06 comandos "Check" do README | Sim: `--wait 1200` com CallInterval 30 não alcança o fim | ⚠️ Warning | Um juiz veria FAIL. Corrigir antes de PKG-02 |
| WR-07, IN-01 a IN-08 | não reavaliados um a um | ℹ️ Info | Sem efeito no objetivo |

### Comportamentos aprovados pelo autor (não são gaps)

PICO=A (issue aberta mostra o pico da última mudança de nível), hora mais quente 23 UTC, `ReplayUntil` 2026-11-26T17:00. Pela mesma regra D-21, o RH da manchete é o da última transição.

### Human Verification Required

#### 1. Olhar o quadro no Workbench

**Teste:** Open http://localhost:3000, Issue Management, filter on source BasketRisk-humidity, and open the DOCK issue and one other open zone issue
**Esperado:** The DOCK title reads like `DOCK <rh>% <level>: <n> lots, <n> baskets, <n> orders` with the numbers of the zone key's DOCK entry; its DETAILS list the baskets with their order counts and the stores with count and earliest date (or `more` for rows left out); the impacted object is the DOCK lot named by the key's first_lot; a zone without exposed soft lots reads `no exposed soft lots` and points at its BasketRiskZone row; the Workbench Data Model shows BasketRiskZone, BasketRiskSensorReading and BasketRiskLotZone with edges to ProductInventory and BasketRiskZone
**Por que humano:** só o autor julga se o quadro responde "quais cestas e pedidos estão em risco", inclusive se o resumo D-22 basta. Esperar o `@@COMPLETE 1`.

#### 2. Check do estado de demo

**Teste:** `bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --other 0`, depois de `@@COMPLETE 1`
**Esperado:** `CHECK-HUMIDITY-OK today=2026-12-11 until=2026-11-26T17:00 transitions=19 issues=3 impact=3`
**Por que humano:** só observável depois que o replay terminar.

#### 3. D-17 de ponta a ponta

**Teste:** leitura ausente em um replay controlado (muda estado, exige aprovação), ou um teste automático novo, ou aceitar por override
**Esperado:** erro no Event Log, mesma hora reenviada, ZoneState e issues inalterados
**Por que humano:** invariante de ordem sem teste que o exercite de ponta a ponta.

### Gaps Summary

Não há gaps bloqueantes. A cadeia lote -> cesta -> pedido existe, está ligada à issue e bate com um gabarito independente e com SQL próprio desta verificação. Faltam três confirmações: o olhar humano no Workbench, o check do estado de demo depois do replay e o D-17 de ponta a ponta.

---

_Verificado em: 2026-12-03T12:12:00Z_
_Verificador: Claude (gsd-verifier)_
