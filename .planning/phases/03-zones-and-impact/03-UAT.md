---
status: testing
phase: 03-zones-and-impact
source: [03-VERIFICATION.md]
started: 2026-12-03T12:12:16Z
updated: 2026-12-03T12:12:16Z
---

## Current Test

number: 1
name: Olhar o quadro no Workbench
expected: |
  O título da issue DOCK segue o formato `DOCK <rh>% <level>: <n> lots, <n> baskets, <n> orders`, com os detalhes de cestas e lojas, e o Data Model mostra os três objetos BasketRisk.
awaiting: user response

## Tests

### 1. Olhar o quadro no Workbench
expected: Depois de `@@COMPLETE 1`, em http://localhost:3000, Issue Management, origem BasketRisk-humidity: o título da issue DOCK traz os números do gabarito de zonas; os detalhes listam cestas com contagem de pedidos e lojas com contagem e data mais cedo (ou `more`); o objeto impactado é o lote first_lot do DOCK; uma zona sem lote soft exposto mostra `no exposed soft lots` e aponta para a sua linha BasketRiskZone; o Data Model mostra BasketRiskZone, BasketRiskSensorReading e BasketRiskLotZone com arestas para ProductInventory e BasketRiskZone.
result: [pending]

### 2. Check do estado de demo
expected: Depois de `@@COMPLETE 1`, `bash scripts/check_humidity.sh --today 2026-12-11 --until 2026-11-26T17:00 --other 0` imprime `CHECK-HUMIDITY-OK today=2026-12-11 until=2026-11-26T17:00 transitions=19 issues=3 impact=3`.
result: [pending]

### 3. D-17 de ponta a ponta
expected: Uma leitura ausente (replay controlado com aprovação do autor, teste automático novo ou aceite por override) gera erro no Event Log, a mesma hora é reenviada e ZoneState e issues ficam inalterados.
result: [pending]

## Summary

total: 3
passed: 0
issues: 0
pending: 3
skipped: 0
blocked: 0

## Gaps
