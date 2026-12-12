| Fatia | Estado na branch | Ação hoje |
| :--- | :--- | :--- |
| **F1 Base** | JWT validado, conta excluída rejeitada, perfis USUARIO e EQUIPE e seed de equipe | B1 concluído |
| **F2 Auth** | Funciona; sem e-mail de verificação nem recuperação de senha | Cortado (já estava) |
| **F3 Perdido, feed, busca** | API com detalhe, busca por dados públicos e descrição limitada a 280 caracteres | B0 aplicado ao escopo da API |
| **F4 Achado e visão pública** | Cadastro e detalhe completo exclusivos da equipe, com protocolo e fotos privadas | B1 concluído para novos achados |
| **F5 Reivindicação** | Cadastro, consulta, análise e foto autorizada na API | B2 concluído na API |
| **F6 Confirmação e entrega** | Confirmação, negativa com liberação do item e registro de entrega na API | Integrar fluxo do app em B3 |
| **F7 Perfil** | Feito (editar, senha, excluir); faltam contadores, abas e cartões | Só o cartão de reivindicação (B3) |
| **F8 Notificações** | Inclui aprovação e recusa de reivindicação | B2 concluído na API |
| **F9 Dashboard** | API inclui os cinco itens mais recentes do período na visão pública | Ajustar a taxa e os percentuais |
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
