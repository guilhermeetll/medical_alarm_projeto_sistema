# Roteiro de Apresentação Final e Slides — AlarmCare Pro (v2.1)

> **Arquivo de Slides PowerPoint (.pptx):** `docs/Apresentacao_AlarmCare_Pro (v2).pptx`  
> **Arquivo de Roteiro em Word (.docx):** `docs/Roteiro de Apresentação - AlarmCare Pro (v2).docx`

---

## Slide 1: AlarmCare Pro (1 min)
**Subtítulo:** *Gestão Inteligente de Alarmes Clínicos em UTI e Módulo de Configuração Clínica Personalizada*

### Contexto e Instituição
- Disciplina: Projeto de Sistemas de Software (Etapa 17)
- Pesquisa Aplicada: PIT/PIC HUCAM-UFES / EBSERH (2025–2026)
- Orientação: Profª. Silvia / Prof. Francisco de Assis Souza dos Santos

### Equipe de Desenvolvimento
- Guilherme Largura • Felicio Almeida • Italo Henzo Gomes Ferreira
- Kelvin Santos • Mikaele Vitorino
- Repositório Oficial: github.com/italo-henzo/medical_alarm (branch main)

> **Fala sugerida:** "Olá a todos. Apresentamos o AlarmCare Pro, plataforma de gerenciamento e monitoramento inteligente de alarmes de equipamentos médico-assistenciais em Unidades de Terapia Intensiva (UTI), desenvolvida no contexto do HUCAM-UFES/Ebserh e da disciplina de Projeto de Sistemas de Software, incluindo sua evolução para o Módulo de Configuração Clínica Personalizada."

---

## Slide 2: 1. O Problema: Fadiga de Alarmes e Poluição Sonora na UTI (1 min 30s)
**Subtítulo:** *Por que o modelo tradicional de alarmes à beira-leito compromete a segurança do paciente?*

### Dores Críticas na UTI
- Poluição Sonora Contínua: Monitores, ventiladores e bombas apitam simultaneamente a cada micro-oscilação fisiológica.
- Fadiga de Alarmes (Dessensibilização): 72% a 99% dos alarmes clínicos são falsos positivos ou sem relevância clínica imediata (Gorges et al., 2009; ECRI, 2022).
- Falta de Contexto à Distância: A equipe ouve o bipe no corredor, mas não sabe qual leito, equipamento ou gravidade sem ir até o quarto.

### Impacto Assistencial
- Atraso no tempo de resposta a emergências reais com risco imediato à vida.
- Sobrecarga cognitiva e estresse ocupacional na equipe médica e de enfermagem.
- Limites globais de fábrica nos equipamentos não diferenciam um paciente Adulto, Idoso, Neonato ou Crônico.

> **Fala sugerida:** "Em uma UTI, cada leito possui monitores multiparamétricos, ventiladores pulmonares e múltiplas bombas de infusão. Como esses aparelhos vêm com limites genéricos de fábrica, qualquer micro-oscilação dispara bipes estridentes. A literatura mostra que a grande maioria desses alertas não exige intervenção clínica, gerando a chamada 'fadiga de alarmes': a equipe sofre sobrecarga sensorial, não sabe à distância qual leito está em emergência real e o tempo de resposta aos eventos críticos acaba comprometido."

---

## Slide 3: 2. A Solução: Plataforma AlarmCare Pro + Módulo Clínico 2026 (1 min 30s)
**Subtítulo:** *Centralização em tempo real, filtro inteligente anti-fadiga e rastreabilidade clínica*

### 4 Pilares da Solução
- 1. Centralização Multi-Equipamento: Captação TCP simultânea de Monitor (HL7), Ventilador (HL7) e Bombas de Infusão (Binário Samtronic).
- 2. Configuração Clínica Personalizada: Limites (Mín/Máx) por paciente com Presets por Perfil Fisiológico (Adulto, Idoso, Neonato, Crônico).
- 3. Filtro Anti-Fadiga (Delay Programado): Retém oscilações transitórias (0s a 30s) antes do disparo sonoro.
- 4. Governança e Prontuário de Logs: Registro unificado por paciente (alterações de parâmetros com autor + transições de sinais vitais).

### Premissas de Segurança Clínica
- RN01 (Não-Atuação Terapêutica): O sistema apenas monitora e filtra alertas; jamais altera vazão de bomba ou PEEP/FiO2 do ventilador.
- RN03 (Independência Física): O reconhecimento (UC08) silencia o aplicativo e mede o tempo de resposta, sem desligar o alarme físico à beira-leito.

> **Fala sugerida:** "Para resolver esse problema, o AlarmCare Pro atua em quatro pilares: primeiro, centraliza em tempo real a telemetria do monitor, ventilador e bombas de infusão. Segundo, permite que o médico configure limites individualizados por paciente com presets automáticos para perfil Adulto, Idoso, Neonato ou Crônico. Terceiro, aplica um delay programado que filtra oscilações transitórias antes de tocar o alarme. E quarto, mantém um prontuário auditável de logs por paciente e métricas de tempo de resposta, sempre respeitando as regras RN01 e RN03 de não interferir nos parâmetros terapêuticos nem desligar o equipamento físico."

---

## Slide 4: 3. Usuários (RBAC) e Domínio de Cuidados Críticos (1 min 30s)
**Subtítulo:** *Controle de acesso diferenciado por perfil profissional na UTI (Objetivo Específico 4)*

### 4 Perfis Profissionais Implementados (users.role — RBAC Estrito)
- MÉDICO (Intensivista): Admite pacientes (UC10), configura/edita limites com presets, delay e justificativa (UC11), reconhece alarmes (UC08) e consulta logs/métricas (bloqueado para cadastrar hardware).
- ENFERMEIRO: Monitora painéis/curvas em tempo real (UC03–UC06), admite pacientes (UC10) e reconhece alarmes (UC08); bloqueado para alterar limites clínicos.
- ENGENHEIRO CLÍNICO: Cadastra dispositivos médicos por serial (UC09) e audita a trilha técnica/clínica (UC14/UC17); bloqueado para alterar limites ou admitir pacientes.
- ADMINISTRADOR: Gerencia contas e perfis RBAC (UC13) e possui acesso integral. Auto-cadastro inicial (UC01-A2) aplica Menor Privilégio (inicia como ENFERMEIRO).

### Catálogo Fisiológico (14 Parâmetros)
- Monitor (:2222): FC (20–300 bpm), SpO2 (50–100%), Pulso, FR (4–80 rpm), Temp (25–45 °C).
- Ventilador (:23000): Ppico (5–80 cmH2O), PEEP (0–30), FiO2 (21–100%), VTi, Complacência Dinâmica, FR Vent.
- Bomba (:22001–22003): Vazão (0.1–1200 mL/h), Volume Infundido, Pressão de Oclusão + 32 códigos nativos 0x6F.

> **Fala sugerida:** "No domínio da UTI, cada profissional possui responsabilidades estritas. Implementamos controle de acesso baseado em papéis (RBAC) com quatro perfis reais no banco: apenas o Médico Intensivista e o Admin podem criar ou alterar limites clínicos; o Enfermeiro realiza a vigilância contínua e o reconhecimento de alarmes; e o Engenheiro Clínico gerencia o parque de equipamentos e consulta a auditoria. Mapeamos 14 parâmetros clínicos nas três classes de equipamentos com validação automática de limites fisiológicos seguros."

---

## Slide 5: 4. Requisitos Funcionais, Não Funcionais e Regras de Negócio (1 min 30s)
**Subtítulo:** *Priorização MoSCoW do MVP até o Módulo de Governança e Métricas (v2.1)*

### Requisitos Funcionais (RF01 a RF12 — 100% Entregues)
- Essenciais: RF01 (Login JWT + Auditoria de Sessão), RF02 (Monitoramento e Curvas em Tempo Real), RF03 (Classificação LOW/MEDIUM/HIGH e Alertas), RF05 (Cadastro de Dispositivos), RF07 (Configuração de Limites + Presets + Delay).
- Importantes e Governança: RF04 (Reconhecimento Formal UC08 com Tempo de Resposta), RF06/RF12 (Cadastro de Paciente com Perfil e Leito), RF08 (Prontuário Unificado de Logs por Paciente e Auditoria), RF09 (Gestão de Usuários RBAC), RF10 (Modo Escuro/Som), RF11 (Painel de Métricas PIT Etapa 5).

### Regras de Negócio (RN01 a RN07) e RNFs
- RN01: Proibida atuação terapêutica remota.
- RN02 & RN05: Retenção histórica imutável e auditoria obrigatória com autor, valores antigo/novo e justificativa clínica.
- RN03: Reconhecimento no app não desliga alarme de beira-leito.
- RN06: Validação estrita min < max e PHYSIOLOGICAL_BOUNDS.
- RN07 & RNF02/RNF05: Latência < 1s, timeout de 'Sem Sinal' e reconexão automática TCP/WebSocket.

> **Fala sugerida:** "Nossa especificação contempla 12 requisitos funcionais, 8 requisitos não funcionais cobrindo todas as categorias de qualidade do roteiro e 7 regras de negócio. Destacamos a RN05, que exige justificativa clínica e identificação do autor em toda alteração de limite ou reconhecimento, e a RN06, que valida tanto no formulário Flutter quanto na API FastAPI que o valor mínimo seja menor que o máximo e esteja dentro dos limites fisiológicos humanos."

---

## Slide 6: 5. Modelagem: Casos de Uso e Diagrama de Classes do Domínio (1 min 30s)
**Subtítulo:** *Modelagem DDD e UML 2 sincronizada com o código-fonte*

### Destaques do Modelo de Domínio (v2.1)
- 17 Casos de Uso (UC01 a UC17) cobrindo os 4 atores.
- Generalização de Dispositivo: MonitorMultiparametrico (HL7 :2222), VentiladorMecanico (HL7 :23000) e BombaInfusao (Binário :22001).
- Entidades centrais: User (role), Patient (clinical_profile, bed), Device, AlarmConfiguration (priority, delay_seconds), AuditLog e VitalSignLog.

> **Fala sugerida:** "Na etapa de modelagem, estruturamos os 17 casos de uso e o Modelo de Classes segundo Domain-Driven Design. Como vemos no diagrama, a abstração de Dispositivo especializa o Monitor Multiparamétrico, o Ventilador Mecânico e a Bomba de Infusão através de uma Camada Anticorrupção no Gateway. As entidades persistentes User, Patient, Device, AlarmConfiguration, AuditLog e VitalSignLog refletem fielmente o modelo implementado no SQLAlchemy."

---

## Slide 7: 5. Modelo de Dados Físico Implementado (PostgreSQL 16) (1 min 30s)
**Subtítulo:** *6 tabelas transacionais em 3FN com rastreabilidade completa por paciente*

### Tabelas Ativas em app/models.py
- 1. users: credenciais bcrypt + role (ADMIN, MEDICO, ENFERMEIRO, ENGENHEIRO_CLINICO).
- 2. patients: medical_record único, bed e clinical_profile (ADULTO, IDOSO, NEONATO, CRONICO).
- 3. devices: serial_number único e type (monitor, ventilator, bomb).
- 4. alarm_configurations: min_value, max_value, priority, delay_seconds, notification_type.
- 5. audit_logs: user_id, patient_id, action (CREATE/UPDATE/DELETE/LOGIN/LOGOUT/ACKNOWLEDGE), previous/new_value (JSON) e justification.
- 6. vital_sign_logs: transições ALARM_HIGH, ALARM_LOW, SUPPRESSED_BY_DELAY, NORMALIZED + acknowledged_by_user_id e acknowledged_at.

> **Fala sugerida:** "No Modelo de Dados físico no PostgreSQL 16, priorizamos uma estrutura limpa em Terceira Forma Normal composta por 6 tabelas ativas: users, patients, devices, alarm_configurations, audit_logs e vital_sign_logs. Um diferencial importante que implementamos é que tanto audit_logs quanto vital_sign_logs possuem chave estrangeira para o paciente, permitindo montar o Prontuário Unificado de Logs que cruza quem alterou um parâmetro com o que aconteceu nos sinais vitais daquele paciente."

---

## Slide 8: 6. Arquitetura Distribuída e Fluxo em Tempo Real (1 min 30s)
**Subtítulo:** *Integração TCP → Gateway Flask-SocketIO ↔ API FastAPI ↔ App Flutter*

### Pipeline Ponta a Ponta (< 1 segundo)
- 1. Aquisição TCP: Simuladores/Equipamentos enviam pacotes HL7 (:2222 e :23000) e Binários (:22001–22003) ao Gateway.
- 2. Sincronização: Gateway busca GET /configs/active-limits na API FastAPI e mantém cache em memória.
- 3. Filtro de Persistência (Delay): Gateway avalia min/max e aguarda delay_seconds antes de promover a violação a alarme.
- 4. Difusão e Persistência: Emite evento Socket.IO (:4444) ao App Flutter e despacha transições de estado para POST /configs/vital-events.

> **Fala sugerida:** "A arquitetura foi dividida em microsserviços conteinerizados para isolar o tráfego pesado de tempo real da lógica transacional REST. O Gateway Flask-SocketIO escuta cinco portas TCP simultâneas, traduz os protocolos HL7 e binário, aplica em memória os limites e o delay configurados na API FastAPI e emite os dados via WebSocket para o aplicativo Flutter em menos de um segundo. Quando ocorre uma transição relevante no sinal vital, o Gateway registra o evento de forma assíncrona na API."

---

## Slide 9: 7. Stack Tecnológica e Justificativa das Escolhas (1 min)
**Subtítulo:** *Conformidade com a Ata de Tecnologias e requisitos de missão crítica*

### Backend, Gateway e Banco de Dados
- Python 3.11 + FastAPI + SQLAlchemy 2.0: Alta produtividade, validação forte com Pydantic v2, documentação OpenAPI/Swagger nativa e migração automática.
- Python + Flask-SocketIO (Eventlet): Gerenciamento leve de múltiplos sockets TCP concorrentes e broadcast WebSocket de baixa latência.
- PostgreSQL 16: Robustez transacional ACID para trilha de auditoria clínica e retenção histórica (RN02).

### Frontend Móvel/Web, Simuladores e DevOps
- Flutter (Dart) + Provider + FlutterSecureStorage: Código único multiplataforma (Web, Windows, Android, iOS), gráficos fl_chart em tempo real e guarda segura do JWT.
- Node.js + TypeScript (tsx): Simuladores de hardware médico baseados em capturas reais (Prolife, Tecme GraphNet e Samtronic Icatu) com reconexão automática.
- Docker & Docker Compose: Orquestração completa em rede interna isolada com um único comando.

> **Fala sugerida:** "A escolha tecnológica equilibra desempenho de tempo real e segurança: FastAPI com Pydantic garante validação rigorosa das regras clínicas e RBAC; Flask-SocketIO com Eventlet lida com as conexões TCP contínuas dos aparelhos; PostgreSQL 16 assegura a integridade referencial da auditoria; Flutter entrega uma interface responsiva única para tablets, smartphones e desktop; e os simuladores em TypeScript reproduzem fielmente os equipamentos reais dentro de containers Docker isolados."

---

## Slide 10: 8. Demonstração Prática do Sistema (Passo a Passo) (3 min)
**Subtítulo:** *Roteiro guiado de 5 passos cobrindo monitoramento, configuração, logs e métricas*

### Passos 1 a 3 da Demo
- 1. Login e RBAC (UC01): Entrar como 'medico' (ou 'admin'), mostrando o banner de Perfil RBAC e o bloqueio quando logado como 'enfermeiro'.
- 2. Monitoramento em Tempo Real (UC03–UC07): Exibir Dashboard, curvas do Monitor (MONITOR001/002), Ventilador e Bombas recebendo telemetria ao vivo.
- 3. Configurar Regra com Preset e Delay (UC11): No Wizard, selecionar paciente (ex.: Neonato ou Adulto), clicar em 'Preset', definir Delay de 5s, Prioridade HIGH e Justificativa Clínica.

### Passos 4 e 5 da Demo
- 4. Disparo e Reconhecimento Auditado (UC08): Observar o alerta visual/sonoro quando o sinal ultrapassa o limite e clicar em 'Reconhecer (UC08)', mostrando o cálculo do Tempo de Resposta em segundos.
- 5. Prontuário de Logs por Paciente e Métricas (UC12/UC14/UC17): Abrir 'Logs do Paciente' (mostrando alterações de parâmetros com o Nome/Cargo do profissional + eventos de sinais vitais) e o 'Painel de Métricas (Etapa 5 PIT)'.

> **Fala sugerida:** "Na nossa demonstração ao vivo, percorremos cinco cenas: primeiro fazemos login demonstrando o controle de perfil RBAC. Em seguida, mostramos o Dashboard e os gráficos de ondas recebendo pacotes reais dos simuladores do Monitor, Ventilador e Bomba. No terceiro passo, abrimos o Wizard de Configuração Clínica, aplicamos o Preset do perfil fisiológico do paciente, configuramos um delay contra alarmes transitórios e informamos a justificativa clínica. No quarto passo, vemos o alarme disparar e realizamos o Reconhecimento formal (UC08), que silencia o app e calcula o tempo de resposta. Por fim, abrimos o Prontuário Unificado de Logs do Paciente e o Painel de Métricas."

---

## Slide 11: 9. Testes Automatizados e Validação (CT01 a CT15) (1 min 30s)
**Subtítulo:** *Verificação de regras de negócio, limites fisiológicos, RBAC e delay no Gateway*

### Testes de Validação e Segurança (API)
- CT01–CT03 (Sessão): Login JWT válido, bloqueio de usuário inativo (403) e auditoria automática de LOGIN e LOGOUT.
- CT04–CT06 (Fisiologia e RN05/RN06): Rejeição automática (400) para min >= max, valores fora de PHYSIOLOGICAL_BOUNDS (ex.: SpO2 > 100%) ou sem justificativa clínica.
- CT07–CT08 (RBAC): Bloqueio (403) de escrita clínica para ENFERMEIRO e ENGENHEIRO_CLINICO; liberação de leitura de auditoria.

### Testes de Tempo Real e Anti-Fadiga (Gateway)
- CT09 (Supressão por Delay): Oscilação de FC=135 bpm com duração menor que delay_seconds=1s é retida sem tocar alarme falso e gera log SUPPRESSED_BY_DELAY.
- CT10–CT11 (Disparo Monitor e Ventilador): Persistência acima de delay_seconds dispara ALARM_HIGH no Monitor e no Ventilador (PEEP=16 cmH2O).
- CT12–CT15 (UC08, Logs e Métricas): Reconhecimento grava tempo de resposta e atualiza taxa de redução de fadiga (%).

> **Fala sugerida:** "Para comprovar a confiabilidade do sistema, elaboramos 15 casos de teste cobrindo desde autenticação e RBAC até a validação fisiológica e o motor de tempo real, automatizados no script test_clinical_module_2026.py. Os testes comprovam que qualquer tentativa de salvar limites invertidos, fora da faixa fisiológica humana, sem justificativa ou por um perfil não autorizado é bloqueada pela API, e que o Gateway retém oscilações transitórias menores que o delay configurado."

---

## Slide 12: 10. Conclusão, Aprendizados e Evoluções Futuras (1 min 30s)
**Subtítulo:** *Resultados alcançados no projeto e próximos passos no HUCAM-UFES*

### Objetivos Alcançados e Aprendizados
- Plataforma 100% funcional, conteinerizada e integrada ponta a ponta (Simuladores TCP → Gateway → API → PostgreSQL → Flutter).
- Implementação completa do Módulo 2026: 14 parâmetros, Presets por Perfil Fisiológico, Delay Anti-Fadiga, RBAC de 4 perfis, Reconhecimento UC08, Prontuário de Logs por Paciente e Painel de Métricas.
- Aprendizados: Integração de protocolos médicos heterogêneos (HL7 e binário) com arquitetura reativa e governança auditável.

### Limitações e Evoluções Futuras
- Substituir polling interno de 10s entre Gateway e API por notificação push instantânea (Webhook/Redis PubSub).
- Adicionar regras clínicas multi-parâmetro combinadas (AND/OR, ex.: FC > 110 AND Temp > 38 °C para triagem de sepse).
- Exportação nativa de relatórios de métricas em CSV/PDF e implantação piloto com os equipamentos físicos na UTI do HUCAM.

> **Fala sugerida:** "Concluímos o projeto com todos os requisitos do MVP e do Módulo de Configuração Clínica Personalizada de 2026 implementados, testados e documentados. O sistema demonstra na prática como a engenharia de software aplicada à saúde pode filtrar alarmes transitórios, dar contexto imediato à equipe e registrar métricas objetivas de tempo de resposta. Como evoluções futuras para a etapa clínica no HUCAM, mapeamos a sincronização via push instantâneo, regras multi-parâmetro combinadas e exportação de relatórios científicos em CSV e PDF. Muito obrigado e estamos à disposição para perguntas!"

---
