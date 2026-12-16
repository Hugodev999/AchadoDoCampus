| Fatia | Estado na branch | Ação hoje |
| :--- | :--- | :--- |
| **F1 Base** | JWT validado, conta excluída rejeitada, perfis USUARIO e EQUIPE e seed de equipe | B1 concluído |
| **F2 Auth** | Funciona; sem e-mail de verificação nem recuperação de senha | Cortado (já estava) |
| **F3 Perdido, feed, busca** | Busca pública, detalhe no app, descrição de até 280 caracteres e comentários para perdidos em aberto | B0 e B4b concluídos |
| **F4 Achado e visão pública** | Registro pela equipe e detalhe público sem foto no app, com protocolo e fotos privadas na API | B1 e B3 concluídos para novos achados |
| **F5 Reivindicação** | Cadastro, consulta, análise e foto autorizada na API e no app | B2 e B3 concluídos |
| **F6 Confirmação e entrega** | App integrado à confirmação, negativa e entrega da API | B3 concluído |
| **F7 Perfil** | Editar, alterar senha, excluir conta e consultar reivindicações | Cartão de reivindicação concluído no B3 |
| **F8 Notificações** | Aprovação e recusa abrem o perfil na seção Minhas reivindicações | B3b concluído |
| **F9 Dashboard** | Taxa descreve encontrados ÷ perdidos e recentes usam a visão pública do período | B3b concluído |
| **F10 e F11** | Não iniciados | Cortados hoje |

## B0+B1 — API

- Configure `EQUIPE_EMAIL` e `EQUIPE_SENHA` juntos para inicializar a conta de equipe. O seed preserva a senha de uma conta que já é da equipe. Se o e-mail pertencer a uma conta comum, o seed substitui a senha antes de promovê-la. A alteração entra em vigor no JWT emitido no próximo login.
- Novos achados recebem `DISPONIVEL` e protocolo `AC-NNNN` de um contador atômico no MongoDB. O cadastro gera registro de auditoria no log `auditoria.itens`.
- As fotos novas de achados usam nomes UUID e ficam em um diretório separado, servido em `/uploads-privados/` apenas para EQUIPE. Fotos antigas em `/uploads/` continuam acessíveis a contas autenticadas que já tenham a URL UUID. A API pública omite essas URLs e exibe título e descrição genéricos para achados anteriores ao protocolo.
- O arquivo `docs/achados-do-campus-especificacao.md` não estava disponível no checkout. Foi seguido o escopo descrito na tarefa.
- `mvnw.cmd test` passou com 14 testes, incluindo 403 no cadastro por conta comum, filtro e serialização pública e validação da descrição. O teste HTTP usa repositórios simulados.

## B2 — API

- `POST /reivindicacoes` cadastra com declaração de propriedade obrigatória. As consultas usam `GET /reivindicacoes/minhas` e `GET /reivindicacoes` (equipe). As ações usam `POST /reivindicacoes/{id}/{acao}` com `aprovar`, `recusar`, `confirmar-propriedade`, `negar-propriedade` ou `entrega`.
- `APP_REIVINDICACOES_LIMITE` controla o total de reivindicações por par solicitante e item, incluindo pedidos encerrados. Padrão 3. Só achados disponíveis aceitam novas reivindicações.
- O MongoDB da API precisa aceitar transações (replica set ou cluster fragmentado). A reserva condicional, a aprovação e a notificação são gravadas juntas. Conflitos de concorrência retornam HTTP 409.
- `GET /reivindicacoes/{id}/foto?indice=0` entrega os bytes da foto à equipe ou ao solicitante com aprovação ou propriedade confirmada. A negativa cancela a reivindicação e libera o item, e a entrega conclui a reivindicação e resolve o item.
- Os testes com banco real são ativados por `REIVINDICACOES_TEST_MONGO_PORTA`, apontando para um `mongod` de teste isolado em loopback, com `--replSet achadosTeste` e diretório de dados novo.
- `mvnw.cmd test` passou com 19 testes, incluindo concorrência e reversão de transação no MongoDB 8.0 e bloqueio HTTP da foto para outro usuário.
- As seções 3.4, 4.5 e 5.3 da especificação continuam indisponíveis no checkout. O B2 seguiu as regras da tarefa.

## B3 — App Flutter

- A equipe acessa o formulário Registrar achado com características privadas e fotos. A opção Achei aparece apenas para o perfil EQUIPE do JWT.
- O detalhe público abre pelo feed, pela busca e pelos itens recentes. Usuários enviam a reivindicação com descrição, local, data aproximada e declaração de veracidade.
- O perfil reúne Minhas reivindicações e o acesso da equipe à fila de análise e entrega. Notificações de aprovação ou recusa abrem a lista pessoal.
- O cartão aprovado baixa a foto pelo endpoint autenticado do B2 e envia a confirmação ou a negativa para a API.
- Os cartões de estatísticas se ajustam à altura do conteúdo em telas estreitas, corrigindo o estouro identificado pelos testes do dashboard.
- `flutter analyze --no-pub --no-fatal-infos` passou sem erros ou avisos, com 17 apontamentos informativos. Os seis testes de `flutter test --no-pub` passaram.
- A seção 2.4 da especificação continua indisponível no checkout. O B3 seguiu a descrição da tarefa para T-07 e T-13.

## B3b — App Flutter e API

- O dashboard descreve a taxa como encontrados ÷ perdidos e remove as variações fixas. Os itens recentes vêm da visão pública de `GET /itens/estatisticas` para o período selecionado, e o app lê apenas identificador, tipo, título e local.
- A fila da equipe mantém a ação Registrar entrega para propriedade confirmada. A resposta do B2 atualiza o cartão e o retira da fila ao concluir a entrega. O app confirma o registro na tela.
- Notificações de aprovação e recusa abrem o perfil com Minhas reivindicações no topo.
- O teste HTTP de itens recentes verifica a ausência de fotos e características para os dois perfis.
- `flutter analyze --no-pub --no-fatal-infos` terminou sem erros ou avisos, com 17 apontamentos informativos. Passaram os 6 testes Flutter e os 19 testes da API, incluindo entrega no MongoDB 8.0.

## B4a — Demonstração e ED-01

- Ative `SPRING_PROFILES_ACTIVE=dev` e defina `DEMO_USUARIO_SENHA` e `DEMO_EQUIPE_SENHA` para criar as contas `aluno.demo@example.test` e `equipe.demo@example.test`. As senhas são necessárias na primeira criação ou no reset.
- O seed insere quatro categorias, cinco locais, seis perdidos, quatro achados com PNGs privados de 96 × 72 e uma reivindicação em análise. Identificadores fixos preservam os registros entre reinícios.
- `RESET_DEMO=true` recria os registros e as fotos do seed sem reiniciar o contador de protocolos. O reset é bloqueado se houver reivindicações fora do seed vinculadas aos itens de demonstração.
- ED-01 usa uma pilha no histórico de busca da sessão, uma árvore categoria → tipo na publicação, um HashMap na consulta do nome canônico de categoria na API e uma lista ordenada no feed.
- Passaram os 9 testes Flutter, incluindo pilha e árvore, e os 20 testes da API com MongoDB 8.0, incluindo reinício e reset do seed. `flutter analyze --no-pub --no-fatal-infos` terminou sem erros ou avisos, com 17 apontamentos informativos.
- Revalidação em 12/12/2026 no checkout `ffe115f`: o B4a original (`e953c8a`) passou nos 23 testes da API com MongoDB 8.0 temporário em loopback e nos 11 testes Flutter. A suíte confirmou que o reinício preserva as fotos e os protocolos e que o reset mantém os dados externos à demonstração. `flutter analyze --no-pub --no-fatal-infos` registrou 19 apontamentos informativos.

## B4b — Detalhe do perdido e comentários

- `GET` e `POST /itens/{id}/comentarios` exigem autenticação. Achados retornam 403, perdidos resolvidos retornam 409 e itens inexistentes retornam 404.
- Novos comentários ficam na coleção `comentarios`, vinculados ao item e ao autor do JWT. A leitura de um perdido em aberto inclui os comentários antigos que estavam no item. A exclusão de conta também remove os comentários vinculados ao autor e aos itens removidos.
- O detalhe do perdido fica acessível pelo feed, pela busca e pelos itens recentes. Mostra a foto disponível, título, descrição, local, autor, status e a área de comentários para itens em aberto.
- Passaram 23 testes da API com MongoDB 8.0 e 11 testes Flutter. A análise Flutter terminou sem erros ou avisos, com 19 apontamentos informativos.

## B5a — Achado público e formulário de reivindicação

- O feed de encontrados e o detalhe mostram o aviso de sigilo. O detalhe exibe protocolo, situação, dados aproximados e orientação, com a ação de reivindicar fixa para achados disponíveis.
- O formulário abre em uma tela própria e mantém a validação e o envio pela API existente. Os 11 testes Flutter passaram.

## B5b — Tenho informações e correspondência

- O detalhe de perdido reúne dados da publicação e comentários. “Tenho informações” abre o compositor fixo e continua enviando pelo endpoint de comentários.
- `GET /itens/{id}/correspondencias` sugere um achado disponível da mesma categoria, priorizando o mesmo local. A janela de sete dias para cada lado usa a data de publicação e pode ser ajustada em `app.correspondencias.janela-dias`. A resposta usa apenas identificador, local público e indicação de mesmo local.
- Os dois testes do detalhe Flutter e 17 testes da API passaram. Sete testes da API exigiam o replica set de teste e foram pulados nessa execução.

## B5c — Perfil, meus itens e salvos

- O perfil tem visão geral das publicações, abas Meus itens e Itens salvos, acesso ao dashboard e edição separada. A reivindicação aprovada exibe protocolo, foto autorizada e ações de confirmação.
- A API consulta publicações próprias pelo usuário autenticado, persiste salvos por conta e permite que o autor marque um perdido como resolvido. Achados seguem o fluxo de entrega da equipe e a visão pública continua a omitir dados privados.
- Passaram os 8 testes Flutter de navegação e os 26 testes da API com MongoDB 8.0, incluindo isolamento de salvos e permissão para resolver um perdido.

## B5d — Respostas em comentários

- Os comentários de perdidos em aberto aceitam respostas de um nível e mostram o total em conversas expansíveis. O compositor acompanha o teclado.
- O `POST /itens/{id}/comentarios` aceita `respostaA` opcional. A API valida que o comentário principal pertence ao mesmo item. Comentários legados continuam visíveis.

## B5e — Disponibilidade da reivindicação e validação final

- O feed e o detalhe oferecem reivindicação para achados com status `DISPONIVEL`. Achados anteriores ao protocolo continuam consultáveis pela visão pública.
- Passaram os 15 testes Flutter e os 27 testes da API com MongoDB 8.0. A análise Flutter terminou sem erros ou avisos, com 20 apontamentos informativos.

## Apresentação final (15/12/2026)

- [Seis slides e notas](https://chatgpt.com/space/page_572c3d95d3408191aaa946b97360f0c2) conferidos com o app e a API em `16ead9d`. Incluem sugestão de achado, comentários, perfil e fluxo de reserva e entrega.
- O cadastro valida formato e unicidade do e-mail, sem restringir o domínio. O painel calcula a razão entre registros de achados e de perdidos, não a proporção de devoluções.
