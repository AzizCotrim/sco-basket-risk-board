---
status: complete
phase: 03-zones-and-impact
source: [03-VERIFICATION.md]
started: 2026-12-03T12:12:16Z
updated: 2026-12-03T16:32:20.330Z
---

## Current Test

[testing complete]

## Tests

### 1. Olhar o quadro no Workbench
expected: Depois de `@@COMPLETE 1`, em http://localhost:3000, Issue Management, origem BasketRisk-humidity: o título da issue DOCK traz os números do gabarito de zonas; os detalhes listam cestas com contagem de pedidos e lojas com contagem e data mais cedo (ou `more`); o objeto impactado é o lote first_lot do DOCK; uma zona sem lote soft exposto mostra `no exposed soft lots` e aponta para a sua linha BasketRiskZone; o Data Model mostra BasketRiskZone, BasketRiskSensorReading e BasketRiskLotZone com arestas para ProductInventory e BasketRiskZone.
result: pass
reported: "pode passar"
evidence: "prints do autor no Workbench (Issue Management, estado final do replay) e confirmação do Data Model"

### 2. Check do estado de demo
expected: Depois de `@@COMPLETE 1`, `bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --other 0` imprime `CHECK-HUMIDITY-OK today=2026-12-11 until=2026-11-26T17:00 transitions=19 issues=3 impact=3`.
result: pass
source: automated
evidence: "CHECK-HUMIDITY-OK today=2026-12-11 until=2026-11-26T17:00 transitions=19 issues=3 impact=3, replay rodado com CallInterval 2"

### 3. D-17 de ponta a ponta
expected: Uma leitura ausente (replay controlado com aprovação do autor, teste automático novo ou aceite por override) gera erro no Event Log, a mesma hora é reenviada e ZoneState e issues ficam inalterados.
result: pass
source: automated
evidence: "BasketRisk.Test.MissingReadingTest passou (execução 84, commit c29bfbf). A leitura ausente é simulada com uma hora sem sensor; o envio entre Service e Process é substituído por BasketRisk.TestSupport.ServiceProbe"

## Summary

total: 3
passed: 3
issues: 0
pending: 0
skipped: 0
blocked: 0

## Gaps
