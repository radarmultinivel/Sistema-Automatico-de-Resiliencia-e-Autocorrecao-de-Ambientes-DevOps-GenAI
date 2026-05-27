# Sistema Automatico de Resiliencia e Autocorrecao de Ambientes (DevOps GenAI)

**Desenvolvido por L. A. Leandro - Sao Jose dos Campos - SP**
**Data: 27/05/2026**

---

## 1. Objetivo do Programa

Criar um workflow no n8n que atue como um **agente de auto-cura de infraestrutura**. O sistema consome alertas gerados por ferramentas de observabilidade (DataDog, Grafana, Prometheus), coleta logs do servico afetado, utiliza um modelo de linguagem (OpenAI/Gemini) para diagnosticar a causa raiz e executa scripts corretivos remotos e seguros para restaurar o ambiente automaticamente.

O proposito e reduzir o tempo de resposta a incidentes (MTTR), automatizar acoes corretivas repetitivas e permitir que equipes de operacao foquem em problemas mais complexos.

---

## 2. Requisitos

### 2.1 Requisitos Funcionais

| Codigo | Descricao |
|--------|-----------|
| RF-01 | Receber alertas via webhook no formato JSON (DataDog/Grafana) |
| RF-02 | Extrair dados do alerta: servico, severidade, mensagem, timestamp |
| RF-03 | Coletar as ultimas N linhas de log do servico afetado |
| RF-04 | Enviar alerta e logs para API OpenAI/Gemini para diagnostico |
| RF-05 | Classificar a gravidade do incidente (BAIXA, MEDIA, ALTA, CRITICA) |
| RF-06 | Executar acao corretiva com base no diagnostico da IA |
| RF-07 | Registrar toda execucao em arquivo de log com timestamp |
| RF-08 | Retornar resposta webhook com status da acao corretiva |
| RF-09 | Simular alertas manualmente para testes |
| RF-10 | Executar scripts em modo dry-run para validacao segura |

### 2.2 Requisitos Nao-Funcionais

| Codigo | Descricao |
|--------|-----------|
| RNF-01 | Workflow deve ser exportavel como JSON para importacao no n8n |
| RNF-02 | Scripts devem validar rigorosamente as entradas (regex anti path traversal) |
| RNF-03 | Scripts devem ser idempotentes |
| RNF-04 | Logs devem ser timestampados e legiveis |
| RNF-05 | Ambiente deve ser executavel via Docker Compose |
| RNF-06 | Codigo modular e de facil manutencao |

---

## 3. Especificacoes Tecnicas

### 3.1 Arquitetura do Sistema

```
  +------------------+     +------------------+     +--------------------+
  |   DataDog /      |     |     Webhook      |     |   Coleta de Logs   |
  |   Grafana        |---->|   (n8n node)     |---->|  (fetch-logs.sh)   |
  |   Prometheus     |     |  POST /auto-heal |     |                    |
  +------------------+     +------------------+     +---------+----------+
                                                              |
                                                              v
  +------------------+     +------------------+     +--------------------+
  |  Resposta        |     |  Registro de     |     |  Diagnostico via   |
  |  Webhook         |<----|  Execucao        |<----|  OpenAI / Gemini   |
  |  (HTTP 200 JSON) |     |  (execution.log) |     |  (Chat Model)      |
  +------------------+     +------------------+     +---------+----------+
                                                              |
                                                              v
                                              +----------------------------+
                                              |   Roteador de Acao         |
                                              |   (Switch Node)            |
                                              +----+----+----+----+-------+
                                                   |    |    |    |
                          +------------------------+    |    |    +------------------+
                          v                             v    v                       v
              +---------------------+      +---------------------+      +---------------------+
              |  Restart Pod        |      |  Limpar Cache       |      |  Escalar para       |
              |  (Kubernetes)       |      |  (Redis)            |      |  Operador Humano    |
              +---------------------+      +---------------------+      +---------------------+
              +---------------------+
              |  Restart Service    |
              |  (systemd)          |
              +---------------------+
```

### 3.2 Fluxo de Dados

```
1. ENTRADA (Webhook)
   POST /webhook/auto-heal
   {
     "service": "auth-api",
     "severity": "critical",
     "message": "503 Service Unavailable",
     "timestamp": "2026-05-27T18:00:00Z",
     "source": "datadog"
   }

2. COLETA DE LOGS
   -> Executa: bash /scripts/fetch-logs.sh auth-api 20
   <- Retorna: ultimas 20 linhas do log

3. DIAGNOSTICO (IA)
   -> Envia alerta + logs para OpenAI/Gemini
   <- Recebe JSON: { "classification", "action", "reason", "suggested_command" }

4. DECISAO (Switch)
   action = "restart_pod"     -> scripts/remediate-restart-pod.sh
   action = "clear_cache"     -> scripts/remediate-clear-cache.sh
   action = "restart_service" -> scripts/remediate-restart-service.sh
   action = "escalate"        -> NoOp (notificar operador)
   default                    -> NoOp (nenhuma acao)

5. RESPOSTA
   {
     "status": "remediated",
     "service": "auth-api",
     "action_executed": "restart_pod",
     "diagnosis": "Database connection pool exhausted",
     "remediation_output": "...",
     "timestamp": "2026-05-27T18:01:00Z"
   }
```

### 3.3 Prompt de Diagnostico (IA)

O sistema utiliza o seguinte prompt estruturado para diagnosticar incidentes:

```
Sistema: Voce e um engenheiro de infraestrutura Senior especialista em auto-cura.
         Analise o alerta e os logs abaixo e responda estritamente no formato JSON.

Usuario: Alerta recebido:
         Servico: auth-api
         Severidade: critical
         Mensagem: 503 Service Unavailable

         Logs coletados:
         [2026-05-27 17:54:00] ERROR - Request timeout after 30s
         [2026-05-27 17:54:01] ERROR - Failed to connect to database

         Responda apenas com JSON no formato:
         { "classification": "BAIXA|MEDIA|ALTA|CRITICA",
           "action": "restart_pod|clear_cache|restart_service|no_action|escalate",
           "reason": "explicacao tecnica",
           "suggested_command": "comando sugerido" }
```

---

## 4. Stacks, Tecnologias e Dependencias

### 4.1 Stack Principal

| Componente     | Tecnologia       | Versao  | Funcao                        |
|----------------|------------------|---------|-------------------------------|
| Orquestrador   | n8n              | latest  | Workflow engine e automacao   |
| Container      | Docker           | 24+     | Ambiente isolado              |
| Orquestracao   | Docker Compose   | 2.x     | Gerenciamento de servicos     |

### 4.2 Nos do n8n Utilizados

| No                 | Finalidade                              |
|--------------------|-----------------------------------------|
| Webhook            | Receber alertas via HTTP POST           |
| Set                | Extrair e transformar dados             |
| Execute Command    | Executar scripts Shell no host          |
| OpenAI / Gemini    | Chat Model para diagnostico             |
| Switch             | Roteamento condicional de acoes         |
| Respond to Webhook | Retornar resposta para o cliente        |
| NoOp               | Terminal para fluxos sem acao           |

### 4.3 Dependencias de Script

| Script              | Dependencia Externa   | Finalidade               |
|---------------------|-----------------------|--------------------------|
| fetch-logs.sh       | tail, grep, tee       | Coleta de logs           |
| remediate-*.sh      | kubectl / redis-cli   | Acoes corretivas         |
| simulate-alert.sh   | curl, python          | Simulacao de alertas     |

### 4.4 APIs Externas

| API          | Finalidade                    | Autenticacao     |
|--------------|-------------------------------|------------------|
| OpenAI API   | Diagnostico via GPT           | API Key (Bearer) |
| Google Gemini| Diagnostico via Gemini (opt.) | API Key          |

---

## 5. Instalacao

### 5.1 Pre-requisitos

- Docker Engine 24+ e Docker Compose 2.x
- Git
- Conta na OpenAI (https://platform.openai.com) com creditos
- (Opcional) Conta Google AI para Gemini

### 5.2 Passo a Passo

```bash
# 1. Clone o repositorio
git clone https://github.com/seu-usuario/Sistema-Automatico-de-Resiliencia-e-Autocorrecao-de-Ambientes-DevOps-GenAI.git
cd Sistema-Automatico-de-Resiliencia-e-Autocorrecao-de-Ambientes-DevOps-GenAI

# 2. Crie o arquivo de ambiente
cp .env.example .env
# Edite .env com suas chaves de API

# 3. Suba o ambiente
docker-compose up -d

# 4. Verifique se o n8n esta rodando
docker-compose ps

# 5. Acesse o n8n
# Abra http://localhost:5678 no navegador

# 6. Importe o workflow
# No n8n: Workflows > Import from File > workflows/auto-healing-workflow.json

# 7. Configure as credenciais
# OpenAI: Settings > Credentials > OpenAI > coloque sua API Key
# Execute Command: ja configurado para usar scripts locais

# 8. Ative o workflow
# Clique em "Active" no canto superior direito
```

### 5.3 Arquivo .env

```env
# Obrigatorio
OPENAI_API_KEY=sk-sua-chave-aqui

# Opcional (usar Gemini como alternativa)
GEMINI_API_KEY=sua-chave-aqui

# Configuracao n8n
N8N_SECURE_COOKIE=false
WEBHOOK_URL=http://localhost:5678/
```

---

## 6. Manual do Usuario

### 6.1 Disparando um Alerta Manual

```bash
# Alerta padrao (auth-api, critical, 503)
bash scripts/simulate-alert.sh

# Alerta personalizado
bash scripts/simulate-alert.sh \
  --service payment-worker \
  --severity high \
  --message "High latency detected - 5s response time" \
  --source grafana

# Apenas validar (sem enviar requisicao)
bash scripts/simulate-alert.sh --dry-run
```

### 6.2 Scripts de Remediacao

Cada script de remediacao suporta o modo `--dry-run` para validacao:

```bash
# Validar restart de pod (sem executar)
bash scripts/remediate-restart-pod.sh auth-api --dry-run

# Limpar cache Redis
bash scripts/remediate-clear-cache.sh

# Reiniciar servico
bash scripts/remediate-restart-service.sh payment-worker
```

### 6.3 Coleta de Logs

```bash
# Coletar 20 linhas do servico auth-api
bash scripts/fetch-logs.sh auth-api

# Coletar 50 linhas
bash scripts/fetch-logs.sh payment-worker 50
```

### 6.4 Verificando Logs de Execucao

```bash
# Visualizar historico de execucoes
cat logs/execution.log

# Monitorar em tempo real
tail -f logs/execution.log
```

### 6.5 Parando o Ambiente

```bash
docker-compose down
docker-compose down -v  # Remove volumes (dados do n8n)
```

---

## 7. Estrutura do Projeto

```
/
+-- .gitignore                          # Arquivos ignorados pelo Git
+-- docker-compose.yml                  # Orquestracao Docker do n8n
+-- README.md                           # Documentacao principal
+-- LICENSE                             # Licenca MIT
|
+-- workflows/
|   +-- auto-healing-workflow.json      # Workflow n8n (exportavel)
|
+-- scripts/
|   +-- fetch-logs.sh                   # Coleta logs de servicos
|   +-- remediate-restart-pod.sh        # Reinicia pod Kubernetes
|   +-- remediate-clear-cache.sh        # Limpa cache Redis
|   +-- remediate-restart-service.sh    # Reinicia servico systemd
|   +-- simulate-alert.sh               # Simula alerta via curl
|
+-- tests/
|   +-- test-workflow.sh                # 20 testes de integracao
|   +-- test-remediation.sh             # 13 testes unitarios
|   +-- fixtures/
|       +-- alert-payload.json          # Payload de alerta para testes
|
+-- docs/
|   +-- architecture.md                 # Documentacao da arquitetura
|
+-- logs/                               # Logs de execucao (gitignorado)
```

---

## 8. Testes

### 8.1 Executando os Testes

```bash
# Teste de integracao (20 testes)
bash tests/test-workflow.sh

# Teste unitario dos scripts (13 testes)
bash tests/test-remediation.sh
```

### 8.2 Cobertura dos Testes

| Teste                        | Descricao                                     |
|------------------------------|-----------------------------------------------|
| Sem argumentos               | Script deve falhar sem parametros             |
| Path traversal               | Rejeitar entrada como "../../etc/passwd"       |
| Argumento invalido           | Rejeitar valores nao numericos                |
| Dry-run                      | Modo dry-run retorna JSON com status correto  |
| Execucao normal              | Script coleta logs e retorna saida esperada    |
| Workflow JSON                | Arquivo JSON valido e com nos obrigatorios    |
| Logs                         | Diretorio de logs existe e arquivos sao criados |
| Documentacao                 | README.md e docs/architecture.md existem      |

---

## 9. Seguranca

- **Validacao de entrada**: Todos os scripts sanitizam nomes com regex `^[a-zA-Z0-9_-]+$`
- **Dry-run**: Modo seguro que simula execucao sem aplicar acoes
- **Comandos pre-definidos**: Sem `eval` ou injecao de comandos
- **Logs de auditoria**: Toda acao e registrada com timestamp
- **Container isolado**: Execucao em ambiente Docker controlado
- **Sem acesso externo**: Scripts sao locais, sem execucao remota direta

---

## 10. Casos de Uso

| Situacao                                         | Acao Realizada               |
|--------------------------------------------------|------------------------------|
| auth-api retornando HTTP 503                     | Reiniciar pod Kubernetes     |
| Redis lento (cache cheio)                        | Limpar cache atomico         |
| payment-worker travado (sem resposta)            | Reiniciar servico systemd    |
| Erro intermitente sem causa aparente             | Escalar para operador humano |
| Alerta falso positivo (baixa severidade)         | Nenhuma acao (log apenas)    |

---

## 11. Manutencao

### 11.1 Adicionar Novo Script de Remediacao

1. Criar script em `/scripts/` seguindo o padrao existente
2. Adicionar no do tipo Execute Command no workflow n8n
3. Adicionar regra no Switch Node
4. Adicionar testes em `/tests/test-remediation.sh`

### 11.2 Atualizar Workflow

1. Editar o workflow no n8n (via interface web)
2. Exportar: Workflows > Download
3. Substituir `workflows/auto-healing-workflow.json`

---

## 12. Contribuicao

1. Fork o repositorio
2. Crie sua branch: `git checkout -b feature/nova-funcionalidade`
3. Commit: `git commit -m "feat: descricao concisa"`
4. Push: `git push origin feature/nova-funcionalidade`
5. Abra um Pull Request

---

## 13. Licenca

Distribuido sob licenca MIT. Consulte o arquivo `LICENSE` para mais informacoes.

---

## 14. Autor

**L. A. Leandro**  
Sao Jose dos Campos - SP  
Data: 27/05/2026

---

> **Nota**: Este projeto e um conceito funcional (proof-of-concept). Para uso em producao, adapte os scripts de remediacao ao seu ambiente real e implemente gates de aprovacao humana para acoes destrutivas.
