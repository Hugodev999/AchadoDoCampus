# Plano enxuto de evolução do Achados do Campus

Atualizado conforme a análise da branch `backend` e a especificação funcional.

## 1. Completar o que já está implementado

- **Login e cadastro (T-01, T-02).** Validar domínio institucional e aceite de termos, confirmar e-mail antes do login e implementar recuperação de senha. Manter hash BCrypt, JWT e prevenção de e-mail duplicado.
- **Publicação (T-08).** Separar o fluxo de item perdido do registro de achado da Central. Adicionar data da perda e limite de 280 caracteres. Carregar locais e categorias do catálogo administrável.
- **Feed e busca (T-04, T-09).** Manter integração com API. Adicionar detalhes, filtros de categoria e local, histórico de busca persistente e estados de interação ligados aos fluxos de comentários, salvos e reivindicações.
- **Dashboard (T-12).** Manter estatísticas reais e filtro por período. Definir e calcular a taxa de recuperação com dados de resolução. Remover percentuais fixos e itens individuais do painel agregado.
- **Notificações (T-10).** Manter listagem e marcação como lida. Adicionar navegação ao conteúdo relacionado e eventos de correspondência, comentários, reivindicações e prazos. Push fica condicionado à decisão de infraestrutura.
- **Perfil e conta (T-13, T-14).** Manter edição, troca de senha e foto e exclusão. Adicionar visão de itens próprios, salvos, correspondências e reivindicações. A exclusão atual remove itens do usuário. Confirmar essa política para comentários associados.

## 2. Implantar funções ainda ausentes

- **Catálogo e administração (T-22, T-23).** Implementar perfis `USUARIO`, `EQUIPE` e `ADMIN`, gestão de contas, locais e categorias, com autorização por função na API.
- **Detalhes e gestão de itens (T-05, T-06, T-15).** Detalhes para perdido e encontrado, edição e resolução pelo autor, comentários e respostas em perdidos, salvos persistentes e denúncia. A resposta pública de achados deve omitir dados identificadores.
- **Fluxo da Central (T-07, T-17 a T-20).** Cadastro restrito à equipe, protocolo único, foto e características privadas, reivindicação com limites, análise e pedido de informação, aprovação, confirmação de propriedade e registro presencial de entrega. Incluir reserva concorrente e prazos de retirada.
- **Correspondências e alertas (T-11, RF-08).** Cruzar perdidos e encontrados nos dois sentidos por categoria, local e período. Permitir alertas configuráveis e notificar possíveis correspondências.
- **Expiração e moderação (T-16, T-21).** Avisar e expirar itens perdidos sem renovação. Criar fila de denúncias, ações administrativas e auditoria.
- **Painel gerencial (T-24).** Reusar métricas agregadas do campus e acrescentar reivindicações em análise, com acesso restrito à equipe e administração.

## 3. Ordem sugerida

1. Definir domínio institucional, prazos, limites antiabuso, fórmula da taxa de recuperação e política de exclusão. Criar perfis e catálogo.
2. Concluir autenticação, publicação de perdidos, detalhes, busca, feed e perfil. Rever permissões e privacidade das imagens e registros existentes.
3. Implementar o fluxo da Central e reivindicações. Depois integrar correspondências, notificações e rotinas de prazo.
4. Concluir moderação, auditoria e painel gerencial. Validar os fluxos integrados com Flutter, API e MongoDB.

## Pendências de decisão

Domínio institucional, política de senha, prazo de expiração e retirada, limites de reivindicação e anti-spam, janela de correspondência, quantidade de buscas guardadas, destino de itens sem dono, conteúdo preservado após exclusão e acesso interno de equipe e administração.
