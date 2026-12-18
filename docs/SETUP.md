# Guia de Configuração e Execução (Setup)

Este guia descreve todos os passos necessários para preparar o ambiente local, configurar credenciais, subir a infraestrutura compartilhada e executar o **Orderly Framework** e suas **três instâncias de aplicação** (`instance-burger`, `instance-pharmacy` e `instance-pcbuilder`).

---

## Pré-requisitos

Certifique-se de ter instalado e ativo na sua máquina:
- **Java JDK 25** (`java -version`)
- **Docker** e **Docker Compose v2** (`docker compose version`)
- **OpenSSL** (para geração local das chaves criptográficas RSA do JWT)
- *(O Maven não precisa estar instalado globalmente — utilize o wrapper `./mvnw` na raiz do repositório).*

---

## Visão Geral da Configuração Multi-Módulo

Com a evolução do Orderly para um projeto **Maven Multi-Módulo**, a configuração segue o princípio de **Convenção sobre Configuração**:

1. **`orderly-framework` (`orderly-framework/src/main/resources/`):**
   - Armazena as configurações compartilhadas em `orderly-defaults.properties` (Flyway, credenciais de banco padrão, Cloudinary, Resend, Virtual Threads, Actuator e exportação OpenTelemetry).
   - Centraliza o par de chaves RSA do JWT em `orderly-framework/src/main/resources/env/` (`app.key` e `app.pub`), herdado automaticamente no *classpath* por todas as instâncias.
   - Contém as migrations estruturais do banco de dados (`V1` a `V21`).
2. **Instâncias (`instances/<modulo>/src/main/resources/`):**
   - Cada aplicação importa `orderly-defaults.properties` via `spring.config.import=optional:classpath:orderly-defaults.properties`.
   - Sobrescreve apenas o que é exclusivo daquela instância: porta HTTP (`server.port`), banco lógico PostgreSQL, índice de database do Redis, nome do cookie JWT (`app.security.cookie.name`), marca nos e-mails (`app.brand.name`), parâmetros das suas estratégias de domínio e migrations de catálogo (`V100+`).

---

## 1. Chaves Criptográficas RSA (JWT)

A autenticação utiliza tokens JWT assinados digitalmente com um par de chaves assimétricas RSA de 2048 bits (formato PKCS#8). Por segurança, **essas chaves não são versionadas no Git** (`.gitignore` ignora `/orderly-framework/src/main/resources/env/**`) e devem ser geradas localmente uma única vez no módulo `orderly-framework`.

Na **raiz do repositório**, execute:

```bash
mkdir -p orderly-framework/src/main/resources/env

# 1. Gera a chave privada RSA (PKCS#8)
openssl genpkey -algorithm RSA \
  -out orderly-framework/src/main/resources/env/app.key \
  -pkeyopt rsa_keygen_bits:2048

# 2. Extrai a chave pública correspondente
openssl rsa -pubout \
  -in orderly-framework/src/main/resources/env/app.key \
  -out orderly-framework/src/main/resources/env/app.pub
```

> **Importante:** Como as chaves ficam em `orderly-framework/src/main/resources/env/`, todas as 3 instâncias passam a enxergá-las automaticamente via `classpath:env/app.key` e `classpath:env/app.pub` assim que o módulo `orderly-framework` é compilado. **Nunca** faça commit de chaves reais.

---

## 2. Variáveis de Ambiente e Integrações Externas

### Cloudinary (Armazenamento de Imagens — Obrigatório)

O módulo `product` utiliza o [Cloudinary](https://cloudinary.com/) para upload, hospedagem e remoção das imagens do catálogo.

> **Atenção:** As três variáveis do Cloudinary são **obrigatórias no startup**. Se não estiverem definidas no ambiente, o Spring Boot falhará ao inicializar o bean `CloudinaryConfig`.

1. Crie uma conta gratuita no [Cloudinary](https://cloudinary.com/) e copie **Cloud Name**, **API Key** e **API Secret** no painel.
2. Exporte as variáveis na sessão do terminal (ou adicione nas *Environment Variables* da *Run Configuration* da sua IDE):
   ```bash
   export CLOUDINARY_CLOUD_NAME=seu_cloud_name
   export CLOUDINARY_API_KEY=sua_api_key
   export CLOUDINARY_API_SECRET=seu_api_secret
   ```

### Resend (E-mails Transacionais)

O módulo `auth` utiliza a API do [Resend](https://resend.com/) para envio assíncrono de e-mails de verificação de conta e recuperação de senha, personalizados com a marca de cada instância (`app.brand.name`).

1. Crie uma conta no [Resend](https://resend.com/) e gere uma **API Key**.
2. Exporte a variável no ambiente:
   ```bash
   export RESEND_API_KEY=re_sua_chave_gerada_aqui
   ```
   > **Nota:** Caso omitida, a aplicação sobe normalmente com o valor padrão `default_api_key`, porém chamadas reais de disparo de e-mail retornarão erro nos logs assíncronos.

### Resumo das Variáveis de Ambiente Globais

| Variável | Propriedade Spring | Descrição | Obrigatória? | Valor Padrão |
| :--- | :--- | :--- | :---: | :--- |
| `CLOUDINARY_CLOUD_NAME` | `cloudinary.cloud-name` | Nome da conta/cloud no Cloudinary | **Sim** | - |
| `CLOUDINARY_API_KEY` | `cloudinary.api-key` | Chave de API do Cloudinary | **Sim** | - |
| `CLOUDINARY_API_SECRET` | `cloudinary.api-secret` | Segredo de API do Cloudinary | **Sim** | - |
| `RESEND_API_KEY` | `resend.api.key` | Chave de API do Resend | Não* | `default_api_key` (*necessária p/ envio real) |
| `FRONTEND_BASE_URL` | `app.frontend.base-url` | URL base usada nos links enviados por e-mail | Não | `http://localhost:3000` |
| `JWT_EXPIRATION` | `app.security.jwt.expiration-seconds` | Tempo de expiração do token JWT (segundos) | Não | `300` |
| `DB_HOST` | *(usada em `spring.datasource.url`)* | Host do servidor PostgreSQL | Não | `localhost` |
| `DB_PORT` | *(usada em `spring.datasource.url`)* | Porta do servidor PostgreSQL | Não | `5432` |
| `DB_NAME` | *(usada em `spring.datasource.url`)* | Sobrescreve o database da instância atual | Não | *(varia por instância — ver tabela abaixo)* |
| `DB_USERNAME` | `spring.datasource.username` | Usuário do PostgreSQL | Não | `myuser` |
| `DB_PASSWORD` | `spring.datasource.password` | Senha do PostgreSQL | Não | `secret` |

### Configurações Padrão de Cada Instância

Cada módulo em `instances/` já vem pré-configurado para rodar simultaneamente aos demais sem conflitos:

| Configuração | 🍔 `instance-burger` | 💊 `instance-pharmacy` | 🖥️ `instance-pcbuilder` |
| :--- | :--- | :--- | :--- |
| **Classe Principal** | `BurgerApplication` | `PharmacyApplication` | `PcBuilderApplication` |
| **`spring.application.name`** | `orderly-burger-instance` | `orderly-pharmacy-instance` | `orderly-pcbuilder-instance` |
| **Porta HTTP (`server.port`)** | `8080` | `8081` | `8082` |
| **Database (`DB_NAME` padrão)** | `orderly_burger` | `orderly_pharma` | `orderly_pc` |
| **Redis (`spring.data.redis.database`)** | `0` | `1` | `2` |
| **Cookie JWT (`app.security.cookie.name`)** | `orderly_burger_token` | `orderly_pharma_token` | `orderly_pcbuilder_token` |
| **Marca (`app.brand.name`)** | `Orderly Burger` | `Orderly Pharma` | `Orderly Custom Rigs` |
| **Propriedades de Domínio (`application.properties`)** | `app.insights.forecast-weeks=8`<br>`app.insights.expiry-window-days=3` | `app.pharma.stock.treatment-margin-days=30`<br>`app.pharma.sales.production-loss-factor=0.05`<br>`app.pharma.pricing.*` / `app.pharma.capacity.*` | `app.pcbuilder.pricing.assembly-fee=250.00`<br>`app.pcbuilder.pricing.insurance-rate=0.015`<br>`app.pcbuilder.insights.*` / `app.pcbuilder.capacity.*` |

> **Autenticação via Cookie ou Header:** O `SecurityConfig` aceita autenticação tanto pelo cookie HTTP exclusivo da instância quanto pelo cabeçalho padrão `Authorization: Bearer <token>`.

---

## 3. Infraestrutura com Docker Compose

O arquivo `compose.yaml` na raiz do projeto provisiona toda a infraestrutura compartilhada pelas 3 instâncias:

1. **PostgreSQL (`porta 5432`):** Na criação inicial do volume, executa automaticamente `scripts/init-databases.sql`, criando os bancos `orderly_burger`, `orderly_pharma` e `orderly_pc`.
2. **Redis (`porta 6379`):** Armazenamento em memória para carrinhos de compras e cache, segregado por índice lógico (`0`, `1` e `2`).
3. **Grafana OTel-LGTM (`portas 3000, 4317, 4318`):** Contêiner unificado `grafana/otel-lgtm` contendo Coletor OpenTelemetry, **Loki** (logs), **Tempo** (traces), **Prometheus** (métricas) e **Grafana**.

### Subindo os Contêineres

Na raiz do repositório, inicie os serviços em *background* antes de rodar as aplicações:

```bash
docker compose up -d
```

> **Por que subir via `docker compose up -d` na raiz?**
> No `compose.yaml`, os serviços `postgres` e `redis` possuem a label `org.springframework.boot.ignore: "true"`. Isso impede que o *ServiceConnection* automático do Spring Boot sobrescreva as URLs de banco individuais (`orderly_burger`, `orderly_pharma`, `orderly_pc`) e os índices do Redis de cada instância com o banco padrão `mydatabase`. Além disso, ao executar submódulos via Maven (`-pl instances/...`), o diretório de trabalho muda para a pasta da instância, tornando o `docker compose up -d` prévio na raiz o fluxo mais confiável.

> **Nota sobre a Porta `3000` (Grafana vs. Frontend):**
> O painel web do Grafana é exposto em `http://localhost:3000` (login `admin` / `admin`). Caso você deseje rodar o `orderly-frontend` simultaneamente na máquina local, inicie o frontend em outra porta (ex.: `3001` e exporte `FRONTEND_BASE_URL=http://localhost:3001`) ou ajuste o mapeamento de porta do serviço `otel-lgtm` no `compose.yaml`.

---

## 4. Compilando e Executando as Instâncias

### Passo 1: Instalar o `orderly-framework` no Repositório Maven Local

Como as instâncias dependem do artefato `bti.pds:orderly-framework:0.0.1-SNAPSHOT`, compile e instale os módulos localmente a partir da raiz **(repita este comando sempre que modificar classes ou chaves dentro de `orderly-framework`)**:

```bash
./mvnw clean install -DskipTests
```

### Passo 2: Executar via Terminal (Maven)

Com os contêineres ativos e as variáveis do Cloudinary exportadas, inicie qualquer instância a partir da raiz do projeto (ou abra 3 terminais para rodar todas ao mesmo tempo):

```bash
# Instância 1 — Hamburgueria Delivery (porta 8080)
./mvnw spring-boot:run -pl instances/instance-burger

# Instância 2 — Farmácia de Manipulação (porta 8081)
./mvnw spring-boot:run -pl instances/instance-pharmacy

# Instância 3 — Montadora de PCs Customizados (porta 8082)
./mvnw spring-boot:run -pl instances/instance-pcbuilder
```

### Alternativa: Executar via IDE (IntelliJ IDEA, Eclipse, VS Code)

1. Importe o projeto raiz (`pom.xml`) como um projeto Maven existente.
2. Certifique-se de que as chaves `app.key` e `app.pub` já foram geradas em `orderly-framework/src/main/resources/env/` e que `docker compose up -d` está ativo.
3. Configure as variáveis `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY` e `CLOUDINARY_API_SECRET` (e opcionalmente `RESEND_API_KEY`) na *Run Configuration* da IDE.
4. Execute o método `main` de uma (ou mais) das classes principais:
   - `instances/instance-burger` $\rightarrow$ `bti.pds.dinner.BurgerApplication`
   - `instances/instance-pharmacy` $\rightarrow$ `bti.pds.dinner.PharmacyApplication`
   - `instances/instance-pcbuilder` $\rightarrow$ `bti.pds.dinner.PcBuilderApplication`

### Verificando o Status (Actuator & Observabilidade)

- **Healthcheck HTTP:**
  - Burger: `http://localhost:8080/actuator/health`
  - Pharmacy: `http://localhost:8081/actuator/health`
  - PC Builder: `http://localhost:8082/actuator/health`
- **Grafana (Logs, Traces e Métricas):** acesse `http://localhost:3000` (`admin` / `admin`). Para mais detalhes sobre correlação de logs e `@Observed`, consulte [`OBSERVABILIDADE.md`](OBSERVABILIDADE.md).

---

## 5. População de Dados (Migrations e Seeds de Demonstração)

### Carga Inicial Automática (Flyway)
No primeiro *startup* de cada instância, o Flyway executa automaticamente:
- As **migrations estruturais** do `orderly-framework` (`V1` a `V21`), incluindo a loja inicial e o usuário administrador padrão (`V14`);
- O **catálogo inicial de produtos, insumos e fichas técnicas** específico da instância (`V100__seed_burger_menu.sql`, `V100__seed_pharma_catalog.sql` + `V101`, `V100__seed_pcbuilder_catalog.sql` + `V101`).

### Carga Histórica de ~90 Dias para Insights e Relatórios
Para testar os algoritmos preditivos de `insights` e as agregações analíticas de `reports` com histórico realista de vendas, clientes e lotes em diferentes estágios de validade/*aging*, execute os scripts de seed após a instância ter subido ao menos uma vez (para que as tabelas do Flyway já existam):

```bash
# Seed histórico da Hamburgueria (banco orderly_burger)
./instances/instance-burger/scripts/seed-insights-demo.sh

# Seed histórico da Farmácia (banco orderly_pharma)
./instances/instance-pharmacy/scripts/seed-insights-demo.sh

# Seed histórico da Montadora de PCs (banco orderly_pc)
./instances/instance-pcbuilder/scripts/seed-insights-demo.sh
```

*(Caso prefira, você também pode executar manualmente o respectivo arquivo `seed-insights-demo.sql` localizado na pasta `scripts/` de cada instância diretamente no seu cliente PostgreSQL).*

### Credenciais do Usuário Administrador
Válidas nas 3 instâncias (tanto logo após as migrations do Flyway quanto após rodar o seed de demonstração):
- **E-mail:** `admin@orderly.com`
- **Senha:** `admin123`

---

## 6. Executando os Testes Automatizados

Os testes de integração das instâncias utilizam **Testcontainers**, que sobe contêineres descartáveis automaticamente durante a execução (exige o serviço do Docker em execução):

```bash
# Rodar todos os testes (Framework + 3 Instâncias)
./mvnw clean test

# Rodar apenas os testes unitários agnósticos do núcleo do framework
./mvnw test -pl orderly-framework

# Rodar os testes de uma instância específica compilando dependências necessárias (-am)
./mvnw test -pl instances/instance-burger -am
./mvnw test -pl instances/instance-pharmacy -am
./mvnw test -pl instances/instance-pcbuilder -am
```

---

## 7. Solução de Problemas Comuns (Troubleshooting)

- **`FATAL: database "orderly_burger" (ou "orderly_pharma" / "orderly_pc") does not exist`**
  - **Causa:** Você possuía um volume antigo do PostgreSQL criado na Fase 1 (antes da inclusão do script `scripts/init-databases.sql`, que o Postgres oficial só executa quando o diretório de dados é inicializado do zero).
  - **Solução:** Recrie os volumes do Docker Compose na raiz do projeto:
    ```bash
    docker compose down -v
    docker compose up -d
    ```
- **`Could not resolve placeholder 'cloudinary.cloud-name' in value "${cloudinary.cloud-name}"`**
  - **Causa:** As variáveis `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY` e `CLOUDINARY_API_SECRET` não foram exportadas no terminal atual ou na *Run Configuration* da IDE.
- **`Could not open ServletContext resource [/env/app.key]` ou falha no `JwtConfig`**
  - **Causa:** As chaves RSA não foram geradas em `orderly-framework/src/main/resources/env/` ou o módulo `orderly-framework` não foi reinstalado após gerá-las. Gere as chaves conforme a Seção 1 e rode `./mvnw clean install -DskipTests`.
- **Erro Maven `Could not find artifact bti.pds:orderly-framework:jar:0.0.1-SNAPSHOT` ao rodar `-pl instances/...`**
  - **Causa:** O comando `spring-boot:run -pl instances/<instancia>` busca o `.jar` do `orderly-framework` no repositório local `~/.m2`. Execute `./mvnw clean install -DskipTests` na raiz antes de subir a instância.
