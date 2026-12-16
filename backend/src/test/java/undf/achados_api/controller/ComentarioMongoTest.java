package undf.achados_api.controller;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Instant;
import java.util.List;

import org.junit.jupiter.api.BeforeEach;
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
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;

import undf.achados_api.model.Item;
import undf.achados_api.model.Item.ComentarioLegado;
import undf.achados_api.model.Perfil;
import undf.achados_api.model.Status;
import undf.achados_api.model.Tipo;
import undf.achados_api.model.Usuario;
import undf.achados_api.repository.ComentarioRepository;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
@EnabledIfEnvironmentVariable(named = "REIVINDICACOES_TEST_MONGO_PORTA", matches = "[0-9]+")
class ComentarioMongoTest {

    private static final String BASE = "/itens/{id}/comentarios";
    private static final String AUTORIZACAO = "Bearer usuario-comentarios";
    private static final String AUTOR_ID = "autor-comentarios";

    @Autowired MockMvc mvc;
    @Autowired MongoTemplate mongo;
    @Autowired ComentarioRepository comentarios;
    @MockitoBean JwtDecoder decoder;

    @DynamicPropertySource
    static void configurarMongo(DynamicPropertyRegistry registro) throws InterruptedException {
        ReivindicacaoMongoTest.configurarMongo(registro);
    }

    @BeforeEach
    void prepararAutor() {
        when(decoder.decode("usuario-comentarios")).thenReturn(Jwt.withTokenValue("usuario-comentarios")
                .header("alg", "HS256").subject(AUTOR_ID).claim("perfil", "USUARIO").build());
        mongo.save(new Usuario(AUTOR_ID, "Ana", "comentarios@example.test", "hash-de-teste", Instant.now(),
                null, Perfil.USUARIO));
    }

    @Test
    void publicaComentarioNaColecaoEListaComOsAnterioresDoMesmoItem() throws Exception {
        Item item = registrar("perdido-aberto-comentarios", Tipo.PERDIDO, Status.ABERTO);
        Item outro = registrar("outro-perdido-comentarios", Tipo.PERDIDO, Status.ABERTO);
        postar(outro.id(), "{\"texto\":\"Comentário de outro item\"}").andExpect(status().isCreated());
        postar(item.id(), "{\"texto\":\"  Vi uma mochila na recepção  \"}")
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.autorId").value(AUTOR_ID))
                .andExpect(jsonPath("$.autorNome").value("Ana"))
                .andExpect(jsonPath("$.itemId").value(item.id()))
                .andExpect(jsonPath("$.criadoEm").isNotEmpty())
                .andExpect(jsonPath("$.texto").value("Vi uma mochila na recepção"));

        mvc.perform(get(BASE, item.id()).header(HttpHeaders.AUTHORIZATION, AUTORIZACAO))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(2))
                .andExpect(jsonPath("$[0].texto").value("Comentário antigo"))
                .andExpect(jsonPath("$[1].texto").value("Vi uma mochila na recepção"));
        assertEquals(1, comentarios.findByItemIdOrderByCriadoEmAsc(item.id()).size());
        assertEquals(1, mongo.findById(item.id(), Item.class).comentarios().size());
    }

    @Test
    void bloqueiaLeituraEEscritaParaAchadoOuPerdidoResolvido() throws Exception {
        Item achado = registrar("achado-comentarios", Tipo.ENCONTRADO, Status.DISPONIVEL);
        Item resolvido = registrar("perdido-resolvido-comentarios", Tipo.PERDIDO, Status.RESOLVIDO);
        String pedido = "{\"texto\":\"Comentário de teste\"}";

        postar(achado.id(), pedido).andExpect(status().isForbidden());
        mvc.perform(get(BASE, achado.id()).header(HttpHeaders.AUTHORIZATION, AUTORIZACAO))
                .andExpect(status().isForbidden());
        postar(resolvido.id(), pedido).andExpect(status().isConflict());
        mvc.perform(get(BASE, resolvido.id()).header(HttpHeaders.AUTHORIZATION, AUTORIZACAO))
                .andExpect(status().isConflict());
        mvc.perform(get("/itens/{id}", resolvido.id()).header(HttpHeaders.AUTHORIZATION, AUTORIZACAO))
                .andExpect(status().isOk()).andExpect(jsonPath("$.comentarios").isEmpty());
        assertEquals(0, comentarios.findByItemIdOrderByCriadoEmAsc(achado.id()).size());
        assertEquals(0, comentarios.findByItemIdOrderByCriadoEmAsc(resolvido.id()).size());
    }

    @Test
    void respondeSomenteAComentariosPrincipaisDoMesmoItem() throws Exception {
        Item item = registrar("perdido-respostas", Tipo.PERDIDO, Status.ABERTO);
        Item outro = registrar("perdido-respostas-outro", Tipo.PERDIDO, Status.ABERTO);
        String pai = comId(postar(item.id(), "{\"texto\":\"Vi o item na portaria\"}"));
        String corpo = "{\"texto\":\"Obrigado pela informação\",\"respostaA\":\"%s\"}";
        String resposta = comId(postar(item.id(), corpo.formatted(pai))
                .andExpect(jsonPath("$.respostaA").value(pai)));

        postar(outro.id(), corpo.formatted(pai)).andExpect(status().isBadRequest());
        postar(item.id(), corpo.formatted(resposta)).andExpect(status().isBadRequest());
        mvc.perform(get(BASE, item.id()).header(HttpHeaders.AUTHORIZATION, AUTORIZACAO))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[2].id").value(resposta))
                .andExpect(jsonPath("$[2].respostaA").value(pai));
    }

    @Test
    void rejeitaTextoEmBrancoEItemInexistente() throws Exception {
        Item item = registrar("perdido-sem-comentario", Tipo.PERDIDO, Status.ABERTO);
        postar(item.id(), "{\"texto\":\"   \"}").andExpect(status().isBadRequest());
        postar("item-inexistente", "{\"texto\":\"Comentário\"}").andExpect(status().isNotFound());
        mvc.perform(get(BASE, "item-inexistente").header(HttpHeaders.AUTHORIZATION, AUTORIZACAO))
                .andExpect(status().isNotFound());
        assertEquals(0, comentarios.findByItemIdOrderByCriadoEmAsc(item.id()).size());
    }

    private String comId(ResultActions resposta) throws Exception {
        String json = resposta.andExpect(status().isCreated()).andReturn().getResponse().getContentAsString();
        return com.jayway.jsonpath.JsonPath.read(json, "$.id");
    }

    private ResultActions postar(String id, String json) throws Exception {
        return mvc.perform(post(BASE, id).header(HttpHeaders.AUTHORIZATION, AUTORIZACAO)
                .contentType(MediaType.APPLICATION_JSON).content(json));
    }

    private Item registrar(String id, Tipo tipo, Status status) {
        return mongo.insert(new Item(id, AUTOR_ID, "Ana", tipo, "Mochila", "", "Biblioteca", "Outros",
                status, Instant.now(), List.of(new ComentarioLegado("Autor antigo", "Comentário antigo",
                        Instant.now().minusSeconds(60))), List.of(), null, null, null, null, null));
    }
}
