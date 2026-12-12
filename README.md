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
- **Publicar item** (tipo, título, descrição, local, categoria e até 5 fotos JPG/PNG de 10 MB cada, com pré-visualização e remoção)
- **Busca** por texto (ignora acentos e maiúsculas) com filtro Perdidos/Encontrados
- **Dashboard** com total de perdidos, encontrados, taxa de recuperação, distribuição por categoria e locais do campus, filtrável por **7, 30 ou 90 dias**
- **Notificações** por usuário para novos itens publicados, com contador de não lidas, filtro e ações para marcar uma ou todas como lidas
- **Fotos dos itens** com upload autenticado, até 5 imagens JPG/PNG por publicação (10 MB por foto)
- **Perfil da conta** com foto de perfil, edição de nome/e-mail, troca de senha e exclusão autenticada da conta

### 🚧 Próximos passos

- [ ] Comentários e respostas (a geração de notificações de comentários depende da implementação dessa funcionalidade)
- [ ] Marcar como resolvido com confirmação do achador e do dono
- [ ] "Reclamar" item, com validação por um detalhe oculto
- [ ] Cadastro restrito ao e-mail institucional, com verificação por link
- [ ] Posts salvos e compartilhamento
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
| **Notificações** | Ver novidades, filtrar não lidas e marcar como lidas |
| **Dashboard** | Indicadores do campus por período |
| **Meu perfil** | Alterar foto, nome, e-mail e senha; sair ou excluir a conta |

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
| App | Flutter / Dart, pacotes `http` e `image_picker` |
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
│       │   ├── controller/               # Rotas /auth, /itens, /notificacoes e /usuarios
│       │   ├── model/                    # Item, Usuario, Notificacao e enums
│       │   ├── notification/             # Geração de notificações de novos itens
│       │   └── repository/               # Acesso ao MongoDB
│       ├── main/resources/application.properties
│       └── test/                         # Testes automatizados
└── AchadoDoCampus-master/achadodocampus/ # App Flutter
    ├── lib/
    │   ├── main.dart
    │   ├── api_service.dart              # Comunicação com a API
    │   ├── notifications_page.dart       # Central de notificações
    │   ├── profile_page.dart             # Perfil e configurações da conta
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

A API lê variáveis de ambiente (os segredos **não** ficam no repositório). As imagens são armazenadas no diretório `uploads` por padrão; configure `UPLOAD_DIR` para apontar para um volume persistente em implantação:

| Variável | Descrição |
| --- | --- |
| `MONGODB_URI` | String de conexão do MongoDB (o banco usado é `achados`) |
| `JWT_SECRET` | Chave para assinar os tokens, com **pelo menos 32 caracteres** |
| `UPLOAD_DIR` | Diretório persistente para imagens (opcional; padrão: `uploads`) |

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
| `POST` | `/itens` | Publica um item sem imagens e notifica os demais usuários cadastrados |
| `POST` | `/itens/com-imagens` | Publica item com até 5 arquivos JPG/PNG (10 MB cada), via `multipart/form-data` |
| `GET` | `/notificacoes` | Lista as notificações do usuário autenticado |
| `GET` | `/notificacoes/nao-lidas/contagem` | Retorna `{ "naoLidas": 2 }` para o usuário autenticado |
| `PATCH` | `/notificacoes/{id}/lida` | Marca uma notificação própria como lida |
| `PATCH` | `/notificacoes/lidas` | Marca todas as notificações próprias como lidas (204) |
| `GET` | `/usuarios/me` | Consulta o perfil da conta autenticada |
| `PATCH` | `/usuarios/me` | Atualiza nome/e-mail; exige a senha atual |
| `PATCH` | `/usuarios/me/senha` | Altera a senha mediante confirmação da senha atual |
| `POST` | `/usuarios/me/foto` | Atualiza foto do perfil (JPG/PNG de até 10 MB), via `multipart/form-data` no campo `foto` |
| `DELETE` | `/usuarios/me` | Exclui a conta mediante senha; remove itens, fotos e notificações ligadas a esses itens |

As imagens de itens **perdidos** são visíveis aos usuários autenticados. As imagens de itens **encontrados** são retornadas somente ao autor da publicação, preservando a conferência da propriedade do objeto.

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

# Publicar um item com fotos (é possível repetir o campo imagens)
curl -X POST http://localhost:8080/itens/com-imagens \
  -H "Authorization: Bearer SEU_TOKEN" \
  -F tipo=PERDIDO \
  -F titulo="Mochila preta" \
  -F descricao="Adesivo de gatinho na alça" \
  -F local=Biblioteca \
  -F categoria=Outros \
  -F imagens=@/caminho/mochila.jpg \
  -F imagens=@/caminho/detalhe.png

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
