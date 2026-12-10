---
phase: 02-humidity-pipeline
verified: 2026-12-10T22:00:00Z
status: passed
score: 8/8 must-haves verified (7 verified, 1 accepted by the author with documented limits)
covered_files:
  - .planning/phases/02-humidity-pipeline/02-01-PLAN.md
  - .planning/phases/02-humidity-pipeline/02-01-SUMMARY.md
  - .planning/phases/02-humidity-pipeline/02-02-PLAN.md
  - .planning/phases/02-humidity-pipeline/02-02-SUMMARY.md
  - .planning/phases/02-humidity-pipeline/02-03-PLAN.md
  - .planning/phases/02-humidity-pipeline/02-03-SUMMARY.md
  - .planning/phases/02-humidity-pipeline/02-04-PLAN.md
  - .planning/phases/02-humidity-pipeline/02-04-SUMMARY.md
  - .planning/phases/02-humidity-pipeline/02-05-PLAN.md
  - .planning/phases/02-humidity-pipeline/02-05-SUMMARY.md
  - .planning/phases/02-humidity-pipeline/02-06-PLAN.md
  - .planning/phases/02-humidity-pipeline/02-06-SUMMARY.md
  - .planning/phases/02-humidity-pipeline/02-07-PLAN.md
  - .planning/phases/02-humidity-pipeline/02-07-SUMMARY.md
  - .planning/phases/02-humidity-pipeline/02-08-PLAN.md
  - .planning/phases/02-humidity-pipeline/02-08-SUMMARY.md
  - .planning/phases/02-humidity-pipeline/02-09-PLAN.md
  - .planning/phases/02-humidity-pipeline/02-09-SUMMARY.md
  - .planning/phases/02-humidity-pipeline/02-10-PLAN.md
  - .planning/phases/02-humidity-pipeline/02-10-SUMMARY.md
  - .planning/phases/02-humidity-pipeline/02-11-PLAN.md
  - .planning/phases/02-humidity-pipeline/02-11-SUMMARY.md
  - data/humidity-expected.json
  - data/sensor-readings.csv
  - data/weather-replay.json
  - data/zones.csv
  - scripts/check_humidity.sh
  - scripts/humidity_oracle.py
  - scripts/run_tests.sh
  - scripts/test_check_humidity.py
  - scripts/test_weather_data.py
  - src/BasketRisk/Humidity/BoardState.cls
  - src/BasketRisk/Humidity/Exposure.cls
  - src/BasketRisk/Humidity/Impact.cls
  - src/BasketRisk/Humidity/Process.cls
  - src/BasketRisk/Humidity/Risk.cls
  - src/BasketRisk/Humidity/Rule.cls
  - src/BasketRisk/Humidity/Sample.cls
  - src/BasketRisk/Humidity/SampleResponse.cls
  - src/BasketRisk/Humidity/Service.cls
  - src/BasketRisk/Humidity/Weather.cls
  - src/BasketRisk/Humidity/ZoneState.cls
  - src/BasketRisk/Humidity/Zones.cls
  - src/BasketRisk/Issue/Api.cls
  - src/BasketRisk/Issue/Details.cls
  - src/BasketRisk/Issue/Operation.cls
  - src/BasketRisk/Issue/Request.cls
  - src/BasketRisk/Issue/Response.cls
  - src/BasketRisk/Setup/Production.cls
  - src/BasketRisk/Setup/SSL.cls
  - src/BasketRisk/Test/IssueTest.cls
  - src/BasketRisk/Test/MissingReadingTest.cls
  - src/BasketRisk/Test/PipelineTest.cls
  - src/BasketRisk/Test/ProductionTest.cls
  - src/BasketRisk/Test/ReplayRetryTest.cls
  - src/BasketRisk/Test/RiskTest.cls
  - src/BasketRisk/Test/RuleTest.cls
  - src/BasketRisk/Test/ServiceTest.cls
  - src/BasketRisk/Test/WeatherTest.cls
  - src/BasketRisk/Test/ZoneTest.cls
  - src/BasketRisk/TestSupport/ExposureProbe.cls
  - src/BasketRisk/TestSupport/LinkProbeProcess.cls
  - src/BasketRisk/TestSupport/LinkScratch.cls
covered_digest: "v4:sha256:02dcc54a635966f79412c9c1a1ce57ad6604aad448281ccbb76ce0a3186881b0"
behavior_unverified: 0 # a verdade 8 foi aceita pelo autor em 2026-12-02 (override abaixo) e segue carregada como PASSED (override)
overrides_applied: 1
overrides:
  - must_have: "G-02-3b: the Service and the Process can no longer wait forever on a synchronous call, and a stop request that reaches the Service during its first cycle now succeeds within the 120 s update (finite sync timeout reaching 30 s in a live deadlock)"
    reason: "Author accepted limits L1, L2 and L7 of 02-11-SUMMARY as documented, without a controlled fault injection (02-NOTES.md, ACCEPTED_LIMITS=L1,L2,L7): no real SendRequestSync has reached its 30 s timeout (L1), the stop during the first cycle is argued from the Ensemble source and the arithmetic bound (L2), and the Process can hold about 150 s above the 120 s update timeout while the Operation does not answer (L7, no value decided, risk accepted)"
    accepted_by: "author (Aziz Cotrim)"
    accepted_at: "2026-12-02"
re_verification:
  previous_status: passed
  previous_score: 8/8
  gaps_closed: []
  gaps_remaining: []
  regressions: []
deferred:
  - truth: "A real SendRequestSync reaching its 30 s timeout in a live deadlock (L1), a stop arriving during the Service's first cycle succeeding within 120 s (L2)"
    addressed_in: "accepted by the author, not scheduled in a later phase"
    evidence: "02-NOTES.md ACCEPTED_LIMITS=L1,L2,L7 (2026-12-02)"
  - truth: "Process hold of about 150 s in the worst case (reset plus four unanswered actions, 30 s each) kept below the 120 s update timeout (L7)"
    addressed_in: "accepted by the author, not scheduled in a later phase"
    evidence: "02-NOTES.md ACCEPTED_LIMITS=L1,L2,L7; no value decided, risk accepted"
advisory:
  - finding: "WR-04 (02-REVIEW.md): a guarda de asOf em Operation.CreateNew (Operation.cls:258-262) nunca dispara, porque Upsert ja validou AsOf por Impact.Chain antes"
    category: other
    reason: "Codigo morto inofensivo; achado de necessidade, fora do escopo do fix (remover codigo e decisao humana). Lido de novo agora: o bloco continua la."
    evidence_status: "lido, nao bloqueante"
  - finding: "Residuo de WR-03 (02-REVIEW-FIX.md, notas para o autor): MissingReadingTest e LotServiceTest ainda fazem DELETE/INSERT na tabela viva SC_Data.BasketRiskLotZone dentro de transacao revertida"
    category: other
    reason: "Fora da lista de arquivos da revisao e fora do ZoneTest corrigido; a janela de leitura suja existe so durante esses testes. Rodei MissingReadingTest agora com a producao ligada e nao houve falha nem alteracao (120 linhas vivas depois)."
    evidence_status: "lido; nao reproduzido como falha"
  - finding: "Decisao pendente do autor sobre WR-01 (02-REVIEW-FIX.md): CriticalThreshold igual a AlertThreshold e aceito por CheckSettings"
    category: other
    reason: "O fixer registrou a escolha e pediu confirmacao; nenhum valor foi inventado. Nao afeta os valores decididos 50/60/2/2."
    evidence_status: "documentado"
  - finding: "IN-01..IN-09 (02-REVIEW.md), nenhum corrigido por estar fora do escopo critical_warning: lista de acoes por substring, ReplayStop recusado logado como 'replay complete', Zones.Get/TempAt sem checar SQLCODE, impacto de issue reaberta, numeros de zona fixos em testes, espera de 30 s por chamada (igual a L7), ramo GRACE=alert so em teste, repeticao de poll vivo sem efeito, weather_up.sh sem SCO_CONTAINER"
    category: other
    reason: "Informativos; nenhum prejudica HUM-01..05, ISS-01, ISS-02, ISS-04 nem o caminho normal"
    evidence_status: "lido, nao bloqueante"
  - finding: "Pico mostrado em issue ainda critica e o do ultimo estado (A3, issueData so e reescrito em mudanca de estado). Hoje DOCK mostra peak 72.3 (11-22T10:00Z) na issue e 81.7 (11-26T17:00) no ZoneState."
    category: other
    reason: "Decisao PICO=A do autor (03-NOTES.md); check_humidity.sh (i) ja codifica essa regra"
    evidence_status: "documentado"
---

# Fase 2: Relatorio de Verificacao do Humidity Pipeline

**Objetivo da fase:** As Sam, I want one SCO issue per warehouse zone that turns critical when humidity stays high, so that I see problem zones early.
**Verificado em:** 2026-12-10T22:00:00Z
**Status:** passed
**Re-verificacao:** Sim, apos as correcoes da revisao de codigo. O relatorio anterior (2026-12-10T12:00Z, `passed`) ficou obsoleto porque tres commits mudaram arquivos cobertos depois dele: `f26561e` (WR-01, `Process.CheckSettings`), `72c3c12` (WR-02, `Operation.DoReset` pula uid de outra caixa) e `5fe61bf` (WR-03, ZoneTest em copia privada via `src/BasketRisk/TestSupport/`). Refiz a verificacao contra o codigo e a producao de agora, sem confiar em nenhum SUMMARY.

## Veredito

Status `passed`. Nenhuma verdade falhou, nenhum bloqueador, nenhum marcador de divida. A verdade 8 segue aceita pelo autor com os limites L1, L2 e L7 (02-NOTES.md, `ACCEPTED_LIMITS=L1,L2,L7`); a aceitacao continua valida porque as tres chamadas `SendRequestSync` do codigo da fase (`Process.cls:79`, `Process.cls:99`, `Service.cls:394`) ainda passam `..#SYNCTIMEOUT` (=30), nenhum dos tres commits tocou esse trecho, e nenhuma delas foi exercitada em atraso real desde entao.

Valores decididos conferidos no codigo e na producao viva, inalterados: alerta 50 (`Process.AlertThreshold`, `InitialExpression = 50`), critico 60, `ConsecutiveHours` 2, `HoursToClose` 2, `Rule.GRACE = "keep"`, `SYNCTIMEOUT` 30, `APPLYUPDATETIMEOUT` 120. O `Status()` vivo mostra `AlertThreshold=50`, `CriticalThreshold=60`, `ConsecutiveHours=2`, `HoursToClose=2`. As correcoes so validam os valores (`CheckSettings` recusa, nunca substitui); nao ha valor novo nem padrao novo.

O que mudou desde o relatorio anterior e que eu conferi de forma explicita:

1. **WR-01 corrigido (`f26561e`).** `Process.OnRequest` chama `CheckSettings(alert,crit,hours,toClose)` antes de qualquer entrada de zona. Recusa limiar nao numerico, critico abaixo do alerta, e `ConsecutiveHours`/`HoursToClose` que nao sejam inteiros >= 1. Em recusa registra erro e devolve o status de erro, entao o Service guarda a hora e nada e enviado nem gravado. Chamada viva: `CheckSettings(50,60,2,2)` devolve 1 (OK); `CheckSettings(50,60,0,2)` devolve `ERROR #5001: ConsecutiveHours and HoursToClose must be whole numbers of 1 or more (got 0 and 2)`. O defeito antigo (`ConsecutiveHours=0` abrindo issue critica com RH 40) esta fechado no ponto de entrada. `PipelineTest.TestInvalidSettingsFailTheSample` passou.
2. **WR-02 corrigido (`72c3c12`).** `Operation.DoReset` agora conta como `skipped` (nunca `failed`) o uid que o `%STARTSWITH` (sem diferenca de caixa) devolveu mas nao comeca com o prefixo na caixa exata, e nao o apaga. `resp.Ok=(failed=0)` deixa de travar o replay por um uid alheio. A mensagem passou a `deleted N, failed M, skipped K`. `IssueTest.TestResetOnlyPrefix` e o novo `TestResetSkipsForeignCase` passaram.
3. **WR-03 corrigido (`5fe61bf`).** `Exposure` ganhou a constante de classe `LINKTABLE` (padrao `SC_Data.BasketRiskLotZone`, usada em `CheckLinks` como constante de compilacao, nao como entrada), `Process` ganhou o ponto `LinkCheck()` que `ZoneInputs` chama, e as classes `BasketRisk.TestSupport.{LinkScratch,ExposureProbe,LinkProbeProcess}` leem uma copia privada. O comportamento de producao nao muda (`LinkCheck()` chama `Exposure.CheckLinks()` sobre a tabela viva). Estado vivo agora: `SC_Data.BasketRiskLotZone` com 120 linhas, `BasketRisk_TestSupport.LinkScratch` com 0. `ZoneTest.TestMissingLinkFailsLoud` e `TestNonSoftLinkIgnored` passaram sem escrever na tabela viva.

Itens de fases posteriores ja registrados no relatorio anterior (D-25 `ReplayUntil`, zonas e sensores proprios, `Issue.Details`/`Impact`) seguem validos e nao foram reabertos.

## Verdades Observaveis

| # | Verdade | Status | Evidencia |
|---|---|---|---|
| 1 | SC1: sem variavel de ambiente, le o clima gravado; alerta com RH >= 50 por 2 h consecutivas, critico em >= 60; duracao ajustavel | VERIFIED | `RuleTest`, `WeatherTest`, `ServiceTest`, `ReplayRetryTest`, `MissingReadingTest` passaram na minha execucao. `Rule.Evaluate` compara sem arredondar; `hours`, `hoursToClose` e limiares sao argumentos vindos dos settings do Process (50/60/2/2 vistos no `Status()` vivo), agora validados por `CheckSettings`. `@@SOURCE` vivo: `mode=replay host=weather-mock today=2026-12-11 until=2026-11-26T17:00`. `humidity_oracle.py --check` deu `ORACLE-MATCH`. |
| 2 | SC2: variavel de ambiente faz o Service ler o Open-Meteo vivo sem chave; remove-la volta ao replay | VERIFIED (evidencia gravada) | `Weather.ENVVAR`, `Mode()` e `Describe()` leem a variavel; `WeatherTest` cobre vivo quando definida e replay quando vazia. A troca real esta gravada em 02-NOTES.md; nao a repeti porque exige recriar o container. O retorno ao replay eu vi ao vivo agora. As tres correcoes nao tocam `Weather.cls`. |
| 3 | SC3: RH calculada por `BasketRisk.Humidity.Risk` em Embedded Python, deterministica | VERIFIED | `Risk.cls` declara `Language = python`; `Rh` e funcao pura; `RiskTest` passou. Arquivo nao alterado pelas correcoes. |
| 4 | SC4: exatamente uma issue SCO por zona em risco; severidade sobe na mesma issue; fecha quando normaliza | VERIFIED | Consulta viva em `SC_Data.Issue` por `uid %STARTSWITH 'BasketRisk-humidity-'`: tres linhas, `BasketRisk-humidity-DOCK` e `-RECEIVING` severidade 3, `-STORAGE` severidade 2, todas `open`, uma por zona. `IssueTest` e `PipelineTest` passaram contra o SCO real. `check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --other 0` ao vivo: `CHECK-HUMIDITY-OK ... transitions=19 issues=3 impact=3`. A correcao WR-02 nao muda `Upsert`, so o reset. |
| 5 | SC5: Today padrao 2026-12-11, configuravel, pipeline avalia o clima relativo a ele | VERIFIED | `Service.Today` com `InitialExpression = "2026-12-11"`; `Status()` vivo mostra `Today=2026-12-11`; `WeatherTest` passou. O corte `ReplayUntil` vem de D-25 (decisao registrada, nao desvio). |
| 6 | G-02-2: a issue guarda o pico de RH em horas criticas, sua hora e a contagem de episodios criticos; sobrevive a lower, close e reopen | VERIFIED | `RuleTest` e `PipelineTest` passaram; `ORACLE-MATCH` com `episodes=DOCK:3,RECEIVING:1,STORAGE:0,PICKING:0` nas tres corridas; `check_humidity.sh` vivo confere as checagens de pico e episodios. |
| 7 | G-02-3a: `Apply` faz um unico `UpdateProduction(120,0)` sem laco de retentativa e reporta o erro; Enable e varios settings viram uma atualizacao; Status mostra uma linha de job por item | VERIFIED | `ProductionTest` passou. `Production.cls` nao foi alterado pelas correcoes. `Status()` vivo: `@@JOB` com `state=Alive` para Service e Process (e Operation), `@@JOBS-MISSING 0`, `@@NEEDSUPDATE 0`, `@@RUNNING 1`. |
| 8 | G-02-3b: Service e Process esperam no maximo 30 s numa chamada sincrona; nenhuma chamada espera para sempre | PASSED (override), aceito pelo autor | Codigo presente e ligado: `Process.cls:79`, `Process.cls:99` e `Service.cls:394` passam `..#SYNCTIMEOUT` (=30) e o resultado passa por `Service.Answered`. Comportamento nunca exercitado por teste nem evento real. Override: autor aceitou L1, L2 e L7 em 2026-12-02 (02-NOTES.md). Nao provado; aceito. |

**Pontuacao:** 8/8: 7 verificadas por evidencia, 1 (verdade 8) PASSED (override) por aceitacao do autor. Behavior-unverified: 0 depois do override.

## Cobertura de Requisitos

Cruzei os IDs `requirements:` dos onze PLAN.md (02-01 a 02-11) com o REQUIREMENTS.md. A uniao dos PLAN e exatamente HUM-01, HUM-02, HUM-03, HUM-04, HUM-05, ISS-01, ISS-02, ISS-04; todos marcados `[x]` e `Phase 2 / Complete` na tabela de rastreio.

| Requisito | Status | Evidencia |
|---|---|---|
| HUM-01 | SATISFIED | Verdade 1: Service le o clima por HTTP do `weather-mock` (replay padrao); `@@SOURCE host=weather-mock` |
| HUM-02 | SATISFIED (evidencia gravada) | Verdade 2: troca por `BASKETRISK_WEATHER_URL`, sem chave de API |
| HUM-03 | SATISFIED | Verdade 3: `Risk.Rh` em Embedded Python a partir do ponto de orvalho externo, temperatura da zona e fator de corrente |
| HUM-04 | SATISFIED | Verdades 1 e 6: alerta >= 50, critico >= 60 apos 2 h consecutivas, duracao ajustavel e agora validada |
| HUM-05 | SATISFIED | Verdade 5: Today configuravel, padrao 2026-12-11 |
| ISS-01 | SATISFIED | Verdade 4: uma issue por zona em risco (uid derivada da zona) |
| ISS-02 | SATISFIED | Verdades 4 e 6: severidade sobe e desce na mesma issue |
| ISS-04 | SATISFIED | Verdade 4: fecha apos 2 h abaixo do limiar de alerta (decisao do autor, setting `HoursToClose`) |

Nenhum requisito orfao: o REQUIREMENTS.md mapeia para a Fase 2 apenas esses oito IDs. ISS-03 pertence a Fase 3.

## Artefatos Obrigatorios

| Artefato | Status | Detalhes |
|---|---|---|
| `src/BasketRisk/Humidity/{Service,Process,Risk,Rule,Zones,Exposure,Weather,ZoneState,Sample,SampleResponse,BoardState,Impact}.cls` | VERIFIED | Presentes, substantivos, compilados (testes rodam contra eles) e ligados Service para Process para Operation. `Process.CheckSettings` e `Process.LinkCheck` novos e chamados; `Exposure.LINKTABLE` usado em `CheckLinks` |
| `src/BasketRisk/Issue/{Operation,Api,Request,Response,Details}.cls` | VERIFIED | `DoReset` com `skipped`; criar, atualizar, reabrir e fechar inalterados |
| `src/BasketRisk/Setup/{Production,SSL}.cls` | VERIFIED | Um unico `UpdateProduction`; `Status()` lido ao vivo |
| `src/BasketRisk/TestSupport/{LinkScratch,ExposureProbe,LinkProbeProcess}.cls` | VERIFIED | Novos; ligados a `ZoneTest` (copia privada, tabela vazia depois dos testes) |
| `data/humidity-expected.json`, `scripts/humidity_oracle.py` | VERIFIED | `ORACLE-MATCH` com as tres corridas |
| `scripts/check_humidity.sh`, `scripts/test_check_humidity.py` | VERIFIED | `CHECK-HUMIDITY-OK` vivo; 26 testes de host OK |
| `src/BasketRisk/Test/*` da fase (Issue, Pipeline, Production, Risk, Rule, Service, Weather, Zone, MissingReading, ReplayRetry) | VERIFIED | Dez classes passaram |

## Verificacao de Ligacoes (Key Links)

| De | Para | Via | Status |
|---|---|---|---|
| Service | Process | `SendRequestSync(..., ..#SYNCTIMEOUT)` e `Answered` | WIRED |
| Process | `CheckSettings` | primeira chamada de `OnRequest`; erro devolve o status e nao envia nada | WIRED |
| Process | `Rule.Evaluate`/`Track` | `Step` passa RH em dupla precisao, nivel antigo e novo, pico e episodios; grava `ZoneState` | WIRED |
| Process | `Exposure.CheckLinks` | via `LinkCheck()` chamado por `ZoneInputs` (tabela viva em producao) | WIRED |
| Process | Operation | `Issue.Request`; `MarkApplied` so quando `resp.Ok` | WIRED |
| Operation | SCO issue | `Api.Get`/`Create`/`Update` com uid `prefixo+zona`; reset com `skipped` | WIRED (3 linhas vivas) |
| Process | `Risk.Rh` | RH vem do Embedded Python | WIRED |
| `check_humidity.sh` | chaves de respostas | `humidity-expected.json` e `zone-expected.json` | WIRED (`CHECK-HUMIDITY-OK` vivo) |
| Production.Enable/SetSettings/SetSetting | Apply | cada um termina em um `Apply()` | WIRED |

## Rastreio de Fluxo de Dados (Nivel 4)

| Valor | Fonte | Dado real | Status |
|---|---|---|---|
| nivel, `peakRh`, `peakHour`, `criticalEpisodes` da issue | clima gravado, `Zones`, `Risk.Rh`, `Rule`, `ZoneState`, `Issue.Request`, `SC_Data.Issue.issueData` | Sim: producao viva bate com o oraculo independente | FLOWING |
| linhas `@@JOB` | `Ens.Job:Enumerate` | Sim: jobs vivos | FLOWING |

## Verificacoes de Comportamento e Execucao de Testes (minha execucao, 2026-12-10)

| Verificacao | Comando | Resultado | Status |
|---|---|---|---|
| Testes IRIS da fase | `bash scripts/run_tests.sh IssueTest PipelineTest ProductionTest RiskTest RuleTest ServiceTest WeatherTest ZoneTest MissingReadingTest ReplayRetryTest` | dez classes `passed`, 2442 `(passed)`, nenhum `FAILED`, `All PASSED`, RC=0; inclui `TestInvalidSettingsFailTheSample`, `TestResetSkipsForeignCase`, `TestResetOnlyPrefix`, `TestMissingLinkFailsLoud`, `TestNonSoftLinkIgnored` | PASS |
| Testes de host (check) | `python3 -I scripts/test_check_humidity.py` | 26 testes OK | PASS |
| Testes de host (clima) | `python3 -I scripts/test_weather_data.py` | 13 testes OK | PASS |
| Oraculo contra a chave | `python3 -I scripts/humidity_oracle.py --weather data/weather-replay.json --grace keep --zones data/zones.csv --readings data/sensor-readings.csv --run 2026-12-11 --run 2026-12-11@2026-11-26T23:00 --run 2026-12-11@2026-11-26T17:00 --check data/humidity-expected.json` | `ORACLE-MATCH` | PASS |
| Producao viva contra a chave | `bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --other 0` | `CHECK-HUMIDITY-OK today=2026-12-11 until=2026-11-26T17:00 transitions=19 issues=3 impact=3` | PASS |
| Estado da producao, somente leitura | `Production.Status()` via `scripts/iris.sh` | itens habilitados, jobs `Alive`, `@@JOBS-MISSING 0`, `@@NEEDSUPDATE 0`, `@@RUNNING 1`, `@@SSL 1` | PASS |
| Issues vivas no SCO | `SELECT uid,status,severity FROM SC_Data.Issue WHERE uid %STARTSWITH ?` | DOCK sev 3, RECEIVING sev 3, STORAGE sev 2, todas `open` | PASS |
| Validacao de settings ao vivo | `Process.CheckSettings(50,60,2,2)` e `(50,60,0,2)` | `1` e `ERROR #5001 ... whole numbers of 1 or more (got 0 and 2)` | PASS |
| Tabela viva de links intacta | `SELECT COUNT(*)` em `SC_Data.BasketRiskLotZone` e `BasketRisk_TestSupport.LinkScratch` | 120 e 0 | PASS |
| Marcadores de divida | `grep TBD|FIXME|XXX|TODO|HACK` nos arquivos da fase (inclui `TestSupport`) | nenhum | PASS |
| Chamadas sincronas | `grep SendRequestSync` em `src/` fora de Test e dos dubles de `TestSupport` | tres chamadas (`Process.cls:79`, `:99`, `Service.cls:394`), todas com `..#SYNCTIMEOUT` | PASS |

Nao recompilei as classes (`compile.sh` altera o container) e nao reiniciei, habilitei nem apliquei nada na producao. A arvore de trabalho esta limpa em `src/` (so `.planning/research/` nao rastreado), e as chamadas vivas acima (`CheckSettings`, mensagem do reset coberta por teste, tabela `LinkScratch` existente) mostram que o codigo compilado no container inclui os tres commits de correcao.

## O que NAO re-executei, e por que

- A troca real para o Open-Meteo vivo e a volta: exige recriar o container. Evidencia gravada em 02-NOTES.md.
- Qualquer `SendRequestSync` chegando de fato a 30 s (L1): nunca exercitado em lugar nenhum.
- Edicao real de `ConsecutiveHours=0` no Portal com a producao ligada: proibido editar settings aqui. O comportamento esta coberto por `TestInvalidSettingsFailTheSample` (amostra de prova com `ConsecutiveHours=0` erra, nao envia nada e deixa o `ZoneState` intacto) e pela chamada direta a `CheckSettings`.
- `Enable`, `SetSettings`, `Apply`, reinicio de hosts: proibidos para mim aqui.

## Probe Execution

Nenhum `probe-*.sh` declarado nesta fase. Nao se aplica.

## Anti-Patterns Encontrados

| Arquivo | Linha | Padrao | Severidade | Impacto |
|---|---|---|---|---|
| (nenhum) | | `TBD`, `FIXME`, `XXX`, `TODO`, `HACK` | nenhum | sem marcadores de divida |

## Revisao de Codigo (02-REVIEW.md e 02-REVIEW-FIX.md)

0 criticos, 4 avisos, 9 informativos. WR-01, WR-02 e WR-03 foram corrigidos e eu confirmei cada correcao no codigo, em teste e ao vivo (acima). O fixer marcou WR-01 como "requer verificacao humana (logica/validacao)"; a validacao esta provada por teste e chamada direta, e a unica escolha em aberto (limiar critico igual ao de alerta e aceito) e do autor e nao muda nenhum valor decidido. WR-04 e IN-01..IN-09 nao foram corrigidos (fora do escopo `critical_warning`); estao no `advisory:` do frontmatter, nenhum bloqueia a fase.

## Verificacao Humana Necessaria

Nenhuma pendente. Os itens humanos do ciclo anterior (painel DETAILS do Workbench, UAT teste 9 `pass`; decisao do autor sobre a verdade 8) seguem resolvidos e as tres correcoes nao os reabrem: `02-UAT.md` esta `status: complete`. Uma confirmacao opcional do autor: se `CriticalThreshold` igual a `AlertThreshold` deve ser recusado (hoje e aceito).

## Itens Aceitos (autor, 2026-12-02), ainda validos

| # | Item | Aceito por | Consequencia |
|---|---|---|---|
| L1 | Nenhum `SendRequestSync` real chegou ao timeout de 30 s | autor | Verdade 8 carregada como PASSED (override); espera limitada presente e ligada, nunca exercitada |
| L2 | Parada chegando no primeiro ciclo do Service e bem sucedida em 120 s e argumentada, nao exercitada | autor | idem |
| L7 | O Process pode segurar cerca de 150 s (acima dos 120 s) se a Operation nao responder; nenhum valor decidido | autor | risco aceito; nenhum parametro inventado (IN-06 do review repete a mesma observacao) |

Nao aceitos, seguem como risco consultivo: L4 (atualizacao concorrente do `Ens.ScheduleHandler`, inexplicada, fora do nosso codigo) e as classificacoes L3 e L5 do relatorio anterior.

## Resumo de Lacunas

Sem lacunas. O objetivo da fase se sustenta no codigo e na producao viva de agora: tres issues SCO, uma por zona em risco, severidade que sobe e desce na mesma issue, pico e episodios gravados, producao concordando com um oraculo independente, valores decididos 50/60/2/2 e `GRACE=keep` inalterados. As tres correcoes da revisao fecharam riscos de robustez (settings invalidos, uid de outra caixa travando o reset, teste mexendo na tabela viva) sem regredir nenhum requisito de HUM-01..05, ISS-01, ISS-02 e ISS-04.

---

_Verificado: 2026-12-10T22:00:00Z_
_Verificador: Claude (gsd-verifier)_
