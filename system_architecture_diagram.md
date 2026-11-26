# Diagrama de Arquitetura da Aplicação AlarmCare-Pro

## Visão Geral do Sistema

O sistema AlarmCare-Pro é uma solução integrada para monitoramento médico em tempo real, composta por três camadas principais:

1. **Dispositivos Médicos** (camada física)
2. **Backend** (camada de processamento e comunicação)
3. **Frontend** (camada de interface com o usuário)

## Topologia de Rede

```mermaid
graph TD
    A[Ventilador Mecânico] --> B[Moxa]
    C[Monitor de Sinais Vitais] --> D[Roteador/Switch]
    E[Bomba de Infusão] --> D
    B --> D
    D --> F[Computador Backend\nIP: 192.168.1.2]
    F --> G[WebSocket Server]
    G --> H[Frontend App\nMobile/Web]
```

## Componentes e Fluxo de Dados

### 1. Dispositivos Médicos

**Ventilador Mecânico:**

- Conectado ao **Moxa** (conversor serial-ethernet)
- O Moxa se conecta via Ethernet ao roteador
- Configurado para se comunicar com o computador no IP 192.168.1.2

**Monitor de Sinais Vitais:**

- Conexão direta via cabo RJ45 ao roteador
- Configurado para se comunicar com o computador no IP 192.168.1.2

**Bomba de Infusão:**

- Conexão direta via cabo RJ45 ao roteador
- Configurado para se comunicar com o computador no IP 192.168.1.2

### 2. Backend

O backend, localizado no computador com IP 192.168.1.2, é responsável por:

- Receber dados dos dispositivos médicos através da rede
- Processar e validar os dados recebidos
- Armazenar dados no banco de dados
- Gerenciar autenticação e autorização
- Servir a API REST para operações de cadastro, autenticação e armazenamento
- Distribuir dados em tempo real para o frontend via WebSocket

### 3. API da Aplicação

A API REST orquestra todo o backend com os seguintes recursos principais:

- **Autenticação:** Login, logout, tokens JWT
- **Cadastro:** Pacientes, médicos, dispositivos
- **Armazenamento:** Histórico de dados vitais, eventos, alarmes
- **Configurações:** Parâmetros de monitoramento, limites de alerta

### 4. Frontend

O frontend (aplicativo móvel ou web) se conecta ao backend via WebSocket para:

- Receber dados em tempo real dos dispositivos médicos
- Exibir sinais vitais e parâmetros do ventilador
- Mostrar alertas e alarmes
- Permitir interação com o sistema (configurações, controle)

## Protocolos de Comunicação

- **Dispositivos → Backend:** Protocolo proprietário via TCP/IP
- **Backend ↔ API:** HTTP/HTTPS com JSON
- **Backend ↔ Frontend:** WebSocket para dados em tempo real
- **Autenticação:** JWT (JSON Web Tokens)

## Segurança de Rede

- Todos os dispositivos estão na mesma rede local (192.168.1.x)
- O computador backend tem IP fixo (192.168.1.2)
- Comunicação interna não exposta à internet
- Autenticação obrigatória para acesso ao sistema
