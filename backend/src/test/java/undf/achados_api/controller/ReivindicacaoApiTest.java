package undf.achados_api.controller;

import static org.mockito.Mockito.doReturn;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.core.io.ByteArrayResource;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.context.bean.override.mockito.MockitoSpyBean;
import org.springframework.test.web.servlet.MockMvc;

import undf.achados_api.model.Item;
import undf.achados_api.model.Reivindicacao;
import undf.achados_api.model.Status;
import undf.achados_api.model.StatusReivindicacao;
import undf.achados_api.model.Tipo;
import undf.achados_api.repository.ItemRepository;
import undf.achados_api.repository.ReivindicacaoRepository;
import undf.achados_api.storage.ImagemStorageService;

@SpringBootTest
@AutoConfigureMockMvc
@ActiveProfiles("test")
class ReivindicacaoApiTest {
    private static final String FOTO = "/uploads-privados/foto.jpg";
    private static final byte[] CONTEUDO = {1, 2, 3};

    @Autowired MockMvc mvc;
    @MockitoBean JwtDecoder decoder;
    @MockitoBean ReivindicacaoRepository reivindicacoes;
    @MockitoBean ItemRepository itens;
    @MockitoSpyBean ImagemStorageService imagens;

    @BeforeEach
    void preparar() {
        for (String id : List.of("solicitante", "vizinho", "equipe")) {
            String perfil = id.equals("equipe") ? "EQUIPE" : "USUARIO";
            when(decoder.decode(id)).thenReturn(Jwt.withTokenValue(id)
                    .header("alg", "HS256").subject(id).claim("perfil", perfil).build());
        }
        when(itens.findById("i1")).thenReturn(Optional.of(new Item("i1", "equipe", "Equipe",
                Tipo.ENCONTRADO, "Mochila", "", "Biblioteca", "Outros", Status.RESERVADO,
                Instant.now(), List.of(), List.of(FOTO), "AC-0001", null, null, null, null)));
        doReturn(new ByteArrayResource(CONTEUDO) {
            @Override
            public String getFilename() {
                return "foto.jpg";
            }
        }).when(imagens).abrirPrivada(FOTO);
    }

    @Test
    void fotoSoChegaAoSolicitanteAprovadoOuConfirmadoEAEquipe() throws Exception {
        registrar(StatusReivindicacao.EM_ANALISE);
        mvc.perform(get("/reivindicacoes/r1/foto").header(HttpHeaders.AUTHORIZATION, "Bearer solicitante"))
                .andExpect(status().isForbidden());
        mvc.perform(get("/reivindicacoes/r1/foto").header(HttpHeaders.AUTHORIZATION, "Bearer equipe"))
                .andExpect(status().isOk()).andExpect(content().bytes(CONTEUDO));

        for (StatusReivindicacao permitido : List.of(StatusReivindicacao.APROVADA,
                StatusReivindicacao.PROPRIEDADE_CONFIRMADA)) {
            registrar(permitido);
            mvc.perform(get("/reivindicacoes/r1/foto").header(HttpHeaders.AUTHORIZATION, "Bearer vizinho"))
                    .andExpect(status().isForbidden());
            mvc.perform(get("/reivindicacoes/r1/foto").header(HttpHeaders.AUTHORIZATION, "Bearer solicitante"))
                    .andExpect(status().isOk())
                    .andExpect(header().string(HttpHeaders.CACHE_CONTROL, "no-store"))
                    .andExpect(content().contentType(MediaType.IMAGE_JPEG))
                    .andExpect(content().bytes(CONTEUDO));
        }

        registrar(StatusReivindicacao.CANCELADA);
        mvc.perform(get("/reivindicacoes/r1/foto").header(HttpHeaders.AUTHORIZATION, "Bearer solicitante"))
                .andExpect(status().isForbidden());
    }

    @Test
    void recusaExigeJustificativa() throws Exception {
        mvc.perform(post("/reivindicacoes/r1/recusar").header(HttpHeaders.AUTHORIZATION, "Bearer equipe")
                .contentType(MediaType.APPLICATION_JSON).content("{\"justificativa\":\"  \"}"))
                .andExpect(status().isBadRequest());
    }

    private void registrar(StatusReivindicacao status) {
        when(reivindicacoes.buscar("r1")).thenReturn(Optional.of(new Reivindicacao("r1", "i1",
                "solicitante", "Descrição", "Biblioteca", LocalDate.now(), true, status,
                null, Instant.now(), Instant.now(), null, null, null, null)));
    }
}
