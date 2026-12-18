# Orderly Framework 🛠️

> Framework de Aplicação *Gray-Box* para Gestão Operacional, Rastreabilidade de Lotes e Inteligência Determinística em E-Commerces Sob Demanda (*Make-to-Order*).

---

### Identificação do Projeto

- **Instituição:** Universidade Federal do Rio Grande do Norte (UFRN)
- **Departamento:** Departamento de Informática e Matemática Aplicada (DIMAp)
- **Curso:** Bacharelado em Tecnologia da Informação (BTI)
- **Disciplina:** Projeto Detalhado de Software (DIM0138)
- **Docente Responsável:** Prof. Dr. Uirá Kulesza
- **Discentes:**
  - Glauco Sales Paiva Virginio
  - Pedro Lucas Maia de Paiva
  - Yuri Gabriel de Macedo Machado
- **Interface Web (Frontend):** [orderly-frontend](https://github.com/nzsyuu/orderly-frontend)

---

## 📌 Visão Geral do Sistema

O **Orderly** evoluiu de uma aplicação vertical de *food service* para um **Framework de Aplicação Orientado a Domínio (*Gray-Box Framework*)**, projetado para sustentar operações de e-commerce sob demanda (*Make-to-Order*) baseadas na transformação ou composição de insumos.

O sistema abstrai todo o ciclo operacional compartilhado por esse segmento — gestão de catálogo com ficha técnica (*Bill of Materials* / receitas), controle de estoque rastreado por lotes, carrinho e *checkout*, ciclo de vida de pedidos, controle dinâmico de capacidade operacional da unidade, motor determinístico de *insights* diários e relatórios analíticos — separando rigorosamente **Pontos Fixos (*Frozen Spots*)** de **Pontos Variáveis (*Hot Spots*)** em uma estrutura **Maven Multi-Módulo**:

```text
orderly/
├── orderly-framework/                 # 📦 NÚCLEO DO FRAMEWORK (Frozen Spots + Contratos de Hot Spots)
│   └── src/main/
│       ├── java/bti/pds/dinner/       # Bounded Contexts, Template Methods, Segurança e Observabilidade
│       └── resources/
│           ├── orderly-defaults.properties
│           ├── env/                   # Chaves RSA (app.key / app.pub) compartilhadas
│           └── db/migration/          # Migrations estruturais do Flyway (V1..V21)
│
├── instances/                         # 🚀 INSTÂNCIAS DE APLICAÇÃO (Executáveis Spring Boot)
│   ├── instance-burger/               # Instância 1: Orderly Burger (Hamburgueria Delivery)
│   ├── instance-pharmacy/             # Instância 2: Orderly Pharma (Farmácia de Manipulação)
│   └── instance-pcbuilder/            # Instância 3: Orderly Custom Rigs (Montadora de PCs)
│
├── scripts/init-databases.sql         # Criação automática dos 3 bancos lógicos no PostgreSQL
├── compose.yaml                       # PostgreSQL Multi-DB + Redis + Stack Grafana OTel-LGTM
└── pom.xml                            # POM Pai agregador (Java 25 + Spring Boot 4.1)
```

---

## 🚀 Instâncias do Framework

Para validar a flexibilidade e o reuso arquitetural do `orderly-framework`, três aplicações completas de domínios distintos foram instanciadas sobre o mesmo núcleo, podendo ser executadas **simultaneamente** no mesmo ambiente local sem colisão de portas, dados ou sessão:

| Instância (Módulo) | Marca (`app.brand.name`) | Domínio de Negócio | Porta | Database PostgreSQL | Redis DB | Cookie JWT |
| :--- | :--- | :--- | :---: | :--- | :---: | :--- |
| `instances/instance-burger` | **Orderly Burger** | Gastronomia e Hamburgueria Delivery | `8080` | `orderly_burger` | `0` | `orderly_burger_token` |
| `instances/instance-pharmacy` | **Orderly Pharma** | Farmácia de Manipulação Magistral | `8081` | `orderly_pharma` | `1` | `orderly_pharma_token` |
| `instances/instance-pcbuilder` | **Orderly Custom Rigs** | Montagem de PCs Customizados | `8082` | `orderly_pc` | `2` | `orderly_pcbuilder_token` |

---

## 🔥 Pontos Variáveis (*Hot Spots*) e Matriz de Especialização

O Orderly caracteriza-se como um **Framework *Gray-Box*** por combinar:
- **Composição *Black-Box* (Padrão *Strategy*):** Interfaces de domínio injetadas nos serviços do núcleo para algoritmos cuja natureza varia radicalmente entre verticais (alocação de lotes, consumo/cancelamento, precificação, previsão de demanda e ação sobre lotes críticos).
- **Herança *White-Box* (Padrão *Template Method*):** Classe abstrata `StoreCapacityPolicy`, que preserva o esqueleto invariante de decisão de disponibilidade da loja (`FECHADA` $\rightarrow$ *hook* de requisitos operacionais $\rightarrow$ pausa automática $\rightarrow$ `cargaAtual >= capacidadeEfetiva`) e delega os cálculos específicos às subclasses.

Todos os **6 Hot Spots** residem estritamente dentro de seus respectivos *Bounded Contexts*, sem acoplamento cruzado entre módulos:

| Hot Spot (Módulo / Padrão) | 🍔 `instance-burger` | 💊 `instance-pharmacy` | 🖥️ `instance-pcbuilder` |
| :--- | :--- | :--- | :--- |
| **`LotAllocationStrategy`**<br>(`stock` · *Strategy*) | **FEFO Tradicional:** consome primeiro os lotes mais próximos do vencimento, permitindo fracionar entre múltiplos lotes. | **FEFO Sanitário + Lote Único:** exige validade superior à margem de tratamento (`+30 dias`) e proíbe fracionamento entre lotes distintos (`LotAllocationPolicyException`). | **FIFO Contábil:** aloca pela ordem cronológica de entrada (`receivedAt`), dispensando data de validade (`requiresExpiryDate = false`). |
| **`SaleConsumptionStrategy`**<br>(`sales` · *Strategy*) | Cancela e estorna apenas em `PENDENTE` (bloqueia cancelamento com pedido `EM_PREPARO` na chapa); perda técnica de `0%`. | Cancela e estorna apenas em `PENDENTE`; aplica **fator de perda técnica de `+5%` (`0.05`)** na manipulação/encapsulamento. | Permite cancelamento reversível em `PENDENTE` e `EM_PREPARO` (bancada), **estornando 100% das peças intactas** ao estoque; perda de `0%`. |
| **`OrderPricingStrategy`**<br>(`sales` · *Strategy*) | Preço de cardápio dos itens + frete tabelado por bairros de Natal/RN. | Custo das fórmulas + taxa técnica de manipulação por item (`R$ 12,00`) + frete local com adicional térmico (`R$ 8,00`). | Soma dos componentes + mão de obra de montagem/*stress test* (`R$ 250,00`/máquina) + seguro *ad valorem* (`1,5%`) + frete nacional por faixa de CEP. |
| **`DemandForecastStrategy`**<br>(`insights` · *Strategy*) | **Média por Dia da Semana (`WEEKDAY_AVERAGE`):** janela de 8 semanas do mesmo dia da semana, contabilizando dias com zero venda. | **Média Móvel Contínua:** projeção diária suavizada sobre janela corrida dos últimos 30 dias. | **Projeção por *Lead Time*:** demanda projetada para cobrir o horizonte de reposição de hardware (14 dias sobre histórico de 60 dias). |
| **`CriticalLotActionStrategy`**<br>(`insights` · *Strategy*) | Sugere **promoções comerciais no cardápio** para escoar insumos perecíveis vencendo em até 3 dias. | Emite alerta de **quarentena e descarte sanitário** (`SANITARY_QUARANTINE`, janela de 30 dias), vedando promoções de medicamentos. | Detecta ***Aging Stock*** (componentes parados há mais de 90 dias) e sugere **Kits / *Bundles* de Upgrade**. |
| **`StoreCapacityPolicy`**<br>(`store` · *Template Method*) | Carga direta `1:1` de pedidos ativos na cozinha frente ao limite `maxOrdersInProgress`. | Exige cobertura do **Farmacêutico RT** (`08:00–20:00`) fora da janela de **sanitização** (`12:00–13:00`) e aplica margem sanitária de `80%` nas cabines. | Pondera carga em **horas-homem** (`4h`/máquina) frente às horas disponíveis por bancada técnica (`8h`/turno, com redução próximo ao fechamento). |

---

## 🎯 Destaques de Design e Arquitetura de Software

Além da estrutura de reutilização do framework, o núcleo (`orderly-framework`) aplica padrões rigorosos de engenharia de software:

### 1. DDD, Clean Architecture e Domínio Rico
- Cada módulo é dividido em **`domain`**, **`application`** e **`infrastructure`**, respeitando a Regra de Dependência (o domínio não depende de Spring Web, JPA ou detalhes externos).
- Entidades ricas encapsulam suas próprias invariantes de negócio sem exposição indiscriminada de *setters*, comunicando-se com a camada externa por objetos `Input`/`Output`.

### 2. Autenticação Multi-Instância e Arquitetura Orientada a Eventos
- **Segurança Criptográfica Assimétrica:** Autenticação *stateless* via JWT assinado com par de chaves RSA de 2048 bits (PKCS#8), suportando resolução híbrida via **Cookie HTTP isolado por instância** (`app.security.cookie.name`) e cabeçalho `Authorization: Bearer`.
- **Eventos Assíncronos em Virtual Threads:** Fluxos secundários (e-mails de verificação e recuperação de senha via [Resend API](https://resend.com/)) são disparados por Eventos de Domínio (`OnUserRegisteredEvent`, `OnPasswordResetedEvent`) e processados em *background* com identidade visual parametrizada por instância (`app.brand.name`).

### 3. Relatórios Analíticos com *Ports & Adapters* e Spring JDBC
- Para agregações financeiras, curva de produtos e movimentações de estoque de alto volume, o módulo `reports` evita a sobrecarga de ORM utilizando consultas otimizadas com **Spring JDBC** (`JdbcTemplate`).
- O domínio define portas puras (`SalesReportDataPort`, `StockReportDataPort`), enquanto a infraestrutura implementa os adaptadores JDBC (`SalesReportDataAdapter`, `StockReportDataAdapter`), preservando 100% da integridade arquitetural.

### 4. Observabilidade Distribuída (OpenTelemetry + LGTM) e Tratamento Global de Erros
- **Telemetria Unificada:** Instrumentação nativa com **Micrometer**, **OpenTelemetry** e `@Observed`, exportando via OTLP para o contêiner `grafana/otel-lgtm`:
  - **Logs (Grafana Loki):** Correlação automática de `traceId` e `spanId` em todas as linhas de log e mascaramento de dados sensíveis/LGPD (`LogMaskUtils`).
  - **Traces (Grafana Tempo):** Rastreamento ponta a ponta das requisições HTTP, integrações externas e tarefas `@Async` (com propagação de contexto em *Virtual Threads* via `ContextPropagatingTaskDecorator`).
  - **Métricas (Prometheus / Mimir):** Indicadores de JVM, HTTP e timers de negócio visualizados no **Grafana** com distinção por `service.instance.id`.
- **Hierarquia Única de Exceções:** Todas as falhas de negócio estendem classes semânticas derivadas de `DomainException` e `ErrorCategory`, tratadas centralizadamente pelo `GlobalExceptionHandler` (detalhes em [`docs/OBSERVABILIDADE.md`](docs/OBSERVABILIDADE.md)).

---

## 🏛️ Organização dos Bounded Contexts (Módulos do Core)

Dentro de `orderly-framework`, cada pacote representa um contexto delimitado independente:

| Módulo | Responsabilidade no Framework |
| :--- | :--- |
| `auth` | Cadastro, perfis, tokens, autenticação JWT RSA (Cookie por instância + Bearer) e eventos transacionais de e-mail. |
| `store` | Gestão da unidade operacional, horários (incluindo modo 24h) e *Template Method* de capacidade (`StoreCapacityPolicy`). |
| `product` | Catálogo de produtos vendáveis, fichas técnicas (composição de insumos/BOM) e gestão de imagens via Cloudinary. |
| `stock` | Controle de insumos, movimentações, rastreabilidade de lotes e *Hot Spot* de alocação (`LotAllocationStrategy`). |
| `shoppingCart` | Gestão de itens no carrinho em cache (Redis) e cálculo de subtotal por cliente. |
| `sales` | Ciclo de vida de pedidos, endereços de entrega (com `deliveryState`), simulação de frete e *Hot Spots* de consumo e precificação. |
| `insights` | Orquestração do briefing operacional diário, estoque crítico, sugestão de compras e *Hot Spots* de demanda e lotes críticos. |
| `reports` | Geração de relatórios gerenciais consolidados de vendas e estoque via adaptadores Spring JDBC. |
| `address` | Gestão de endereços e vinculação territorial de clientes e unidades. |
| `common` | Hierarquia base `DomainException`, `GlobalExceptionHandler`, utilitários HTTP/LGPD e configuração de relógio/observabilidade. |

---

## ⚖️ Trade-offs e Decisões de Escopo

- **Ausência de Gateway de Pagamento Externo:** Não foram integrados *gateways* reais de pagamento (ex.: Stripe, MercadoPago). As transições financeiras do pedido são gerenciadas internamente para concentrar o esforço de engenharia na modelagem rica dos domínios, desacoplamento dos *Hot Spots*, rastreabilidade de lotes e motor analítico.
- **Infraestrutura Compartilhada com Isolamento Lógico:** Em vez de exigir 3 contêineres PostgreSQL e 3 contêineres Redis simultâneos, o `compose.yaml` provisiona uma única instância leve de cada serviço e isola os dados das aplicações por *databases* lógicas (`orderly_burger`, `orderly_pharma`, `orderly_pc`) e índices do Redis (`0`, `1`, `2`).

---

## 🛠️ Stack Tecnológica

- **Linguagem:** Java 25 (com *Virtual Threads* habilitadas)
- **Framework & Build:** Spring Boot 4 (`4.1.1`), Maven Multi-Module
- **Segurança:** Spring Security, OAuth2 Resource Server, JWT (Assinatura RSA 2048-bit)
- **Persistência & Banco de Dados:** PostgreSQL (Multi-Database), Spring Data JPA, Spring JDBC (`JdbcTemplate`), Flyway Migrations
- **Cache:** Redis, Spring Data Redis
- **Observabilidade:** OpenTelemetry, Micrometer Tracing (`@Observed`), Spring Boot Actuator, Grafana LGTM (Loki, Grafana, Tempo, Prometheus)
- **Infraestrutura & Containers:** Docker, Docker Compose (`compose.yaml`), Testcontainers
- **Integrações Externas:** Cloudinary API (Imagens do Catálogo), Resend API (E-mails Transacionais)
- **Testes:** JUnit 5, Mockito, Testcontainers

---

## 🚀 Guia Rápido de Execução (Quick Start)

### Pré-requisitos
- **Java 25** instalado
- **Docker e Docker Compose** ativos
- **OpenSSL** (para geração do par de chaves RSA do JWT)

### Passo a Passo

1. **Clonar o Repositório:**
   ```bash
   git clone https://github.com/Pedro-Lucas-Maia/orderly.git
   cd orderly
   ```

2. **Gerar o Par de Chaves Criptográficas RSA (no módulo do Framework):**
   ```bash
   mkdir -p orderly-framework/src/main/resources/env
   openssl genpkey -algorithm RSA -out orderly-framework/src/main/resources/env/app.key -pkeyopt rsa_keygen_bits:2048
   openssl rsa -pubout -in orderly-framework/src/main/resources/env/app.key -out orderly-framework/src/main/resources/env/app.pub
   ```

3. **Configurar as Variáveis de Ambiente Obrigatórias:**
   ```bash
   export CLOUDINARY_CLOUD_NAME=seu_cloud_name
   export CLOUDINARY_API_KEY=sua_api_key
   export CLOUDINARY_API_SECRET=seu_api_secret
   export RESEND_API_KEY=sua_resend_api_key   # Opcional para testes locais sem envio real de e-mail
   ```

4. **Subir a Infraestrutura e Instalar o Núcleo do Framework:**
   ```bash
   docker compose up -d
   ./mvnw clean install -DskipTests
   ```

5. **Executar a(s) Instância(s) Desejada(s):**
   Você pode iniciar uma instância específica ou rodar as três simultaneamente em terminais separados:
   ```bash
   # Instância 1: Hamburgueria Delivery (http://localhost:8080)
   ./mvnw spring-boot:run -pl instances/instance-burger

   # Instância 2: Farmácia de Manipulação (http://localhost:8081)
   ./mvnw spring-boot:run -pl instances/instance-pharmacy

   # Instância 3: Montadora de PCs Customizados (http://localhost:8082)
   ./mvnw spring-boot:run -pl instances/instance-pcbuilder
   ```

> 📖 Para detalhes completos de variáveis por instância, execução via IDE, solução de problemas e acesso ao Grafana, consulte [`docs/SETUP.md`](docs/SETUP.md).

---

## 🌱 Dados de Demonstração (Seeds) & Acessos Locais

Ao iniciar cada instância, o **Flyway** cria automaticamente a estrutura de tabelas do framework (`V1` a `V21`), o usuário administrador e o **catálogo base de produtos e fichas técnicas** específico daquela aplicação (`V100`/`V101`).

Para popular adicionalmente uma **massa histórica realista de ~90 dias de operação** (clientes, lotes em diferentes faixas de validade/*aging*, movimentações e histórico de vendas para exercitar os algoritmos de `insights` e `reports`), execute os scripts de demonstração de cada instância com o Docker ativo:

```bash
# Popular histórico de demonstração da Hamburgueria (orderly_burger)
./instances/instance-burger/scripts/seed-insights-demo.sh

# Popular histórico de demonstração da Farmácia (orderly_pharma)
./instances/instance-pharmacy/scripts/seed-insights-demo.sh

# Popular histórico de demonstração da Montadora de PCs (orderly_pc)
./instances/instance-pcbuilder/scripts/seed-insights-demo.sh
```

### Credenciais Padrão de Desenvolvimento

| Serviço / Perfil | Endereço / Identificador | Credenciais |
| :--- | :--- | :--- |
| **Usuário Admin (nas 3 instâncias)** | APIs `8080`, `8081`, `8082` / [Frontend Web](https://github.com/nzsyuu/orderly-frontend) | `admin@orderly.com` / `admin123` |
| **Painel Grafana (Logs, Traces e Métricas)** | `http://localhost:3000` | `admin` / `admin` |

---

## 🧪 Qualidade de Código e Testes

O projeto conta com testes unitários agnósticos no núcleo do framework, testes unitários dedicados para todas as especializações de *Hot Spots* de cada domínio e testes de integração com **Testcontainers**.

```bash
# Executar toda a suíte de testes (Framework + todas as 3 Instâncias)
./mvnw test

# Executar apenas os testes unitários agnósticos do núcleo do framework
./mvnw test -pl orderly-framework

# Executar os testes de uma instância específica
./mvnw test -pl instances/instance-burger -am
```

---

## 📚 Documentações Complementares

- ⚙️ [Guia Completo de Configuração e Execução (`docs/SETUP.md`)](docs/SETUP.md)
- 🏛️ [Guia de Evolução Arquitetural — Do Monólito ao Framework (`docs/EVOLUCAO-ARQUITETURAL-FASE2.md`)](docs/EVOLUCAO-ARQUITETURAL-FASE2.md)
- 🗺️ [Roadmap de Engenharia e Modelagem dos Hot Spots (`docs/FASE2-ROADMAP-IMPLEMENTACAO.md`)](docs/FASE2-ROADMAP-IMPLEMENTACAO.md)
- 📐 [Guia de Arquitetura DDD & Clean Architecture (`docs/ARCHITECTURE.md`)](docs/ARCHITECTURE.md)
- 📈 [Guia de Observabilidade, Logging e Tratamento de Erros (`docs/OBSERVABILIDADE.md`)](docs/OBSERVABILIDADE.md)
- 🧩 [Diagramas de Classes UML — Antes e Após Refatoração (`docs/diagramas-classes/`)](docs/diagramas-classes/)
- 📊 [Documentação Original de Cálculos e APIs de Insights (`docs/insights/03-Calculos-e-API.md`)](docs/insights/03-Calculos-e-API.md)
- 🌐 [Repositório da Interface Web — Frontend (`orderly-frontend`)](https://github.com/nzsyuu/orderly-frontend)
