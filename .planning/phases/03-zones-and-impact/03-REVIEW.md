---
phase: 03-zones-and-impact
reviewed: 2026-12-10T00:00:00Z
depth: standard
files_reviewed: 13
files_reviewed_list:
  - scripts/check_humidity.sh
  - scripts/test_check_humidity.py
  - src/BasketRisk/Humidity/Exposure.cls
  - src/BasketRisk/Humidity/Impact.cls
  - src/BasketRisk/Humidity/Process.cls
  - src/BasketRisk/Humidity/Service.cls
  - src/BasketRisk/Issue/Operation.cls
  - src/BasketRisk/Setup/Production.cls
  - src/BasketRisk/Test/IssueTest.cls
  - src/BasketRisk/Test/PipelineTest.cls
  - src/BasketRisk/Test/ProductionTest.cls
  - src/BasketRisk/Test/ServiceTest.cls
  - src/BasketRisk/Test/ZoneTest.cls
findings:
  critical: 0
  warning: 2
  info: 2
  total: 4
  necessity: 1
status: issues_found
---

# Fase 3: Relatório de Revisão de Código

**Revisado em:** 2026-12-10
**Profundidade:** standard (foco no diff `7657d51..HEAD`, estado em `998418d`)
**Arquivos revisados:** 13 (mais leitura de apoio de `Issue/Details.cls`, `Humidity/BoardState.cls`, `Humidity/SampleResponse.cls`, `Humidity/Weather.cls`, `Lot/Stock.cls` e `TestSupport/*`)
**Status:** issues_found

## Resumo

Revisão estática. Nada foi compilado nem executado, e o contêiner não foi tocado. O HEAD avançou durante a revisão (commits `72c3c12` e `5fe61bf` da correção da Fase 2); os achados abaixo valem para `998418d`.

As mudanças posteriores à Fase 3 foram lidas contra o objetivo da fase (zonas, cadeia lote, cesta, pedido aberto, listas da issue):

- `Issue/Details.cls` (formato marcado do `issueData`) e a nova `Operation.Texts`/`MergedData`. Tracei os regexes de `FromMarked` e `FromSentences`, a contagem de grupos, `Split`, `Fit`, `Level` e a leitura da forma antiga em JSON. Não achei defeito. O fechamento de uma issue com texto ilegível cai para `▸ ZONE` e `▸ PEAK`, como os testes pedem.
- `Impact.WindowEnd`/`Orders`/`OrderList`/`StoreList` tornados públicos para o quadro do briefing. A regra de janela continua em um só lugar. `WindowEnd` exige data e janela já validadas, e os chamadores em `Briefing/Data.cls` e `Briefing/Board.cls` usam o contexto validado por `Lot.Stock`.
- `%INLIST` com a lista `SOFTPRODUCTS` inteira (`Exposure.ExposedLots`, `Impact.Baskets`) resolve o WR-05 da revisão anterior. A consulta segue parametrizada.
- `Exposure.CheckLinks` e o preflight em `Process.ZoneInputs` (D-30), que resolvem o WR-03 anterior. O `LINKTABLE` concatenado no SQL é constante de classe, não entrada, então a regra de SQL parametrizado do `CLAUDE.md` não é violada.
- `Process` (`CheckSettings`, `Pending` e `NotEvaluated` na resposta, `PendingRequest`/`NewRequest`, reenvio da última hora) e `Service` (placar `BoardState`, relógio ao vivo, contagem de amostras, `SaveBoard`/`PayBoard`). Segui os caminhos de falha, de repetição da mesma hora e de fim de replay. Não achei erro de lógica novo.
- `Production.Report` com `EXISTS` sobre `Ens.MessageHeader` e leitura das partes do `issueData` (`IssuePeakTail`, `IssueImpactTail`). Os campos batem com o formato de `Details`.
- `ZoneTest` já usa a cópia privada `LinkScratch` e não apaga mais a tabela viva.

Fica aberto o que a revisão de 2026-12-03 apontou e a Fase 4 não tocou (WR-01 e WR-02 abaixo), mais dois itens de manutenção dos testes e do código.

## Warnings

### WR-01: `ReplayUntil` ou `Today` recusado ainda vira "replay complete"

**File:** `src/BasketRisk/Humidity/Service.cls:171-195` (`Weather.cls:205`)
**Issue:** `ReplayIndex` devolve 0 tanto quando o replay terminou quanto quando `ReplayStop` recusa `Today` ou `ReplayUntil`. Com a configuração recusada e `Cursor=0`, o ramo de reenvio da linha 175 não vale (`Cursor>0` é falso). O Service então executa `set ..ReplayDone=1` (linha 186) e registra `BasketRisk replay complete at ` com a hora vazia (linha 193). Nenhuma amostra é enviada, portanto o `Reset` também não: as issues e o `ZoneState` da execução anterior continuam no quadro. O `@@COMPLETE 1` de `Production.Report` fica verdadeiro para uma execução que não ocorreu. O erro real só aparece uma vez, em `OnInit`. O quadro do Lot API permanece incompleto (`SaveBoard("",0)` em `OnInit`), o que limita o dano, mas o Event Log e o relatório afirmam o contrário.

É alcançável por um valor digitado errado em `SetSetting` (`ReplayUntil` ou `Today` não são validados na gravação) e por um `ReplayUntil` válido, mas anterior à primeira hora gravada.
**Fix:** Separar a recusa do término antes de declarar o replay completo:
```objectscript
if mode="replay" {
    set sc=##class(BasketRisk.Humidity.Weather).ReplayStop(..Today,..ReplayUntil,.stop)
    if $$$ISERR(sc) {
        // já registrado em OnInit; a configuração recusada não é um replay concluído
        $$$LOGERROR("BasketRisk replay refused: "_$system.Status.GetErrorText(sc))
        quit $$$OK
    }
}
...
// no ramo de término (linha 186):
if ..LastHour="" {
    $$$LOGERROR("BasketRisk replay sent nothing: the stop "_stop_" is before the first recorded hour")
} else {
    $$$LOGINFO("BasketRisk replay complete at "_..LastHour)
}
```
Se o autor preferir manter o comportamento, trocar ao menos o texto do log para não afirmar "complete" com hora vazia.

### WR-02: Guarda de `asOf` em `CreateNew` já está defendida em outro lugar

**File:** `src/BasketRisk/Issue/Operation.cls:258-262`
**Category:** necessity
**Issue:** A condição `'(asOf?4N1"-"2N1"-"2N)` nunca é verdadeira. Os dois chamadores de `CreateNew` (linhas 221 e 243) ficam em `Upsert`, que antes chama `Impact.Chain(req.ZoneId,req.AsOf,...)` (linha 209). `Chain` devolve erro quando `ValidToday(today)` falha (`Impact.cls:29`), o que exige o mesmo padrão e ainda uma data real, e `Upsert` sai com `Fail` nesse caso (linhas 210-213). A mensagem "asOf (yyyy-mm-dd) is required to pick the impacted lot" não pode ser emitida. `CreateNew` também não usa mais `asOf` para escolher o lote: o lote vem de `chain.firstLot`.
**Fix:** Remover as linhas 258-262 e a variável `asOf`. `IssueTest.TestIncompleteRequestRefused` continua coberto pela recusa de `Chain`.

## Info

### IN-01: A asserção do ramo "sem pico" em `AssertIssuePeak` é uma tautologia

**File:** `src/BasketRisk/Test/PipelineTest.cls:135` (e `:153`)
**Issue:** Na migração do JSON para o formato marcado, o ramo `peakRh=""` passou a comparar o parâmetro `episodes` do próprio teste com 0 (`AssertEquals(episodes,0,...)`). Isso não lê nada da issue. A versão anterior conferia `criticalEpisodes` no `issueData`. Só a asserção seguinte (`'(text["PEAK: ")`) testa algo. Na prática a cobertura é a mesma, porque o formato marcado não escreve episódios sem pico, mas a linha sugere uma verificação que não existe.

Em `AssertIssueImpact` (linha 153), `"ORDERS AT RISK: "_entry.orders_" "` exige um caractere depois do número. Isso vale hoje porque a zona da issue lista cestas, e falharia em falso para uma zona sem cestas, sem lojas e sem `NOT LISTED`, em que o texto termina no número.
**Fix:** Apagar a linha 135 ou trocá-la por uma leitura de `Details.Read`/`IssuePeakTail` da issue (`ce=0`). Na linha 153, aceitar o fim do texto:
```objectscript
set pattern=$char(9656)_" ORDERS AT RISK: "_entry.orders
do $$$AssertTrue((text[(pattern_" "))||($extract(text,*-$length(pattern)+1,*)=pattern),tag_": affected orders in "_text)
```

### IN-02: `Exposure.MostExposedLot` não tem chamador de produção

**File:** `src/BasketRisk/Humidity/Exposure.cls:40-48`
**Issue:** Depois que `CreateNew` passou a usar `chain.firstLot`, só `IssueTest.TestExposedLotRule` (linhas 269 e 281) chama o método. A regra D-20 do lote mais exposto existe em dois lugares (`Chain` e `MostExposedLot`), e o teste cobre o que a produção não usa. Pendente desde a revisão de 2026-12-03.
**Fix:** Remover o método e testar `Impact.Chain(...).firstLot`, ou fazer `Chain` chamar `MostExposedLot`.

---

_Reviewed: 2026-12-10_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
