# AGENTS.md — Achados do Campus

## Projeto
App Flutter (app/) + API Spring Boot com MongoDB (api/).
Especificação: docs/achados-do-campus-especificacao.md
Plano: docs/PLANO-ACHADOS-DO-CAMPUS.md | Progresso: docs/PROGRESSO.md

## Como trabalhar
- Trabalhe somente na branch backend
- Leia docs/PROGRESSO.md primeiro; leia só as seções da especificação citadas na tarefa.
- Uma tarefa = uma fatia. Sem refatoração fora do escopo; anote achados em PROGRESSO.md.
- Para cada tarefa concluida de um commit ao final(padrao: Conventional Commits)
- Ao terminar: rode os testes(caso existam), atualize PROGRESSO.md e responda com resumo de até 10 linhas.
- Nunca leia nem grave segredos (.env, chaves). Configuração por variáveis de ambiente.
- Valores pendentes (prazos, limites) ficam em configuração com os padrões de PROGRESSO.md.

## Regras que não podem quebrar
- API pública de itens encontrados nunca devolve foto nem características (RN-11).
- Só EQUIPE cadastra achados, aprova/recusa reivindicações e registra entregas (RN-12). Autorização no servidor.
- Aprovação de reivindicação é atômica; nunca dois aprovados para o mesmo item (RN-14).
- Ações da equipe geram auditoria (RNF-17).
- Regras de negócio ficam na API; o app só valida usabilidade.

## Comandos (ajuste ao projeto)
- API: ./mvnw test   |   App: flutter analyze && flutter test

## Estilo
- API: controller → service → repository; DTOs separados das entidades; Bean Validation.
- App: MVVM (View, ViewModel com ChangeNotifier, Repository, Service).