# Contest brief: InterSystems Programming Contest 50, Holiday Rush Supply Chain

Entrada para o `new-project` do GSD. Junta a análise e o plano do contest (versão de 04/12/2026, com as respostas da InterSystems e o post de bônus).
- Análise completa: https://claude.ai/artifact/Apw6PBNEykSseZLDCk4msP
- Plano completo: https://claude.ai/artifact/Y1PQMR9wA2zLr6fNGj2ogt

## 1. Regras do contest (fonte: anúncio na Developer Community e página do Open Exchange)

- **Tema:** construir uma ferramenta com o InterSystems Supply Chain Orchestrator (SCO) para a CrunchCo Distribution, que monta cestas de presente de fim de ano.
- **Pergunta dos jurados:** "o Sam usaria isso numa segunda-feira de manhã de dezembro?"
- **Datas (ET):**
  - início: 07/12/2026;
  - código congela em 20/12/2026 23:59 (21/12, 01:59 em Brasília);
  - votação de 21/12 a 27/12/2026. Durante a votação ainda dá para adicionar artigo e vídeo, mas não código.
- **Imagem obrigatória:** `intersystems/supplychainorchestrator-community:2026.1-1.7.3`.
- **README:**
  - em inglês, com passo a passo que funcione de primeira;
  - TL;DR no topo, idêntico no GitHub e no Open Exchange;
  - vídeo demo ou descrição de como funciona;
  - Bonus Table obrigatória para pedir bônus.
- **Aprovação:** os experts podem barrar o app por complexidade e utilidade. Não há recurso.
- **Critérios dos jurados:** Complexity, Clarity of Instructions, Developer Experience, Applicability, Usability.
- **Nominação-alvo:** Freshmen (1º US$ 600). Elegível porque o 49 foi o primeiro contest e não houve top 3.
- **Demo online:** permitida na imagem CE, confirmado nos comentários do anúncio. Hospedagem própria (VPS) ou InterSystems Developer Cloud: o post de bônus oferece 20 créditos, pedidos por e-mail para openexchange.team@intersystems.com.
- **Ambiente:** o template `sc-developer-contest-setup` (`setup.sh`) sobe o SCO CE (portas 52773/1972, namespace `SC`, usuário `superuser`) e o SCO Workbench em `localhost:3000`, já com o dataset.

## 2. Cenário e dataset

O Sam, gerente do armazém, tem 3 problemas:
1. fornecedores atrasados;
2. estoque vencendo;
3. umidade que estraga produtos moles nas partes do armazém com mais corrente de ar.

As 4 tarefas sugeridas:
1. KPI de entrega no prazo por fornecedor;
2. API do lote que vence primeiro, pulando os vencidos e os que vencem em até 3 semanas;
3. alertas de umidade (fonte de clima → KPI → issue);
4. dashboard do armazém.

Dataset: foto de **sexta, 11/12/2026**, cobrindo de 20/11/2026 a 31/01/2027. São 17 CSVs em `dataset/`. Números contados:
- 6 fornecedores, todos atrasando de 33% a 44% das entregas (o pior é North Pole Confections, 135 de 304);
- 120 lotes, todos em `LOC-WARE-001` (Harrisburg, PA, coordenadas 40.264070, -76.795410). Em 11/12, 8 já vencidos e 51 vencendo em até 21 dias;
- `BOM.csv` liga 8 cestas a 16 componentes, sem substitutos;
- 3.620 pedidos de venda (400 abertos);
- **não há** dados de umidade nem zonas do armazém.

## 3. Ideia: Basket Risk Board

Cada problema do Sam vira "quais cestas e quais pedidos de loja estão em risco esta semana", ligando tudo pelo `BOM.csv`. A tarefa 3 é o núcleo, a tarefa 2 sai completa, e as tarefas 1 e 4 entram numa versão enxuta.

### MVP
1. **Humidity pipeline (tarefa 3):**
   - `BasketRisk.Humidity.Service` busca a umidade por HTTP numa fonte externa ao IRIS: o container `weather-mock` (replay gravado, padrão) ou a Open-Meteo real, trocados por variável de ambiente;
   - `BasketRisk.Humidity.Process` aplica a regra de risco por zona, usando o índice calculado em Embedded Python (`BasketRisk.Humidity.Risk`);
   - `BasketRisk.Issue.Operation` abre, atualiza e fecha a issue no SCO.
2. **Impacto:** a issue lista os lotes moles expostos → as cestas que dependem deles (BOM) → os pedidos de venda abertos afetados.
3. **Dataset próprio:** zonas + leituras sintéticas de sensores + o vínculo lote → zona (`data/zones.csv`, `data/sensor-readings.csv`, gerador em `scripts/`), como objeto custom no data model.
4. **Lot API (tarefa 2):**
   - `GET /lots/next?item=`;
   - `GET /baskets/:id/packable`, que devolve o lote de cada componente e quantas cestas dá para montar hoje.
5. **Monday briefing:** `web/index.html` servido pelo IRIS, com 4 KPIs (entrega no prazo por fornecedor via cubo + KPI do SCO, % de estoque vencendo, pedidos atrasados, issues abertas), cada um apontando para as cestas afetadas.
6. **"Hoje"** fixo em 11/12/2026, configurável.
7. **Avaliação com gabarito:** cerca de 10 cenários de umidade + 10 consultas de lote, com o esperado registrado antes de rodar e conferido por SQL independente. Resultado no README.
8. **Instalação:** `docker compose up` a partir de clone limpo num container novo, em até 3 comandos, sem chave de API. Regras confirmadas em 01/12:
   - o script de setup baixa e carrega o dataset da CrunchCo **sem CSVs no repo**, para não estourar o tamanho do IPM. A fonte é o repositório `sc-developer-contest-setup` no GitHub, com commit ou release fixo (confirmado pela InterSystems em 02/12). O script também faz os ajustes manuais que o `setup.sh` do template não cobre: dono das pastas, senhas padrão sem expiração e remapeamento dos cabeçalhos dos CSVs;
   - o dataset próprio é gerado pelo script, não versionado;
   - o setup sobe o `weather-mock`;
   - passos com sudo e requisitos de plataforma ficam destacados no README.
9. **README para jurados:** tagline, TL;DR, "For judges: two minutes", roteiro de demo, tabela critério → evidência, Bonus Table.
10. **Demo online:** usuário somente leitura e replay, no VPS ou no Developer Cloud. Se não houver servidor até 15/12, vira opcional.

### OPCIONAL (por pontos por esforço)
Risco das POs abertas pelo histórico do fornecedor. (O Embedded Python subiu para o MVP em 30/11. Em 04/12, IPM, Find a bug, Community Idea e o BI no Power BI também subiram: a meta é fechar os 29 pontos de bônus.)

### FORA
LLM/AI Hub · front em C#/.NET · previsão de demanda · múltiplos armazéns · dashboard no Workbench como entrega principal · sensores reais.

### Bônus oficiais (post de 04/12; máximo de 29 pontos)

Os pedidos vão só na Bonus Table do README (o modelo está nos comentários do post). Bônus de código só até 20/12. **Meta do Aziz: os 29 pontos.** Se um bônus ameaçar o MVP ou a embalagem, ele sai primeiro, porque bônus não traz voto de jurado.

| Bônus | Pts | Exigência | No projeto |
|---|---|---|---|
| Build Your Own Dataset | 3 | Dataset próprio como entrada do app, usando objetos e campos do data model do SCO | Zonas + sensores (MVP) |
| Embedded Python | 3 | Python executa uma tarefa dentro do app SCO | `BasketRisk.Humidity.Risk` (MVP) |
| BI Visualization | 3 | Ferramenta de BI **externa** (ex.: Power BI, Tableau) ligada aos dados do SCO, com relatório interativo que apoia uma decisão (ex.: qual fornecedor cobrar) | **Power BI** (o SCO tem guia de conexão: docs KEY=APOWER); relatório fornecedores atrasados → POs → cestas. O `index.html` não conta |
| Docker | 2 | Docker + comandos para subir o app com SCO e testar uma tarefa do armazém | MVP |
| IPM | 2 | Pacote do app ou dos componentes SCO, com instalação verificável | MVP (`module.xml`) |
| Online Demo | 2 | Demo funcionando, com URL e credenciais no README | MVP (VPS ou InterSystems Developer Cloud, 20 créditos grátis) |
| Community Idea | 4 | Ideia "Community Opportunity" do Ideas Portal | MVP se houver ideia que encaixe (escolher até 06/12) |
| Find a Bug in SCO | 2 + 1 | Bug reproduzível em github.com/intersystems-community/sco-bug-reports | MVP: reportar já os problemas de setup |
| Survey | 1 | Survey do contest | Votação |
| First Article | 2 | Sobre o SCO ou o SCO Workbench | Votação |
| Second Article | 1 | Sobre o projeto ou tradução | Votação |
| Video | 3 | Até 5 min, app funcionando numa segunda de manhã: pergunta do Sam → o que ele confere → decisão | 19/12 |

## 4. Fases do GSD (milestone v1, prazo 20/12/2026)

| Fase | Entrega | Decisões (seção 5) | Datas |
|---|---|---|---|
| 1. SCO spike | Criar, atualizar e fechar uma issue por código; ler lotes e BOM | Nenhuma | 02–03/12 |
| 2. Humidity pipeline | Service → Process → Operation com replay | 1, 2, 4, 5, 6 | discuss 04–06/12; build 07–08/12 |
| 3. Zones + impacto | Dataset próprio; issue com lotes → cestas → pedidos | 3 | 09–10/12 |
| 4. Lot API | `/lots/next`, `/baskets/:id/packable`, gabarito da tarefa 2 | 7 | 11–13/12 |
| 5. Monday briefing | 4 KPIs + cubo + relatório no Power BI (fornecedores atrasados → POs → cestas) | 8 | 12–13/12 |
| 6. Embalagem | Avaliação, README com Bonus Table, pacote IPM, clone limpo, demo, publicação no Open Exchange | 9 | 14–18/12 |

Tarefas de bônus fora das fases (meta de 29 pontos):
- 04–05/12: decidir a demo (pedir os créditos do Developer Cloud ou seguir com VPS);
- 04–06/12: reportar os problemas de setup em github.com/intersystems-community/sco-bug-reports, com passos de reprodução (só vale se o problema for do SCO);
- até 06/12: escolher uma ideia "Community Opportunity" que encaixe (ideas.intersystems.com); sem encaixe razoável, abrir mão dos 4 pontos.

Marcos:
- 13/12: MVP de ponta a ponta;
- 14/12: congelamento de features;
- 18/12: entrega interna (publicar e inscrever);
- 19/12: vídeo;
- 20/12 23:59 ET: último commit;
- votação: artigo 1 (EN), artigo 2 (PT-BR) e survey.

## 5. Decisões tomadas pelo Aziz (30/11/2026)

Levar estas decisões para o discuss de cada fase. Só os itens marcados "a definir" continuam em aberto.

| # | Decisão | Fase | Escolha |
|---|---|---|---|
| 1 | Regra de umidade | 2 | Índice que combina umidade e temperatura: umidade relativa **estimada dentro de cada zona**, a partir do ponto de orvalho de fora (Open-Meteo), da temperatura da zona e do fator de corrente de ar. **Alerta ≥ 50%, crítico ≥ 60%**, pela faixa de armazenagem de doces do manual da GCCA (preferencialmente 40–50%, nunca acima de 60%). Evento = 2 horas seguidas acima do limite (ajustável). Cálculo em **Embedded Python** (`BasketRisk.Humidity.Risk`) |
| 2 | Componentes "moles" | 2 | Cookies + candy canes: PART003 Butter Sugar Cookies, PART004 Gingerbread Cookies, PART005 Gingerbread House Kit, PART006 Shortbread Tin, PART001 Candy Canes |
| 3 | Zonas | 3 | 3 a 4 zonas com fator de corrente de ar. O excedente do pico de dezembro dos itens moles fica na zona mais exposta (doca), por falta de espaço; regra documentada no README |
| 4 | Issue | 2 | Uma issue por zona, listando lotes → cestas → pedidos. A severidade sobe na mesma issue (alerta → crítico). Fecha quando normaliza (tempo abaixo do limite: a definir). Campos conforme a Fase 1 |
| 5 | Fonte de clima | 2 | A fonte **tem de ser externa ao IRIS** (confirmado pela InterSystems em 01/12). Replay como padrão, servido por um container `weather-mock` com dados gravados da API de histórico da Open-Meteo (20/11–11/12) no mesmo formato da API. O `Humidity.Service` sempre chama HTTP; uma variável de ambiente troca a URL entre o mock e a Open-Meteo real. Sem chave; o README cita que o uso gratuito é não comercial |
| 6 | "Hoje" | 2 | Configurável, padrão 11/12/2026 |
| 7 | `packable` | 4 | Só o estoque bom (sem vencidos nem lotes que vencem em até 21 dias). Lotes em zona com issue aberta saem do estoque bom. Descontar pedidos abertos é [opcional] |
| 8 | KPIs | 5 | Dois KPIs de atraso: "prometido tarde" (comprometida depois da pedida) e "vencido" (comprometida já passou sem entrega). Vencendo = quantidade em até 21 dias. Fornecedor no prazo = contra a data comprometida |
| 9 | Demo online | 6 | VPS barato + domínio próprio, **ou** os créditos do InterSystems Developer Cloud (alternativa grátis, decidir até 05/12). Dimensionar com `docker stats` no ambiente local |

Achado para a demo: as Candy Canes têm só 70 unidades em estoque, contra um mínimo de 700 em `inventoryThresholds.csv`. A Peppermint Lovers Basket leva 2 por cesta, então trava em 35 cestas.

## 6. Restrições para o agente

- Código, README e nomes em inglês. Pacote `BasketRisk`, no padrão .Service/.Process/.Operation.
- Repositório `AzizCotrim/sco-basket-risk-board`, privado até a submissão. Commits no padrão fix/chore/add.
- Todos os dados novos são sintéticos e declarados no README.
- Nada pode depender de chave de API para rodar.
- A regra de risco e o desenho da issue são decisões do Aziz (seção 5). O agente não inventa limites nem muda os já decididos.
- Embedded Python só no cálculo do índice; o resto em ObjectScript.

## 7. Respostas da InterSystems (01/12) e pendências

Respondidas por Irène Mykhailova nos comentários do anúncio:
- o post de Technology Bonuses sai esta semana e é a referência oficial;
- pode criar ou estender o dataset;
- a fonte de clima tem de ser externa ao IRIS, e um container que simula a fonte é aceito;
- pode usar o Workbench;
- 11/12/2026 é o "hoje";
- LLM/AI Hub é permitido (fica fora do escopo mesmo assim);
- os jurados rodam a partir de um clone limpo num container novo;
- o README pode ser editado a qualquer momento do contest;
- o foco é resolver os 3 problemas do cenário.

Em 02/12: o dataset pode ser baixado do GitHub do template, com commit fixo. Em 04/12 saiu o post de bônus (tabela na seção 3).

Histórico, só para registro (estas foram as perguntas de 30/11):
- pontos dos bônus e lista final (13 no Open Exchange × 4 no `CONTEST_DESCRIPTION.md`);
- se o dataset próprio pode estender o da CrunchCo;
- fonte de clima e se o replay é aceito;
- uso do Workbench;
- 11/12 como "hoje";
- LLM.

Além dessas: se pode programar antes de 07/12 e qual versão é julgada.
**Decisão do autor (2026-12-01):** o Aziz autorizou programar e commitar antes de 07/12, por conta e risco dele, sem esperar a resposta dos organizadores. Se os organizadores responderem que não pode, a decisão é revista.