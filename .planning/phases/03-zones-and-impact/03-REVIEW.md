---
phase: 03-zones-and-impact
reviewed: 2026-12-03T12:04:06Z
depth: standard
files_reviewed: 37
files_reviewed_list:
  - .gitignore
  - README.md
  - data/humidity-expected.json
  - data/item-zones.csv
  - data/sensor-model.json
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
findings:
  critical: 0
  warning: 7
  info: 8
  total: 15
  necessity: 1
status: issues_found
---

# Fase 3: Relatório de Revisão de Código

**Revisado em:** 2026-12-03T12:04:06Z
**Profundidade:** standard (foco nas mudanças desde `a47b3d6`)
**Arquivos revisados:** 37 (os dois JSON de gabarito foram lidos por amostragem)
**Status:** issues_found

## Resumo

Revisão estática. Nada foi compilado, nenhum `%UnitTest` ou script de setup foi executado e o contêiner não foi tocado, porque o replay de demonstração está sendo reconstruído. No host, com `python3 -I`, passaram os 65 testes de `test_check_humidity.py`, `test_zone_oracle.py`, `test_sensor_readings.py` e `test_weather_data.py`. `humidity_oracle.py --check` (três execuções) e `zone_oracle.py key --check` (com o `build/zone-dump.tsv` local) bateram com os gabaritos.

Não encontrei defeito crítico: o SQL com entrada externa usa parâmetros vinculados, não há segredos novos, e a cadeia lote, cesta, pedido segue as regras descritas. Os problemas relevantes estão nos casos de falha. Há situações em que o quadro fica incompleto ou afirma "sem risco" sem nenhum sinal de erro:

- uma falha na última hora do replay nunca é repetida, e a zona STORAGE abre exatamente nessa hora no default da demo;
- um `ReplayUntil` recusado é registrado como "replay complete" e deixa as issues antigas no quadro;
- vínculos lote-zona ausentes viram "no exposed soft lots".

Os comportamentos aprovados pelo autor (PICO=A, limiares, valores das zonas, hora mais quente 23 UTC, `ReplayUntil` 2026-11-26T17:00) não foram tratados como defeitos.

## Narrative Findings (AI reviewer)

## Warnings

### WR-01: Falha na última hora do replay nunca é repetida (a abertura de STORAGE cai nessa hora)

**File:** `src/BasketRisk/Humidity/Process.cls:82-92`, `src/BasketRisk/Humidity/Process.cls:143`, `src/BasketRisk/Humidity/Service.cls:101-106`

**Issue:** Se o Operation falha ou estoura o timeout, o Process só registra o erro e retorna `$$$OK`, contando que "a próxima hora tenta de novo". O Service então avança o cursor. Na última hora do replay não existe próxima hora: o ciclo seguinte marca `ReplayDone` e registra "replay complete". Reenviar a mesma hora também não resolveria, porque `Step` retorna sem request quando a hora não é posterior a `LastHour`.

Com o default novo desta fase, a única transição de STORAGE no gabarito (`open`, alert) acontece em `2026-11-26T17:00`, que é a hora de parada. Uma falha transitória ali (SCO ocupado, erro SQL em `Impact.Chain`, timeout de 30 s) deixa o quadro da demo sem STORAGE até alguém reiniciar o replay. O mesmo vale para uma falha de `state.%Save()` em `Step` (linhas 76-79).

**Fix:** Fazer a pendência sobreviver ao fim do replay. Por exemplo, o Process devolve na resposta que ficou zona com `Action(AppliedLevel, Level) '= ""`, e o Service não marca `ReplayDone` enquanto houver pendência, reenviando a última hora. Em `Step`, a hora repetida precisa então reconstruir o request a partir do estado, sem mexer nos contadores:
```objectscript
if (state.LastHour'="")&&('(hour]state.LastHour)) {
    // contadores intocados; só reemite o que ainda não foi aplicado, para a mesma hora
    if (hour=state.LastHour)&&(##class(BasketRisk.Humidity.Rule).Action(state.AppliedLevel,state.Level)'="") {
        set request=..PendingRequest(state,asOf)
    }
    quit $$$OK
}
```
`PipelineTest.TestRepeatedHourIgnored` repete a hora sem `MarkApplied` e hoje espera nenhum request, portanto precisa ser ajustado junto.

### WR-02: `ReplayUntil` (ou `Today`) recusado vira "replay complete" e mantém as issues do replay anterior

**File:** `src/BasketRisk/Humidity/Service.cls:75-78`, `src/BasketRisk/Humidity/Service.cls:101-106`, `src/BasketRisk/Humidity/Weather.cls:205`

**Issue:** `ReplayIndex` devolve 0 tanto para "replay terminou" quanto para "configuração recusada". O Service trata os dois como término: define `ReplayDone=1` e registra `BasketRisk replay complete at ` com a hora vazia. `Report()` passa a imprimir `@@COMPLETE 1`.

Como nenhuma amostra é enviada, o `Reset` também não é. As issues e o `ZoneState` da execução anterior continuam no quadro, como se fossem o resultado da configuração nova. Isso é alcançável por um erro de digitação em `SetSetting` (o valor não é validado) ou ao baixar `Today` para antes de 2026-11-26 sem limpar o `ReplayUntil` default. Um `ReplayUntil` válido, mas anterior à primeira hora gravada, cai no mesmo caminho. O comentário da classe só promete "logged at start and the replay sends nothing".

**Fix:** Separar os casos antes de declarar término:
```objectscript
if mode="replay" {
    set sc=##class(BasketRisk.Humidity.Weather).ReplayStop(..Today,..ReplayUntil,.stop)
    if $$$ISERR(sc) quit $$$OK   // já registrado em OnInit; não é "replay complete"
    ...
    if '##class(BasketRisk.Humidity.Weather).ReplayIndex(...) {
        set ..ReplayDone=1
        if ..LastHour="" {
            $$$LOGERROR("BasketRisk replay sent nothing: the stop "_stop_" is before the first recorded hour")
        } else {
            $$$LOGINFO("BasketRisk replay complete at "_..LastHour)
        }
        quit $$$OK
    }
}
```

### WR-03: Vínculo lote-zona vazio ou desatualizado é publicado como "no exposed soft lots"

**File:** `src/BasketRisk/Humidity/Exposure.cls:35`, `src/BasketRisk/Humidity/Process.cls:107-134`, `src/BasketRisk/Issue/Operation.cls:157-158`

**Issue:** O preflight `ZoneInputsFrom` confere zonas e leituras, mas nada confere `SC_Data.BasketRiskLotZone`. `ExposedLots` usa `JOIN` interno. Se a tabela estiver vazia, ou se os lotes do inventário forem recarregados ou recebidos depois do setup, os lotes sem vínculo somem em silêncio. A issue passa a dizer `no exposed soft lots`, com 0 pedidos, e o nível é marcado como aplicado.

Para Sam, isso é um falso "sem risco". O vínculo estático é decisão do autor (D-05), mas o silêncio contraria a intenção de D-17 (dados de zona ausentes falham alto).

**Fix:** No preflight (ou em `Impact.Chain`), retornar erro quando existir lote soft com estoque sem linha de vínculo:
```sql
SELECT COUNT(*) AS n FROM SC_Data.ProductInventory p
WHERE p.productId %INLIST ? AND p.quantity > 0
  AND NOT EXISTS (SELECT 1 FROM SC_Data.BasketRiskLotZone z WHERE z.lotId = p.uid)
```
Se lotes novos sem zona forem um estado aceitável, confirmar com o autor e ao menos registrar um aviso no Event Log e no README.

### WR-04: Rerodar o setup com a produção ativa pode gravar impacto errado em uma issue

**File:** `src/BasketRisk/Setup/ZoneData.cls:20-36`, `scripts/setup_zones.sh:36-39`

**Issue:** `Install` apaga e recarrega as três tabelas numa transação (mais de 2.000 inserts). O isolamento padrão do IRIS para leitores é READ UNCOMMITTED, então a transação não esconde o estado intermediário da produção em execução. Uma transição processada nessa janela pode passar pelo preflight antes do `DELETE` e ler `BasketRiskLotZone` vazia em `Impact.Chain`. A issue então é escrita com impacto zero ou parcial e só é corrigida na próxima mudança de nível, que depois do fim do replay não existe.

O README e o cabeçalho do script dizem que é seguro rerodar. `LotZoneTest.TestReloadBuildsLinks`, `TestBuildIsIdempotent` e `ZoneDataTest.TestReloadIsIdempotent` fazem a mesma recarga sobre as tabelas vivas. Não reproduzi a corrida (revisão estática).

**Fix:** Fazer o `setup_zones.sh` (e o `run_tests.sh`) recusar a execução com o Service habilitado, ou exigir um reinício do replay depois da recarga. Documentar a restrição no README.

### WR-05: A lista de produtos soft tem tamanho fixo de 5 em duas consultas

**File:** `src/BasketRisk/Humidity/Exposure.cls:35-37`, `src/BasketRisk/Humidity/Impact.cls:90-92`

**Issue:** `SOFTPRODUCTS` é apresentado como a fonte única da lista, mas as duas consultas têm cinco `?` e cinco `$piece` fixos. Se o autor acrescentar um sexto item, `LotZone.Place` e `zone_oracle.py` passam a considerá-lo (inclusive mandando lotes excedentes para DOCK), enquanto `ExposedLots` e `Baskets` o ignoram sem erro. Se remover um item, os `$piece` excedentes viram string vazia.

**Fix:** Vincular a lista inteira, mantendo a consulta parametrizada:
```objectscript
set sc=statement.%Prepare("SELECT productId, itemId FROM SC_Data.BOM WHERE itemId %INLIST ?")
if $$$ISERR(sc) quit sc
set rs=statement.%Execute($listfromstring(##class(BasketRisk.Humidity.Exposure).#SOFTPRODUCTS))
```
Aplicar o mesmo em `ExposedLots`.

### WR-06: Os comandos da seção "Check" do README falham com os defaults e não restauram a demo

**File:** `README.md:97-102` (ressalva só em `README.md:104`)

**Issue:** O bloco "Start" instala a produção com `CallInterval` 30 s. O primeiro comando de "Check" usa `--wait 1200`, mas chegar a `2026-11-26T17:00` exige 162 ciclos, cerca de 81 minutos. Quem copiar a sequência (um juiz, por exemplo) recebe `CHECK-HUMIDITY-FAIL`. A ressalva de que `--wait` pressupõe `CallInterval` 1 está no parágrafo depois do bloco, sem o comando.

O segundo trecho limpa `ReplayUntil` e nunca o restaura. O quadro termina com todas as issues fechadas e o setting persistido vazio, que `Install()` não sobrescreve.

**Fix:** Incluir no próprio bloco o `SetSetting(...,"CallInterval",1,"Adapter")` antes do primeiro check. No final, restaurar os dois valores de uma vez:
```bash
bash scripts/iris.sh 'do ##class(BasketRisk.Setup.Production).SetSettings("BasketRisk.Humidity.Service",$lb($lb("Adapter","CallInterval",30),$lb("Host","ReplayUntil","2026-11-26T17:00")))'
```

### WR-07: Já defendido em outro lugar: guarda de `asOf` em `CreateNew`

**File:** `src/BasketRisk/Issue/Operation.cls:333-337`
**Category:** necessity
**Issue:** A condição `'(asOf?4N1"-"2N1"-"2N)` nunca é verdadeira. O único chamador de `CreateNew` é `Upsert` (linhas 296 e 318), e antes disso `Upsert` chama `Impact.Chain(req.ZoneId,req.AsOf,...)` (linha 284). `Chain` retorna erro quando `ValidToday(today)` falha, o que exige esse mesmo padrão e ainda uma data real (`Impact.cls:29`, `Weather.cls:165-166`). A mensagem "asOf (yyyy-mm-dd) is required to pick the impacted lot" não pode ser emitida. O próprio `CreateNew` já nem usa `asOf` para escolher o lote, que vem de `chain.firstLot`.

**Fix:** Remover as linhas 333-337. `IssueTest.TestIncompleteRequestRefused` continua coberto pela recusa de `Chain`.

## Info

### IN-01: `Exposure.MostExposedLot` não tem chamador de produção

**File:** `src/BasketRisk/Humidity/Exposure.cls:14-24`
**Issue:** Depois que `CreateNew` passou a usar `chain.firstLot`, só `IssueTest.TestExposedLotRule` chama o método. A regra D-20 existe em dois lugares, e o teste cobre o que a produção não usa.
**Fix:** Remover o método e testar `Impact.Chain(...).firstLot`, ou fazer `Chain` usá-lo.

### IN-02: `preview_cycle.py` é uma ferramenta de decisão já cumprida

**File:** `scripts/preview_cycle.py:1-99`
**Issue:** O script existe para o autor escolher a hora mais quente (F1 do plano 03-01). A decisão está registrada em `data/sensor-model.json`, e nenhum script, teste ou trecho do README o chama.
**Fix:** Remover antes da entrega, ou marcar no cabeçalho que é histórico.

### IN-03: `setup_zones.sh` recarrega os dados mesmo quando o modelo falha

**File:** `scripts/setup_zones.sh:37-39`
**Issue:** As duas linhas vão para a mesma sessão IRIS. Um `@@DATAMODEL-ERROR` (por exemplo, divergência de tipo detectada por `Verify`) não impede `ZoneData.Install` de apagar e recarregar as tabelas. O script termina em FAIL, mas os dados já mudaram.
**Fix:** Executar `DataModel.Install` primeiro, conferir `@@DATAMODEL-OK` e só então chamar `ZoneData.Install`.

### IN-04: `check_humidity.sh` não confere cestas, lojas nem o texto da manchete

**File:** `scripts/check_humidity.sh:233-251`
**Issue:** Do impacto, só `lots`, `units`, `orders` e o objeto impactado são comparados. Linhas de cesta e de loja erradas em `issueData`, ou uma contagem de cestas errada na descrição, passam (só o comprimento é verificado). `more` aceita qualquer número.
**Fix:** Imprimir no `Report()` o número de cestas e um resumo das linhas mantidas, e comparar com o prefixo do gabarito, como `IssueTest.AssertImpact` já faz.

### IN-05: O gabarito de zonas não registra o hash das entradas

**File:** `scripts/zone_oracle.py:280-290`
**Issue:** `humidity-expected.json` guarda o sha256 de `zones.csv` e das leituras. `zone-expected.json` guarda só os caminhos e as contagens do dump. Uma mudança em `zones.csv` ou `item-zones.csv` sem regenerar o gabarito só aparece nos testes dentro do IRIS.
**Fix:** Gravar o sha256 de `--zones`, `--item-zones` e do dump em `inputs`.

### IN-06: Os testes dependem de um CSV gerado que `run_tests.sh` não gera

**File:** `src/BasketRisk/Test/ZoneDataTest.cls:139-143`, `src/BasketRisk/Test/ZoneDataTest.cls:203-217`
**Issue:** `data/sensor-readings.csv` é ignorado pelo git, e `run_tests.sh` apenas copia o que houver em `data/`. Em um clone limpo o arquivo não existe. Um arquivo antigo (gerado com `--out` padrão e `--warmest-hour` de teste) seria carregado nas tabelas vivas por `TestReloadIsIdempotent`.
**Fix:** Chamar `python3 -I scripts/gen_sensor_readings.py` em `run_tests.sh` antes do `docker cp`.

### IN-07: Parte do conteúdo da issue não acompanha mudanças posteriores

**File:** `src/BasketRisk/Issue/Operation.cls:303-326`
**Issue:** `update` e `reopen` reescrevem descrição e `issueData`, mas mantêm o `impactedObjectId` da criação. Uma issue reaberta pode apontar para um lote já vencido ou zerado (modo live), ou para a linha da zona mesmo havendo lotes expostos. Além disso, mudar `OrderWindowDays` não recalcula nada até a próxima mudança de nível, e o README (linha 68) não avisa. O texto do README fala em "impacted object of a new issue", portanto pode ser intencional.
**Fix:** Confirmar com o autor. Se for intencional, documentar no README que o objeto impactado é fixado na criação e que mudar a janela exige reiniciar o replay.

### IN-08: Comentário desatualizado sobre o gabarito

**File:** `src/BasketRisk/Test/PipelineTest.cls:167-169`
**Issue:** O texto diz "Both runs of the key", mas o gabarito tem três execuções com `today = 2026-12-11`.
**Fix:** Trocar por "All runs of the key have that today".

---

_Revisado em: 2026-12-03T12:04:06Z_
_Revisor: Claude (gsd-code-reviewer)_
_Profundidade: standard_
