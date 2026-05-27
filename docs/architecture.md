<!-- Desenvolvido por L. A. Leandro - Sao Jose dos Campos - SP -->
<!-- Data: 27/05/2026 -->

# Arquitetura do Sistema

## Visão Geral

O **Sistema Automático de Resiliência e Autocorreção de Ambientes** é um workflow do n8n que atua como um **agente de auto-cura de infraestrutura**. Ele integra observabilidade, inteligência artificial generativa e automação de infraestrutura em uma pipeline única e orientada a eventos.

---

## Diagrama de Arquitetura

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                        SISTEMA DE AUTO-CURA DEVOPS                          │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                             │
│  ┌──────────┐    ┌──────────┐    ┌──────────┐    ┌──────────────────┐      │
│  │ DATADOG  │    │ GRAFANA  │    │PROMETHEUS│    │  Alertas Manuais │      │
│  │ (Webhook)│    │(Webhook) │    │(Webhook) │    │  (simulate-alert)│      │
│  └────┬─────┘    └────┬─────┘    └────┬─────┘    └────────┬─────────┘      │
│       └───────────────┴───────────────┴────────────────────┘                │
│                                    │                                        │
│                                    ▼                                        │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                        n8n WORKFLOW ENGINE                         │   │
│  │  ┌──────────────┐  ┌──────────────┐  ┌─────────────────────────┐  │   │
│  │  │  Webhook     │─▶│  Extrair     │─▶│  Coletar Logs           │  │   │
│  │  │  Receptor    │  │  Alerta      │  │  (fetch-logs.sh)        │  │   │
│  │  └──────────────┘  └──────────────┘  └───────────┬─────────────┘  │   │
│  │                                                   ▼                │   │
│  │  ┌──────────────┐  ┌──────────────┐  ┌─────────────────────────┐  │   │
│  │  │  Responder   │◀─│  Registrar   │◀─│  Diagnóstico IA         │  │   │
│  │  │  Webhook     │  │  Log         │  │  (OpenAI / Gemini)      │  │   │
│  │  └──────────────┘  └──────────────┘  └───────────┬─────────────┘  │   │
│  │                                                   ▼                │   │
│  │  ┌──────────────────────────────────────────────────────────────┐  │   │
│  │  │                  Roteador de Ação (Switch)                   │  │   │
│  │  └──────┬──────────────┬──────────────┬──────────────┬─────────┘  │   │
│  │         ▼              ▼              ▼              ▼            │   │
│  │  ┌──────────┐  ┌────────────┐  ┌──────────┐  ┌──────────┐       │   │
│  │  │ Restart  │  │ Clear      │  │ Restart  │  │ Escalar  │       │   │
│  │  │ Pod      │  │ Cache      │  │ Service  │  │ Humano   │       │   │
│  │  └──────────┘  └────────────┘  └──────────┘  └──────────┘       │   │
│  └─────────────────────────────────────────────────────────────────┘   │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## Componentes

### 1. Camada de Entrada (Observabilidade)

| Componente     | Função                                        | Tecnologia         |
|----------------|-----------------------------------------------|--------------------|
| Webhook        | Recebe alertas de ferramentas externas        | n8n Webhook Node   |
| Payload Parser | Extrai metadados do alerta JSON               | n8n Set Node       |
| Simulador      | Gera alertas manuais para testes              | Shell Script       |

### 2. Camada de Diagnóstico

| Componente       | Função                                              | Tecnologia           |
|------------------|-----------------------------------------------------|----------------------|
| Coletor de Logs  | Busca últimas N linhas de log do serviço afetado    | Execute Command Node |
| Motor de IA      | Classifica severidade e recomenda ação corretiva    | OpenAI / Gemini      |
| Parseador        | Extrai campos JSON da resposta da IA                | n8n Set Node         |

### 3. Camada de Ação

| Componente         | Função                                  | Tecnologia           |
|--------------------|-----------------------------------------|----------------------|
| Roteador (Switch)  | Direciona para ação corretiva adequada  | n8n Switch Node      |
| Remediation Pod    | Reinicia pod no Kubernetes              | Execute Command Node |
| Remediation Cache  | Limpa cache do Redis                    | Execute Command Node |
| Remediation Service| Reinicia serviço systemd                | Execute Command Node |

### 4. Camada de Saída

| Componente      | Função                                    | Tecnologia             |
|-----------------|-------------------------------------------|------------------------|
| Montar Resposta | Constrói JSON de resposta                 | n8n Set Node           |
| Logger          | Registra execução em arquivo              | Execute Command (echo) |
| Webhook Response| Retorna resposta para ferramenta origem   | n8n Respond Node       |

---

## Fluxo de Dados Detalhado

```
1. ENTRADA
   Alerta JSON via HTTP POST → Webhook
   {
     "service": "auth-api",
     "severity": "critical",
     "message": "503 timeout",
     "timestamp": "2026-05-27T18:00:00Z",
     "source": "datadog"
   }

2. PROCESSAMENTO
   Extrair Alerta → Set { service, severity, message }
   Coletar Logs  → tail -n 20 /tmp/logs/auth-api.log
   Diagnóstico IA → Prompt + Logs → { classification, action, reason }

3. DECISÃO
   Switch Node → action == "restart_pod"    → Script restart pod
               → action == "clear_cache"    → Script clear cache
               → action == "restart_service" → Script restart service
               → action == "escalate"       → NoOp (notificação)
               → default                    → NoOp (sem ação)

4. SAÍDA
   Montar Resposta → {
     "status": "remediated",
     "service": "auth-api",
     "action_executed": "restart_pod",
     "diagnosis": "Database connection pool exhausted",
     "timestamp": "2026-05-27T18:01:00Z"
   }
   Logger → /logs/execution.log
   Webhook Response → HTTP 200 JSON
```

---

## Decisões Arquiteturais

### Por que n8n como orquestrador?
- **Baixo acoplamento**: cada nó executa uma função específica
- **Visual**: fácil de entender e modificar o fluxo
- **Auto-suficiente**: não depende de bancos de dados externos
- **Self-hosted**: dados sensíveis não saem do ambiente

### Por que Shell Script para remediação?
- **Isolamento**: scripts executam em processos separados
- **Simplicidade**: sem dependências complexas
- **Testabilidade**: fácil de testar com bash
- **Segurança**: validação de entrada antes da execução

### Por que dois modos de IA (OpenAI + Gemini)?
- **Resiliência**: fallback entre provedores
- **Custo**: escolher modelo mais barato para cada caso
- **Latência**: Gemini tende a ser mais rápido

---

## Segurança

- Scripts sanitizam nomes de pods/serviços com regex `^[a-zA-Z0-9_-]+$`
- Apenas comandos pré-definidos são executados (sem eval ou injeção)
- Dry-run impede ações reais durante testes
- Logs registram TODAS as ações para auditoria
- Ambiente containerizado isola a execução
