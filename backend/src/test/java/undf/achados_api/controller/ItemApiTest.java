package undf.achados_api.controller;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.doReturn;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Instant;
import java.util.List;
import java.util.Optional;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.context.bean.override.mockito.MockitoSpyBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;

import undf.achados_api.model.Item;
import undf.achados_api.model.Status;
import undf.achados_api.model.Tipo;
import undf.achados_api.notification.NotificacaoService;
import undf.achados_api.repository.ItemRepository;
import undf.achados_api.repository.ProtocoloRepository;
import undf.achados_api.repository.UsuarioRepository;
import undf.achados_api.storage.ImagemStorageService;

@SpringBootTest
@ActiveProfiles("test")
@AutoConfigureMockMvc
class ItemApiTest {

    private static final String FOTO = "/uploads-privados/foto.jpg";
    private static final String NOVO_ACHADO = """
            {"tipo":"ENCONTRADO","titulo":"Mochila","descricao":"Item recolhido",
             "local":"Biblioteca","categoria":"Acessórios","marca":"Fabricante"}
            """;
    private static final Item ACHADO = new Item("i1", "e1", "Equipe", Tipo.ENCONTRADO, "Mochila",
            "Item recolhido", "Biblioteca", "Acessórios", Status.DISPONIVEL, Instant.now(),
            List.of(), List.of(FOTO), "AC-0001", "Fabricante", "Azul", "Oval", "Adesivo");

    @Autowired MockMvc mvc;
    @MockitoBean JwtDecoder jwtDecoder;
    @MockitoBean ItemRepository itens;
    @MockitoBean UsuarioRepository usuarios;
    @MockitoBean ProtocoloRepository protocolos;
    @MockitoSpyBean ImagemStorageService imagens;
    @MockitoBean NotificacaoService notificacoes;

    @BeforeEach
    void tokens() {
        when(jwtDecoder.decode("usuario")).thenReturn(token("usuario", "u1", "USUARIO"));
        when(jwtDecoder.decode("equipe")).thenReturn(token("equipe", "e1", "EQUIPE"));
    }

    @Test
    void contaComumNaoCadastraAchadosNemGravaFotos() throws Exception {
        mvc.perform(post("/itens").header(HttpHeaders.AUTHORIZATION, "Bearer usuario")
                .contentType(MediaType.APPLICATION_JSON).content(NOVO_ACHADO))
                .andExpect(status().isForbidden());
        mvc.perform(multipart("/itens/com-imagens")
                .file(new MockMultipartFile("imagens", new byte[] {1}))
                .param("tipo", "ENCONTRADO").param("titulo", "Mochila")
                .param("local", "Biblioteca").param("categoria", "Acessórios")
                .header(HttpHeaders.AUTHORIZATION, "Bearer usuario"))
                .andExpect(status().isForbidden());
        verifyNoInteractions(itens, protocolos, notificacoes);
        verify(imagens, never()).salvar(any(), eq(true));
    }

    @Test
    void respostaPublicaDoAchadoOmiteFotosECaracteristicasInclusiveParaOAutor() throws Exception {
        when(itens.findAllByOrderByCriadoEmDesc()).thenReturn(List.of(ACHADO));
        when(itens.findById("i1")).thenReturn(Optional.of(ACHADO));
        when(itens.findByCriadoEmGreaterThanEqual(any())).thenReturn(List.of(ACHADO));
        when(protocolos.proximo()).thenReturn("AC-0001");
        doReturn(List.of(FOTO)).when(imagens).salvar(any(), eq(true));
        when(itens.save(any())).thenAnswer(invocacao -> invocacao.getArgument(0));

        checarVisaoPublica(mvc.perform(post("/itens").header(HttpHeaders.AUTHORIZATION, "Bearer equipe")
                .contentType(MediaType.APPLICATION_JSON).content(NOVO_ACHADO))
                .andExpect(status().isCreated()), "$");
        checarVisaoPublica(mvc.perform(get("/itens").header(HttpHeaders.AUTHORIZATION, "Bearer equipe"))
                .andExpect(status().isOk()), "$[0]");
        checarVisaoPublica(mvc.perform(get("/itens/i1").header(HttpHeaders.AUTHORIZATION, "Bearer equipe"))
                .andExpect(status().isOk()), "$");
        for (String perfil : List.of("usuario", "equipe")) {
            ResultActions dashboard = mvc.perform(get("/itens/estatisticas")
                    .header(HttpHeaders.AUTHORIZATION, "Bearer " + perfil))
                    .andExpect(status().isOk())
                    .andExpect(jsonPath("$.itensRecentes[0].titulo").value("Mochila"))
                    .andExpect(jsonPath("$.itensRecentes[0].local").value("Biblioteca"));
            checarVisaoPublica(dashboard, "$.itensRecentes[0]");
        }
        mvc.perform(get("/itens").param("busca", "Fabricante")
                .header(HttpHeaders.AUTHORIZATION, "Bearer usuario"))
                .andExpect(status().isOk()).andExpect(jsonPath("$").isEmpty());
        checarVisaoPublica(mvc.perform(get("/itens").param("busca", "ac-0001")
                .header(HttpHeaders.AUTHORIZATION, "Bearer usuario")).andExpect(status().isOk()), "$[0]");
    }

    @Test
    void correspondenciaDePerdidoExibeSomenteDadosPublicos() throws Exception {
        Item perdido = new Item("p1", "u1", "Aluno", Tipo.PERDIDO, "Mochila perdida",
                "", "biblioteca", "Acessorios", Status.ABERTO, Instant.now(),
                List.of(), List.of(), null, null, null, null, null);
        when(itens.findById("p1")).thenReturn(Optional.of(perdido));
        when(itens.findByTipoAndStatusAndCriadoEmBetweenOrderByCriadoEmDesc(
                eq(Tipo.ENCONTRADO), eq(Status.DISPONIVEL), any(), any())).thenReturn(List.of(ACHADO));

        mvc.perform(get("/itens/p1/correspondencias").header(HttpHeaders.AUTHORIZATION, "Bearer usuario"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].id").value("i1"))
                .andExpect(jsonPath("$[0].local").value("Biblioteca"))
                .andExpect(jsonPath("$[0].mesmoLocal").value(true))
                .andExpect(jsonPath("$[0].imagens").doesNotHaveJsonPath())
                .andExpect(jsonPath("$[0].marca").doesNotHaveJsonPath());
    }

    @Test
    void somenteEquipeAcessaDetalheCompletoEUrlPrivada() throws Exception {
        when(itens.findById("i1")).thenReturn(Optional.of(ACHADO));
        mvc.perform(get("/itens/i1/completo").header(HttpHeaders.AUTHORIZATION, "Bearer usuario"))
                .andExpect(status().isForbidden());
        mvc.perform(get(FOTO).header(HttpHeaders.AUTHORIZATION, "Bearer usuario"))
                .andExpect(status().isForbidden());
        mvc.perform(get("/itens/i1/completo").header(HttpHeaders.AUTHORIZATION, "Bearer equipe"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.imagens[0]").value(FOTO))
                .andExpect(jsonPath("$.marca").value("Fabricante"))
                .andExpect(jsonPath("$.cor").value("Azul"))
                .andExpect(jsonPath("$.formato").value("Oval"))
                .andExpect(jsonPath("$.sinaisParticulares").value("Adesivo"));
    }

    @Test
    void limiteDaDescricaoValeEmJsonEMultipart() throws Exception {
        String descricao = "a".repeat(281);
        mvc.perform(post("/itens").header(HttpHeaders.AUTHORIZATION, "Bearer equipe")
                .contentType(MediaType.APPLICATION_JSON)
                .content(NOVO_ACHADO.replace("Item recolhido", descricao)))
                .andExpect(status().isBadRequest());
        mvc.perform(multipart("/itens/com-imagens").param("tipo", "ENCONTRADO")
                .param("titulo", "Mochila").param("descricao", descricao)
                .param("local", "Biblioteca").param("categoria", "Acessórios")
                .header(HttpHeaders.AUTHORIZATION, "Bearer equipe"))
                .andExpect(status().isBadRequest());
        verifyNoInteractions(itens, protocolos, notificacoes);
        verify(imagens, never()).salvar(any(), eq(true));
    }

    private static Jwt token(String valor, String usuario, String perfil) {
        return Jwt.withTokenValue(valor).header("alg", "HS256").subject(usuario)
                .claim("nome", perfil).claim("perfil", perfil).build();
    }

    private static void checarVisaoPublica(ResultActions resposta, String caminho) throws Exception {
        resposta.andExpect(jsonPath(caminho + ".protocolo").value("AC-0001"))
                .andExpect(jsonPath(caminho + ".status").value("DISPONIVEL"))
                .andExpect(jsonPath(caminho + ".imagens").doesNotHaveJsonPath())
                .andExpect(jsonPath(caminho + ".marca").doesNotHaveJsonPath())
                .andExpect(jsonPath(caminho + ".cor").doesNotHaveJsonPath())
                .andExpect(jsonPath(caminho + ".formato").doesNotHaveJsonPath())
                .andExpect(jsonPath(caminho + ".sinaisParticulares").doesNotHaveJsonPath());
    }
}
