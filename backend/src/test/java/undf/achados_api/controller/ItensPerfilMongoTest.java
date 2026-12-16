package undf.achados_api.controller;

import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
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
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

import undf.achados_api.model.Item;
import undf.achados_api.model.Status;
import undf.achados_api.model.Tipo;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
@EnabledIfEnvironmentVariable(named = "REIVINDICACOES_TEST_MONGO_PORTA", matches = "[0-9]+")
class ItensPerfilMongoTest {
    private static final String DONO = "perfil-dono";
    private static final String OUTRO = "perfil-outro";

    @Autowired MockMvc mvc;
    @Autowired MongoTemplate mongo;
    @MockitoBean JwtDecoder decoder;

    @DynamicPropertySource
    static void configurarMongo(DynamicPropertyRegistry registro) throws InterruptedException {
        ReivindicacaoMongoTest.configurarMongo(registro);
    }

    @BeforeEach
    void tokens() {
        for (String usuario : List.of(DONO, OUTRO)) {
            when(decoder.decode(usuario)).thenReturn(Jwt.withTokenValue(usuario)
                    .header("alg", "HS256").subject(usuario).claim("perfil", "USUARIO").build());
        }
    }

    @Test
    void salvosSaoPrivadosIdempotentesEOmitemFotoDoAchado() throws Exception {
        Item achado = novo("achado-salvos", OUTRO, Tipo.ENCONTRADO, Status.DISPONIVEL);
        for (int i = 0; i < 2; i++) {
            mvc.perform(put("/itens/{id}/salvo", achado.id()).header(HttpHeaders.AUTHORIZATION, bearer(DONO)))
                    .andExpect(status().isNoContent());
        }
        mvc.perform(get("/itens/salvos").header(HttpHeaders.AUTHORIZATION, bearer(OUTRO)))
                .andExpect(status().isOk()).andExpect(jsonPath("$").isEmpty());
        mvc.perform(get("/itens/salvos").header(HttpHeaders.AUTHORIZATION, bearer(DONO)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(1))
                .andExpect(jsonPath("$[0].id").value(achado.id()))
                .andExpect(jsonPath("$[0].imagens").doesNotHaveJsonPath())
                .andExpect(jsonPath("$[0].marca").doesNotHaveJsonPath());
        mvc.perform(delete("/itens/{id}/salvo", achado.id()).header(HttpHeaders.AUTHORIZATION, bearer(DONO)))
                .andExpect(status().isNoContent());
        mvc.perform(get("/itens/salvos").header(HttpHeaders.AUTHORIZATION, bearer(DONO)))
                .andExpect(status().isOk()).andExpect(jsonPath("$").isEmpty());
    }

    @Test
    void titularConsultaEFechaPerdidoEFluxoDeAchadoContinuaResguardado() throws Exception {
        Item perdido = novo("perdido-perfil", DONO, Tipo.PERDIDO, Status.ABERTO);
        Item achado = novo("achado-perfil", OUTRO, Tipo.ENCONTRADO, Status.DISPONIVEL);
        mvc.perform(get("/itens/meus").header(HttpHeaders.AUTHORIZATION, bearer(DONO)))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(1))
                .andExpect(jsonPath("$[0].item.id").value(perdido.id()))
                .andExpect(jsonPath("$[0].temCorrespondencia").value(true));
        mvc.perform(post("/itens/{id}/resolver", perdido.id()).header(HttpHeaders.AUTHORIZATION, bearer(OUTRO)))
                .andExpect(status().isNotFound());
        mvc.perform(post("/itens/{id}/resolver", achado.id()).header(HttpHeaders.AUTHORIZATION, bearer(OUTRO)))
                .andExpect(status().isNotFound());
        mvc.perform(post("/itens/{id}/resolver", perdido.id()).header(HttpHeaders.AUTHORIZATION, bearer(DONO)))
                .andExpect(status().isOk()).andExpect(jsonPath("$.status").value("RESOLVIDO"));
        mvc.perform(get("/itens/{id}/comentarios", perdido.id()).header(HttpHeaders.AUTHORIZATION, bearer(DONO)))
                .andExpect(status().isConflict());
    }

    private Item novo(String id, String autor, Tipo tipo, Status status) {
        return mongo.save(new Item(id, autor, autor, tipo, "Mochila", "", "Biblioteca", "Acessórios",
                status, Instant.now(), List.of(), List.of("/uploads-privados/foto.jpg"),
                null, "Marca sigilosa", null, null, null));
    }

    private static String bearer(String usuario) {
        return "Bearer " + usuario;
    }
}
