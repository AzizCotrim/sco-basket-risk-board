# Phase 2: Humidity Pipeline - Pattern Map

**Mapped:** 2026-12-01
**Files analyzed:** 27 (new; no existing file is modified, except `.gitignore` is not touched)
**Analogs found:** 4 reais / 27 (o repositorio ainda nao tem `src/`; quase tudo e greenfield)

## Achado principal

- `src/` NAO existe. Nenhuma classe ObjectScript esta versionada. O unico codigo versionado e `scripts/remap_dataset.py` e `setup.sh`.
- `build/` esta no `.gitignore` e `git ls-files build` retorna vazio. Portanto `build/spike/*.cos`, `build/spike/run-cos.sh` e `build/workbench.override.yml` NAO sao analogos validos (gate de arquivo rastreado). Eles servem so como fonte de receita local. A copia rastreada das receitas esta em `.planning/phases/01-sco-spike/SPK-01-issue-lifecycle.md`, `SPK-02-lots-bom.md`, `SPK-spike-notes.md`. O planner deve citar esses `.md` e o RESEARCH.md (padroes 1 a 5), nao `build/`.
- Para classes ObjectScript, a fonte de padrao e o RESEARCH.md (Pattern 1 a 5, verificados no container) e as convencoes de `CLAUDE.md`.

## File Classification

| New file | Role | Data Flow | Closest Analog | Match |
|---|---|---|---|---|
| `scripts/record_weather.py` | utility (one-off CLI) | batch / file-I/O | `scripts/remap_dataset.py` | exact (mesmo papel e estilo) |
| `scripts/weather_mock.py` | service (static HTTP) | request-response | RESEARCH.md "Weather mock (stdlib)" | no repo analog |
| `scripts/test_weather_data.py` | test (host unittest) | file-I/O | `scripts/remap_dataset.py` (estilo stdlib/Path) | partial |
| `scripts/run_tests.sh`, `scripts/check_humidity.sh` | utility (shell) | batch | `setup.sh` (bash header, `set -e`, `cd "$(dirname "$0")"`) | role-match |
| `docker-compose.basketrisk.yml` | config | n/a | RESEARCH.md "Compose override"; `build/workbench.override.yml` (UNTRACKED, so so referencia de forma) | partial |
| `data/weather-replay.json` | data | file-I/O | none | none |
| `src/BasketRisk/Humidity/Risk.cls` | utility (Embedded Python) | transform | RESEARCH.md Pattern 1 | no repo analog |
| `src/BasketRisk/Humidity/Zones.cls` | service (lookup) | CRUD read | none (RESEARCH D-14) | none |
| `src/BasketRisk/Humidity/ZoneState.cls` | model (%Persistent) | CRUD | none | none |
| `src/BasketRisk/Humidity/Rule.cls` | service (pure state machine) | transform | RESEARCH Pattern 2 | no repo analog |
| `src/BasketRisk/Humidity/Sample.cls`, `Issue/Request.cls`, `Issue/Response.cls` | model (Ens messages) | event-driven | none | none |
| `src/BasketRisk/Humidity/Service.cls` | service (Ens.BusinessService) | request-response + polling | RESEARCH Pattern 5 | no repo analog |
| `src/BasketRisk/Humidity/Process.cls` | service (Ens.BusinessProcess) | event-driven | none | none |
| `src/BasketRisk/Issue/Api.cls` | utility (wrapper SCO) | request-response | RESEARCH Pattern 3 + SPK-01-issue-lifecycle.md | no repo analog |
| `src/BasketRisk/Issue/Operation.cls` | service (Ens.BusinessOperation) | CRUD | RESEARCH Pattern 4 | no repo analog |
| `src/BasketRisk/Setup/Production.cls` | config (idempotent installer) | batch | RESEARCH "Production install" | no repo analog |
| `src/BasketRisk/Test/RiskTest.cls`, `RuleTest.cls`, `ZoneTest.cls` | test (%UnitTest) | transform | RESEARCH "Validation Architecture" | no repo analog |

## Pattern Assignments

### `scripts/record_weather.py` (utility, batch / file-I/O)

**Analog:** `scripts/remap_dataset.py` (rastreado, 142 linhas)

**Header / docstring + stdlib only** (linhas 1-14):
```python
#!/usr/bin/env python3
"""Rename the contest CSV headers to SCO data model column names.
...
Usage:
    python3 scripts/remap_dataset.py dataset build/dataset_sco
"""
import csv
import sys
from pathlib import Path
```
**CLI + main guard** (linhas ~128-142):
```python
def main() -> None:
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    src_dir, dst_dir = Path(sys.argv[1]), Path(sys.argv[2])
    dst_dir.mkdir(parents=True, exist_ok=True)
    ...
if __name__ == "__main__":
    main()
```
**Saida** (linhas ~100-120): imprime uma linha `ok     <nome>: N rows | ...` por arquivo; `skip` quando nao ha mapeamento. Copiar: `pathlib.Path`, type hints, `sys.exit(__doc__)` em uso errado, mensagens curtas ok/skip. Trocar `csv` por `urllib.request` + `json`. A reescrita `2025-` -> `2026-` nos valores `hourly.time` (D-18) e feita por string replace; a janela fixa nao tem dia bissexto. URL gravada: `https://archive-api.open-meteo.com/v1/archive?latitude=40.264070&longitude=-76.795410&start_date=2025-11-20&end_date=2025-12-11&hourly=temperature_2m,dew_point_2m` (RESEARCH "Code Examples"). Validar 528 horas, sem nulos, antes de gravar em `data/weather-replay.json`.

### `scripts/weather_mock.py` (service, request-response)

Sem analogo no repo. Usar o trecho de RESEARCH.md "Weather mock (stdlib)": `ThreadingHTTPServer` na porta 8080, devolve o JSON inteiro para QUALQUER caminho GET (`python -m http.server` devolve 404 em `/v1/forecast`), `log_message` silenciado, le `/data/weather-replay.json`.

### `scripts/run_tests.sh`, `scripts/check_humidity.sh` (utility, batch)

**Analog:** `setup.sh` linhas 1-8 (bash):
```bash
#!/bin/bash
# <o que faz e como usar>
set -e
cd "$(dirname "$0")"
ROOT=$(pwd)
command -v docker >/dev/null || { echo "Docker is required."; exit 1; }
```
Para o conteudo do comando, usar o runner verificado em RESEARCH "Validation Architecture":
```bash
docker exec -u root sco-ce-setup-sco-1 rm -rf /tmp/ut && docker cp src/. sco-ce-setup-sco-1:/tmp/ut
docker exec -i sco-ce-setup-sco-1 iris session iris -U SC <<'EOF'
set ^UnitTestRoot="/tmp/ut"
do ##class(%UnitTest.Manager).RunTest("BasketRisk/Test","/nodelete")
kill ^UnitTestRoot
halt
EOF
```
Aprovado = "All PASSED" na saida. Ideia de gate de erro (do `run-cos.sh` local, nao rastreado, so como ideia): gravar log, falhar se aparecer `^<[A-Z][A-Z ]*>` ou faltar uma linha `SCRIPT-END`. Nunca declarar sucesso sem ler a saida de compilacao (CLAUDE.md).

### `docker-compose.basketrisk.yml` (config)

Copiar de RESEARCH "Compose override". Pontos fixos: sem chave `version:`; `sco.environment: BASKETRISK_WEATHER_URL=${BASKETRISK_WEATHER_URL:-}`; volumes relativos usam `../data` e `../scripts/...` (resolvem contra o primeiro `-f`, Pitfall 12); sem `ports:` para o mock. Uso: `docker compose -f sco-ce-setup/docker-compose.yml -f docker-compose.basketrisk.yml up -d`. Forma de override no mesmo estilo: `services: <svc>: environment/volumes` (como `build/workbench.override.yml`, nao rastreado).

### `src/BasketRisk/Humidity/Risk.cls` (Embedded Python, transform)

**Fonte:** RESEARCH Pattern 1 (compilado via LoadDir no container). Copiar integralmente:
```objectscript
Class BasketRisk.Humidity.Risk Extends %RegisteredObject [ Language = python ]
{
ClassMethod Rh(tdOut As %Double, tZone As %Double, factor As %Double, tdBase As %Double) As %Double
{
    import math
    A = 17.625
    B = 243.04
    def es(t):
        return math.exp(A * t / (B + t))
    td = factor * tdOut + (1.0 - factor) * tdBase
    return 100.0 * es(td) / es(tZone)
}
}
```
Sem arredondamento dentro de `Risk`. Vetores de teste: `Rh(6,14,0.8,5)=57.74339705866839`, `Rh(8,18,0.25,6)=46.942992338203`, `Rh(14,14,1,5)=100.0`, `Rh(0,20,0,7)=42.883660259810405`. Apenas stdlib `math`. Unico Python do projeto.

### `src/BasketRisk/Humidity/Rule.cls` (service, transform, pura)

**Fonte:** RESEARCH Pattern 2. ClassMethod puro (sem Ens, sem SQL), entradas/saidas simples para `%UnitTest`:
```
ha = RH >= alertTh ? ha+1 : 0
hc = RH >= critTh  ? hc+1 : 0
hb = RH >= alertTh ? 0 : hb+1
desired = hc>=N -> critical ; ha>=N -> alert ; level!=none and hb>=hoursToClose -> none ; else keep
```
Comparar o double sem arredondar (Pitfall 10). A leitura "manter nivel durante a carencia" e a assuncao A6 (Open Question 1): o autor decide; nao inventar.

### `src/BasketRisk/Humidity/ZoneState.cls` (model, CRUD)

Sem analogo. Seguir D-22: `%Persistent`, uma linha por zona, indice unico em `ZoneId`, propriedades: sequencias `Ha/Hc/Hb`, `Level`, `AppliedLevel` (so atualizado apos o Operation responder OK, Pattern 2), `IssueUid`, `LastHour` (idempotencia por hora, Pitfall 6). Tabela SQL resultante: `BasketRisk_Humidity.ZoneState`. Consultas por SQL parametrizado.

### `src/BasketRisk/Humidity/Service.cls` (service, polling HTTP)

**Fonte:** RESEARCH Pattern 5 (esqueleto; assinaturas verificadas via %Dictionary). Estrutura: `Extends Ens.BusinessService`, `Parameter ADAPTER = "Ens.InboundAdapter"`, `Parameter SETTINGS`, propriedade `Today` (default `2026-12-11`), `TargetConfigName`, `Cursor` em memoria, `OnInit` zera o cursor e marca `NeedsReset`. Env var lida a cada ciclo: `$system.Util.GetEnviron("BASKETRISK_WEATHER_URL")` (vazio = replay). Split de URL: `do ##class(%Net.URLParser).Parse(url,.c)` (usa `do`). Em erro HTTP: `$$$LOGERROR`, nao avancar o cursor, `quit $$$OK` (D-20). HTTPS so no modo live com SSLConfig dedicado `BasketRisk.OpenMeteo` (`VerifyPeer=1`), nunca `DefaultSSL` nem `ISC.FeatureTracker.SSL.Config`.

**Lat/lon (Pitfall 2, corrige D-16):** `latitude`/`longitude` vem vazios; ler `coordinates` ("40.264070, -76.795410"):
```objectscript
set st=##class(%SQL.Statement).%New()
set sc=st.%Prepare("SELECT coordinates FROM SC_Data.Location WHERE type = ? AND status = ?")
set rs=st.%Execute("Warehouse","Active")
```
Este padrao `%SQL.Statement` com `?` e o mesmo dos spikes (`lots-bom.cos`: `%Prepare(...)` / `%Execute("PART001")` / `while rs.%Next() { rs.%Get("col") }`), documentado em `.planning/phases/01-sco-spike/SPK-02-lots-bom.md`.

### `src/BasketRisk/Issue/Api.cls` (utility, request-response) e `Operation.cls` (CRUD)

**Fonte:** RESEARCH Pattern 3 e 4; receitas de chamada em `.planning/phases/01-sco-spike/SPK-01-issue-lifecycle.md`. Stubs obrigatorios antes de qualquer chamada (padrao dos spikes, `issue-life-1.cos` local):
```objectscript
set %request=##class(%CSP.Request).%New(),%response=##class(%CSP.Response).%New()
set r=##class(SC.Core.API.Data.IssueApiImpl).CreateIssue({"uid":u,...})
set bad=$select($isobject(r):(r.%Get("Status")="Error"),1:0)
```
No wrapper, usar `new %request, %response` para nao vazar variaveis. Regras de retorno (Pitfall 1): sucesso de create/update = string JSON; `GetIssueById(uid,.code)` e `CloseIssue(uid,body,.code)` leem `.code`, NAO `%response.Status`; delete = objeto `Status="Success"`. Nunca `SyncIssue` (D-06). Fluxo do Operation: `get(uid)`; 404 -> `create`; 200/closed -> reabrir com `{"status":"open","resolutionNote":"","resolutionType":"",...}`; 200/open -> `update`; fechar = `CloseIssue` com comentario < 200 chars + `get` de confirmacao (D-05). Reset (D-21): `SELECT uid FROM SC_Data.Issue WHERE uid %STARTSWITH ?` com bind `BasketRisk-humidity-`, afirmar o prefixo em cada uid antes de `DeleteIssue`. Limites: description <= 128, issueData <= 512, issueRegion <= 32, `impactedObjectType="ProductInventory"` (nao `SC_Data.ProductInventory`), `triggerType="API"`, `source="BasketRisk-humidity"`.

**Severidade (D-01):** esperado alerta=2, critico=3 (Workbench `bandOf`: >=3 High, 2 Medium, 1 Low). Confirmar com a checagem de duas issues (1 e 5) antes de fixar.

### `src/BasketRisk/Setup/Production.cls` (config, batch)

**Fonte:** RESEARCH "Production install" + skill `sco-workbench/backend/.claude/skills/manage-production/SKILL.md` (so leitura). `Install()` idempotente sobre `Ens.Config.Production.%OpenId("SC.Core.BP.SCDefaultProduction")`: achar-ou-criar item por `Name`, `Enabled=0`, `PoolSize=1` (nunca 0), settings `Target="Host"` (`Today`) e `Target="Adapter"` (`CallInterval`), `%Save`, `Ens.Director.UpdateProduction()`. Preservar os 7 itens SCO existentes. Hosts ficam desabilitados ate checkpoint humano. A sequencia exata e A2 (assumida): testar primeiro com item descartavel.

### `src/BasketRisk/Test/*.cls` (test, transform)

Estender `%UnitTest.TestCase`, caminho espelha o pacote (`BasketRisk/Test/RiskTest.cls`) para o runner com `^UnitTestRoot`. Gabarito escrito antes de rodar (D-25), com `Rh` nos vetores acima e a tabela de transicoes do RESEARCH Pattern 2 recalculada por um oraculo Python independente (stdlib, le `data/weather-replay.json`).

## Shared Patterns

### Convencoes (CLAUDE.md)
Pacote `BasketRisk`, uma `.cls` por classe, caminho espelha o pacote em `src/`; nomes `.Service/.Process/.Operation`; SQL sempre parametrizado; regras de negocio em Process/Service/Rule, nunca na camada REST; comentarios, README e commits em ingles; Conventional Commits.

### Compilar e carregar (CLAUDE.md)
```bash
docker cp src/. sco-ce-setup-sco-1:/tmp/src
docker exec -i sco-ce-setup-sco-1 iris session iris -U SC <<'EOF'
do $system.OBJ.LoadDir("/tmp/src","ck",.err,1)
halt
EOF
```
Ler a saida; nunca reportar sucesso sem compilar. Blocos `{ }` multilinha em `iris session` quebram (Pitfall 11): usar metodos de classe ou uma linha.

### Tratamento de erro
Servico: `$$$LOGERROR` + nao avancar estado + `quit $$$OK`. Operation: devolver `$$$ERROR`/Response com `Ok=0` para que `AppliedLevel` nao mude e o proximo ciclo repita (D-05, D-20).

### Validacao de entrada (ASVS V5)
Arrays do JSON com mesmo tamanho, valores numericos, sem null/NaN, temperaturas dentro de -90..60 C, lat/lon numericos e em faixa, esquema `http`/`https` apenas, zoneId so do lookup `Zones`.

## No Analog Found

| File | Role | Reason |
|---|---|---|
| Todas as classes `.cls` de `src/BasketRisk/**` | varios | `src/` vazio; usar RESEARCH Patterns 1-5 e receitas SPK-* |
| `scripts/weather_mock.py` | service | nenhum servidor no repo; usar trecho do RESEARCH |
| `data/weather-replay.json` | data | gerado por `record_weather.py` |
| `ZoneState.cls`, `Process.cls`, `Zones.cls`, mensagens Ens | model/service | sem exemplo; seguir API padrao Ens/%Persistent |

## Metadata

**Analog search scope:** `src/` (inexistente), `scripts/`, `setup.sh`, `docs/`, `build/` (nao rastreado, so leitura), `.planning/phases/01-sco-spike/`
**Files scanned:** ~15 (git ls-files; build/spike lido localmente)
**Pattern extraction date:** 2026-12-01
