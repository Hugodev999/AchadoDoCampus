<div align="center">

# 🎓🔍 Achados do Campus

**Conectando quem perdeu com quem encontrou.**

Aplicativo mobile de achados e perdidos para a comunidade da **UnDF** (Universidade do Distrito Federal), com cara de rede social: publique, busque, comente e acompanhe a recuperação dos itens.

![Flutter](https://img.shields.io/badge/Flutter-Dart_3-02569B?logo=flutter&logoColor=white)
![Spring Boot](https://img.shields.io/badge/Spring_Boot-4.2-6DB33F?logo=springboot&logoColor=white)
![Java](https://img.shields.io/badge/Java-21-ED8B00?logo=openjdk&logoColor=white)
![MongoDB](https://img.shields.io/badge/MongoDB-Atlas-47A248?logo=mongodb&logoColor=white)
![JWT](https://img.shields.io/badge/Auth-JWT-000000?logo=jsonwebtokens&logoColor=white)

</div>

---

## 📖 Sobre

Hoje, quem perde algo no campus costuma perguntar em grupos de mensagens se alguém encontrou. O **Achados do Campus** moderniza esse processo: alunos e funcionários cadastram itens **perdidos** ou **encontrados**, buscam o que procuram e acompanham, em um painel, onde e o que mais se perde no campus.

Projeto acadêmico desenvolvido em grupo na UnDF.

## ✨ Funcionalidades

### ✅ Já funciona

- **Cadastro e login** com senha criptografada (BCrypt) e autenticação por token JWT
- **Feed** com abas *Perdidos* e *Encontrados*, do mais recente para o mais antigo
- **Publicar item** (tipo, título, descrição, local e categoria)
- **Busca** por texto (ignora acentos e maiúsculas) com filtro Perdidos/Encontrados
- **Dashboard** com total de perdidos, encontrados, taxa de recuperação, distribuição por categoria e locais do campus, filtrável por **7, 30 ou 90 dias**

### 🚧 Próximos passos

- [ ] Foto do item (JPG/PNG até 10 MB)
- [ ] Comentários e respostas
- [ ] Marcar como resolvido com confirmação do achador e do dono
- [ ] "Reclamar" item, com validação por um detalhe oculto
- [ ] Cadastro restrito ao e-mail institucional, com verificação por link
- [ ] Perfil do usuário, posts salvos e compartilhamento
- [ ] Alertas e notificações de possível *match*
- [ ] Painel de administração e denúncias
- [ ] Termos de uso e LGPD

## 📱 Telas

| Tela | O que faz |
| --- | --- |
| **Login / Cadastro** | Entrar ou criar conta |
| **Início** | Feed de itens perdidos e encontrados |
| **Cadastrar item** | Publicar um item perdido ou encontrado |
| **Buscar** | Pesquisar por texto, filtrar e ver itens recentes |
| **Dashboard** | Indicadores do campus por período |

<!-- Dica: coloque prints do app em docs/screenshots/ e exiba aqui, por exemplo:
<p align="center">
  <img src="docs/screenshots/login.png" width="200" />
  <img src="docs/screenshots/feed.png" width="200" />
  <img src="docs/screenshots/dashboard.png" width="200" />
</p>
-->

## 🧰 Tecnologias

| Camada | Tecnologia |
| --- | --- |
| App | Flutter / Dart, pacote `http` |
| API | Java 21, Spring Boot 4.2, Spring Security (JWT/HS256), Bean Validation |
| Banco de dados | MongoDB (Atlas) |
| Build | Maven Wrapper (`mvnw`) |
| Design | Figma |

## 🏗️ Arquitetura

O app nunca acessa o banco diretamente: toda comunicação passa pela API REST.

```mermaid
flowchart LR
    A["📱 App Flutter"] -- "HTTP + JSON<br/>Bearer JWT" --> B["⚙️ API Spring Boot"]
    B --> C[("🍃 MongoDB Atlas")]
```

## 📂 Estrutura do repositório

```text
AchadoDoCampus/
├── backend/                              # API REST (Spring Boot)
│   ├── pom.xml
│   └── src/
│       ├── main/java/undf/achados_api/
│       │   ├── config/                   # Segurança, JWT e CORS
│       │   ├── controller/               # Rotas /auth e /itens
│       │   ├── model/                    # Item, Usuario, Comentario, Tipo, Status
│       │   └── repository/               # Acesso ao MongoDB
│       ├── main/resources/application.properties
│       └── test/                         # Testes automatizados
└── AchadoDoCampus-master/achadodocampus/ # App Flutter
    ├── lib/
    │   ├── main.dart
    │   ├── api_service.dart              # Comunicação com a API
    │   ├── auth_page.dart                # Login e cadastro
    │   ├── home_page.dart                # Navegação, dashboard e publicar item
    │   ├── home_feed_page.dart           # Feed
    │   └── search_page.dart              # Busca
    ├── test/
    └── pubspec.yaml
```

## 🚀 Como rodar

### Pré-requisitos

- [JDK 21](https://adoptium.net/)
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (com Dart 3) e um emulador Android ou o Chrome
- Um banco MongoDB: cluster gratuito no [MongoDB Atlas](https://www.mongodb.com/atlas) ou um Mongo local

### 1. Clonar

```bash
git clone https://github.com/Hugodev999/AchadoDoCampus.git
cd AchadoDoCampus
```

### 2. Backend

A API lê duas variáveis de ambiente (os segredos **não** ficam no repositório):

| Variável | Descrição |
| --- | --- |
| `MONGODB_URI` | String de conexão do MongoDB (o banco usado é `achados`) |
| `JWT_SECRET` | Chave para assinar os tokens, com **pelo menos 32 caracteres** |

**Linux / macOS**

```bash
cd backend
export MONGODB_URI="mongodb+srv://USUARIO:SENHA@cluster.mongodb.net/?retryWrites=true&w=majority"
export JWT_SECRET="troque-por-uma-chave-longa-e-aleatoria-123456"
./mvnw spring-boot:run
```

**Windows (PowerShell)**

```powershell
cd backend
$env:MONGODB_URI = "mongodb+srv://USUARIO:SENHA@cluster.mongodb.net/?retryWrites=true&w=majority"
$env:JWT_SECRET  = "troque-por-uma-chave-longa-e-aleatoria-123456"
.\mvnw.cmd spring-boot:run
```

A API sobe em `http://localhost:8080`.

### 3. App Flutter

```bash
cd AchadoDoCampus-master/achadodocampus
flutter pub get
flutter run                 # emulador Android (usa http://10.0.2.2:8080)
flutter run -d chrome       # web (usa http://localhost:8080)
```

> 📌 Em **celular físico**, troque o endereço em `baseUrl`, no arquivo `lib/api_service.dart`, pelo IP da sua máquina na rede local (por exemplo `http://192.168.0.10:8080`).

### 4. Testes

```bash
# Backend (precisa das variáveis MONGODB_URI e JWT_SECRET definidas)
cd backend && ./mvnw test

# App
cd AchadoDoCampus-master/achadodocampus && flutter test
```

## 🔌 API

Todas as rotas, exceto `/auth/**`, exigem o cabeçalho `Authorization: Bearer <token>`. O token vale 7 dias.

| Método | Rota | Descrição |
| --- | --- | --- |
| `POST` | `/auth/registro` | Cria a conta e já devolve o token |
| `POST` | `/auth/login` | Autentica e devolve o token |
| `GET` | `/itens` | Lista itens (mais recentes primeiro). Filtros: `tipo=PERDIDO\|ENCONTRADO` e `busca=texto` |
| `GET` | `/itens/estatisticas` | Indicadores do dashboard. Parâmetro `periodo=7d\|30d\|90d` (padrão `30d`) |
| `POST` | `/itens` | Publica um item |

**Exemplos**

```bash
# Criar conta
curl -X POST http://localhost:8080/auth/registro \
  -H "Content-Type: application/json" \
  -d '{"nome":"Ana Souza","email":"ana@email.com","senha":"123456"}'

# Publicar um item
curl -X POST http://localhost:8080/itens \
  -H "Authorization: Bearer SEU_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"tipo":"PERDIDO","titulo":"Mochila preta","descricao":"Adesivo de gatinho na alça","local":"Biblioteca","categoria":"Outros"}'

# Buscar
curl -H "Authorization: Bearer SEU_TOKEN" "http://localhost:8080/itens?tipo=PERDIDO&busca=mochila"

# Estatísticas dos últimos 7 dias
curl -H "Authorization: Bearer SEU_TOKEN" "http://localhost:8080/itens/estatisticas?periodo=7d"
```

**Códigos de resposta comuns:** `201` criado · `400` dados inválidos · `401` não autenticado ou credenciais erradas · `409` e-mail já cadastrado.

## 👥 Equipe

| Integrante | Responsabilidade |
| --- | --- |
| **Hugo Coelho** | Prototipação e implementação visual das telas |
| **João Pedro Dias** | Prototipação e implementação visual das telas |
| **Lucas Barbosa** | Regras de negócio, arquitetura e APIs |
| **Daniel Lucas** | Modelagem de dados e otimização de consultas |

## 🔒 Segurança

- Senhas guardadas com hash BCrypt; a API é *stateless* e usa token JWT.
- Nunca faça commit de `MONGODB_URI`, `JWT_SECRET` ou outros segredos. Use sempre variáveis de ambiente.
- O CORS está liberado apenas para `localhost`. Ao publicar a API, configure as origens permitidas e use HTTPS.

## 📄 Licença

Projeto acadêmico da UnDF, sem licença definida até o momento.
