package undf.achados_api.controller;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.doAnswer;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.concurrent.CyclicBarrier;
import java.util.concurrent.Executors;
import java.util.concurrent.TimeUnit;

import com.mongodb.MongoCommandException;
import com.mongodb.client.MongoClients;
import jakarta.servlet.ServletException;
import org.bson.Document;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.data.mongodb.core.MongoTemplate;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.context.bean.override.mockito.MockitoSpyBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;

import undf.achados_api.model.Item;
import undf.achados_api.model.Notificacao;
import undf.achados_api.model.Reivindicacao;
import undf.achados_api.model.Status;
import undf.achados_api.model.StatusReivindicacao;
import undf.achados_api.model.Tipo;
import undf.achados_api.model.TipoNotificacao;
import undf.achados_api.notification.NotificacaoService;
import undf.achados_api.repository.ReivindicacaoRepository;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
@EnabledIfEnvironmentVariable(named = "REIVINDICACOES_TEST_MONGO_PORTA", matches = "[0-9]+")
class ReivindicacaoMongoTest {

    @Autowired MockMvc mvc;
    @Autowired MongoTemplate mongo;
    @MockitoBean JwtDecoder decoder;
    @MockitoSpyBean ReivindicacaoRepository reivindicacoes;
    @MockitoSpyBean NotificacaoService notificacoes;

    @DynamicPropertySource
    static void configurarMongo(DynamicPropertyRegistry registro) throws InterruptedException {
        String endereco = "127.0.0.1:" + System.getenv("REIVINDICACOES_TEST_MONGO_PORTA");
        try (var client = MongoClients.create("mongodb://" + endereco + "/?directConnection=true")) {
            var admin = client.getDatabase("admin");
            try {
                admin.runCommand(new Document("replSetInitiate", new Document("_id", "achadosTeste")
                        .append("members", List.of(new Document("_id", 0).append("host", endereco)))));
            } catch (MongoCommandException erro) {
                if (erro.getErrorCode() != 23) {
                    throw erro;
                }
            }
            long prazo = System.nanoTime() + TimeUnit.SECONDS.toNanos(20);
            boolean primaria = false;
            while (!primaria && System.nanoTime() < prazo) {
                primaria = admin.runCommand(new Document("hello", 1)).getBoolean("isWritablePrimary", false);
                if (!primaria) {
                    Thread.sleep(100);
                }
            }
            assertTrue(primaria, "O Mongo de teste precisa eleger um primário.");
        }
        registro.add("spring.mongodb.uri", () -> "mongodb://" + endereco + "/reivindicacoes_teste"
                + "?replicaSet=achadosTeste&serverSelectionTimeoutMS=5000");
    }

    @Test
    void aprovacoesSimultaneasReservamUmaVezENotificamApenasAVencedora() throws Exception {
        String itemId = "item-disputado";
        mongo.insert(achado(itemId));
        mongo.insert(pendente("r1", itemId, "u1"));
        mongo.insert(pendente("r2", itemId, "u2"));
        token("equipe", "EQUIPE");
        token("u1", "USUARIO");
        token("u2", "USUARIO");

        CyclicBarrier prontas = new CyclicBarrier(2);
        doAnswer(chamada -> {
            prontas.await(10, TimeUnit.SECONDS);
            return chamada.callRealMethod();
        }).when(reivindicacoes).alterarStatusItem(itemId, Status.DISPONIVEL, Status.RESERVADO);

        try (var executor = Executors.newFixedThreadPool(2)) {
            var primeira = executor.submit(() -> aprovar("r1"));
            var segunda = executor.submit(() -> aprovar("r2"));
            List<Integer> respostas = List.of(primeira.get(15, TimeUnit.SECONDS), segunda.get(15, TimeUnit.SECONDS));
            assertTrue(respostas.containsAll(List.of(200, 409)), respostas.toString());
        }

        assertEquals(Status.RESERVADO, mongo.findById(itemId, Item.class).status());
        List<Reivindicacao> candidatas = List.of(mongo.findById("r1", Reivindicacao.class),
                mongo.findById("r2", Reivindicacao.class));
        Reivindicacao aprovada = candidatas.stream().filter(r -> r.status() == StatusReivindicacao.APROVADA)
                .findFirst().orElseThrow();
        Reivindicacao pendente = candidatas.stream().filter(r -> r.status() == StatusReivindicacao.EM_ANALISE)
                .findFirst().orElseThrow();
        List<Notificacao> avisos = mongo.findAll(Notificacao.class).stream()
                .filter(aviso -> itemId.equals(aviso.itemId())).toList();
        assertEquals(1, avisos.size());
        assertEquals(aprovada.solicitanteId(), avisos.getFirst().usuarioId());
        assertEquals(TipoNotificacao.REIVINDICACAO_APROVADA, avisos.getFirst().tipo());

        mvc.perform(post("/reivindicacoes/{id}/negar-propriedade", aprovada.id())
                .header(HttpHeaders.AUTHORIZATION, "Bearer " + aprovada.solicitanteId()))
                .andExpect(status().isOk()).andExpect(jsonPath("$.status").value("CANCELADA"));
        assertEquals(Status.DISPONIVEL, mongo.findById(itemId, Item.class).status());

        mvc.perform(post("/reivindicacoes/{id}/recusar", pendente.id())
                .header(HttpHeaders.AUTHORIZATION, "Bearer equipe")
                .contentType(MediaType.APPLICATION_JSON).content("{\"justificativa\":\"Descrição insuficiente\"}"))
                .andExpect(status().isOk()).andExpect(jsonPath("$.justificativaRecusa").value("Descrição insuficiente"));
        assertEquals(1, mongo.findAll(Notificacao.class).stream().filter(aviso -> itemId.equals(aviso.itemId())
                && aviso.tipo() == TipoNotificacao.REIVINDICACAO_RECUSADA
                && pendente.solicitanteId().equals(aviso.usuarioId())).count());
    }

    @Test
    void limiteEPorSolicitanteNoItemEEquipeNaoAnalisaPedidoProprio() throws Exception {
        String itemId = "item-limite";
        mongo.insert(achado(itemId));
        token("comum", "USUARIO");
        token("outra", "USUARIO");
        token("equipe", "EQUIPE");
        String pedido = """
                {"itemId":"item-limite","descricao":"Mochila","local":"Biblioteca",
                 "data":"2026-12-11","declaracao":true}
                """;
        for (int tentativa = 0; tentativa < 3; tentativa++) {
            criar("comum", pedido).andExpect(status().isCreated());
        }
        criar("comum", pedido).andExpect(status().isConflict());
        criar("outra", pedido).andExpect(status().isCreated());
        criar("equipe", pedido).andExpect(status().isForbidden());
        assertEquals(3, reivindicacoes.contarDoSolicitanteNoItem("comum", itemId));

        mongo.insert(pendente("r-propria", itemId, "equipe"));
        assertEquals(403, aprovar("r-propria"));
        assertEquals(Status.DISPONIVEL, mongo.findById(itemId, Item.class).status());
    }

    @Test
    void falhaNaAprovacaoDesfazReservaEStatusEAEntregaExigeConfirmacao() throws Exception {
        String itemId = "item-entrega";
        String pedidoId = "pedido-entrega";
        mongo.insert(achado(itemId));
        mongo.insert(pendente(pedidoId, itemId, "solicitante"));
        token("equipe", "EQUIPE");
        token("solicitante", "USUARIO");
        doThrow(new IllegalStateException("Falha de notificação simulada")).doCallRealMethod()
                .when(notificacoes).avisarAnalise(any(), any());

        assertThrows(ServletException.class, () -> aprovar(pedidoId));
        assertEquals(Status.DISPONIVEL, mongo.findById(itemId, Item.class).status());
        assertEquals(StatusReivindicacao.EM_ANALISE, mongo.findById(pedidoId, Reivindicacao.class).status());

        assertEquals(200, aprovar(pedidoId));
        mvc.perform(post("/reivindicacoes/{id}/entrega", pedidoId)
                .header(HttpHeaders.AUTHORIZATION, "Bearer equipe")).andExpect(status().isConflict());
        mvc.perform(post("/reivindicacoes/{id}/confirmar-propriedade", pedidoId)
                .header(HttpHeaders.AUTHORIZATION, "Bearer solicitante"))
                .andExpect(status().isOk()).andExpect(jsonPath("$.status").value("PROPRIEDADE_CONFIRMADA"));
        mvc.perform(post("/reivindicacoes/{id}/entrega", pedidoId)
                .header(HttpHeaders.AUTHORIZATION, "Bearer solicitante")).andExpect(status().isForbidden());
        mvc.perform(post("/reivindicacoes/{id}/entrega", pedidoId)
                .header(HttpHeaders.AUTHORIZATION, "Bearer equipe"))
                .andExpect(status().isOk()).andExpect(jsonPath("$.status").value("CONCLUIDA"));
        assertEquals(Status.RESOLVIDO, mongo.findById(itemId, Item.class).status());
    }

    private ResultActions criar(String usuario, String pedido) throws Exception {
        return mvc.perform(post("/reivindicacoes").header(HttpHeaders.AUTHORIZATION, "Bearer " + usuario)
                .contentType(MediaType.APPLICATION_JSON).content(pedido));
    }

    private int aprovar(String id) throws Exception {
        return mvc.perform(post("/reivindicacoes/{id}/aprovar", id)
                .header(HttpHeaders.AUTHORIZATION, "Bearer equipe")).andReturn().getResponse().getStatus();
    }

    private void token(String id, String perfil) {
        when(decoder.decode(id)).thenReturn(Jwt.withTokenValue(id).header("alg", "HS256")
                .subject(id).claim("perfil", perfil).build());
    }

    private Item achado(String id) {
        return new Item(id, "equipe", "Equipe", Tipo.ENCONTRADO, "Mochila", "", "Biblioteca", "Outros",
                Status.DISPONIVEL, Instant.now(), List.of(), List.of(), "AC-0001", null, null, null, null);
    }

    private Reivindicacao pendente(String id, String itemId, String solicitante) {
        Instant agora = Instant.now();
        return new Reivindicacao(id, itemId, solicitante, "Descrição", "Biblioteca", LocalDate.now(), true,
                StatusReivindicacao.EM_ANALISE, null, agora, agora, null, null, null, null);
    }
}
