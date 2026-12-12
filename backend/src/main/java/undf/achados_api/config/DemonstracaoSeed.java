package undf.achados_api.config;

import java.awt.Color;
import java.awt.image.BufferedImage;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.function.Supplier;
import java.util.stream.IntStream;
import java.util.stream.Stream;

import javax.imageio.ImageIO;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.context.annotation.Profile;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.data.mongodb.core.MongoOperations;
import org.springframework.data.mongodb.core.query.Criteria;
import org.springframework.data.mongodb.core.query.Query;
import org.springframework.data.mongodb.core.query.Update;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;

import undf.achados_api.model.Item;
import undf.achados_api.model.Perfil;
import undf.achados_api.model.Reivindicacao;
import undf.achados_api.model.Status;
import undf.achados_api.model.StatusReivindicacao;
import undf.achados_api.model.Tipo;
import undf.achados_api.model.Usuario;
import undf.achados_api.repository.ProtocoloRepository;
import undf.achados_api.service.CatalogoCategorias;
import undf.achados_api.storage.ImagemStorageService;

@Component
@Profile("dev")
public class DemonstracaoSeed implements ApplicationRunner {

    private static final String COMUM = "demo-b4a-usuario";
    private static final String EQUIPE = "demo-b4a-equipe";
    private static final String REIVINDICACAO = "demo-b4a-reivindicacao";
    private static final String EMAIL_COMUM = "aluno.demo@example.test";
    private static final String EMAIL_EQUIPE = "equipe.demo@example.test";
    private static final List<String> LOCAIS = List.of("Bloco A", "Bloco B", "Biblioteca", "RU", "Lab");
    private static final List<Perdido> PERDIDOS = List.of(
            new Perdido("Garrafa térmica", "Outros", "Bloco A"),
            new Perdido("Cartão estudantil", "Documentos", "RU"),
            new Perdido("Carregador USB", "Eletrônicos", "Lab"),
            new Perdido("Casaco", "Vestuário", "Bloco B"),
            new Perdido("Óculos", "Outros", "Biblioteca"),
            new Perdido("Chave do armário", "Outros", "Bloco A"));
    private static final List<Achado> ACHADOS = List.of(
            new Achado("Mochila", "Vestuário", "Biblioteca", "Trilha", "Azul", "Retangular", "Remendo na alça"),
            new Achado("Caderno", "Outros", "Bloco A", "Pauta", "Verde", "A5", "Estrela na contracapa"),
            new Achado("Chaveiro", "Outros", "RU", "Metal", "Laranja", "Circular", "Três chaves"),
            new Achado("Fones de ouvido", "Eletrônicos", "Lab", "Som", "Roxo", "Arco", "Marca na haste"));

    private final MongoOperations mongo;
    private final PasswordEncoder encoder;
    private final ProtocoloRepository protocolos;
    private final ImagemStorageService imagens;
    private final CatalogoCategorias categorias;
    private final String senhaUsuario;
    private final String senhaEquipe;
    private final boolean reset;

    public DemonstracaoSeed(MongoOperations mongo, PasswordEncoder encoder, ProtocoloRepository protocolos,
            ImagemStorageService imagens, CatalogoCategorias categorias,
            @Value("${DEMO_USUARIO_SENHA:}") String senhaUsuario,
            @Value("${DEMO_EQUIPE_SENHA:}") String senhaEquipe,
            @Value("${RESET_DEMO:false}") String reset) {
        this.mongo = mongo;
        this.encoder = encoder;
        this.protocolos = protocolos;
        this.imagens = imagens;
        this.categorias = categorias;
        this.senhaUsuario = senhaUsuario;
        this.senhaEquipe = senhaEquipe;
        this.reset = "true".equalsIgnoreCase(reset);
    }

    @Override
    public void run(ApplicationArguments args) {
        validarConta(COMUM, EMAIL_COMUM, senhaUsuario, "DEMO_USUARIO_SENHA");
        validarConta(EQUIPE, EMAIL_EQUIPE, senhaEquipe, "DEMO_EQUIPE_SENHA");
        if (reset) limparDemonstracao();

        Instant agora = Instant.now();
        Usuario usuario = garantir(COMUM, Usuario.class, () -> new Usuario(
                COMUM, "Aluno Demo", EMAIL_COMUM, encoder.encode(senhaUsuario), agora, null, Perfil.USUARIO));
        Usuario equipe = garantir(EQUIPE, Usuario.class, () -> new Usuario(
                EQUIPE, "Equipe Demo", EMAIL_EQUIPE, encoder.encode(senhaEquipe), agora, null, Perfil.EQUIPE));
        popularCatalogo("categorias", categorias.nomes());
        popularCatalogo("locais", LOCAIS);

        for (int i = 0; i < PERDIDOS.size(); i++) {
            Perdido perdido = PERDIDOS.get(i);
            String id = itemId("perdido", i);
            Instant data = agora.minus(1L + i, ChronoUnit.HOURS);
            garantir(id, Item.class, () -> new Item(id, usuario.id(), usuario.nome(), Tipo.PERDIDO,
                    perdido.titulo(), "Relato de perda para demonstração.", perdido.local(),
                    perdido.categoria(), Status.ABERTO, data, List.of(), List.of(),
                    null, null, null, null, null));
        }
        for (int i = 0; i < ACHADOS.size(); i++) {
            popularAchado(i, equipe, agora.minus(i, ChronoUnit.MINUTES));
        }
        garantir(REIVINDICACAO, Reivindicacao.class, () -> new Reivindicacao(REIVINDICACAO,
                itemId("achado", 0), usuario.id(), "Mochila azul com um remendo na alça.", "Biblioteca",
                LocalDate.now(), true, StatusReivindicacao.EM_ANALISE, null, agora, agora,
                null, null, null, null));
    }

    private void validarConta(String id, String email, String senha, String variavel) {
        if (!reset && mongo.findById(id, Usuario.class) != null) return;
        if (senha.isBlank() || senha.length() < 6 || senha.getBytes(StandardCharsets.UTF_8).length > 72) {
            throw new IllegalStateException("Defina " + variavel + " com no mínimo 6 caracteres e até 72 bytes.");
        }
        Query emailEmUso = Query.query(Criteria.where("email").is(email).and("_id").ne(id));
        if (mongo.exists(emailEmUso, Usuario.class)) {
            throw new IllegalStateException("O e-mail da demonstração já pertence a outra conta: " + email);
        }
    }

    private <T> T garantir(String id, Class<T> tipo, Supplier<T> criar) {
        T atual = mongo.findById(id, tipo);
        if (atual != null) return atual;
        try {
            return mongo.insert(criar.get());
        } catch (DuplicateKeyException e) {
            T existente = mongo.findById(id, tipo);
            if (existente == null) throw e;
            return existente;
        }
    }

    private void popularCatalogo(String colecao, List<String> valores) {
        for (int i = 0; i < valores.size(); i++) {
            mongo.upsert(porId(itemId(colecao, i)), new Update().setOnInsert("nome", valores.get(i)), colecao);
        }
    }

    private void popularAchado(int indice, Usuario equipe, Instant data) {
        String id = itemId("achado", indice);
        if (mongo.findById(id, Item.class) != null) return;
        Achado achado = ACHADOS.get(indice);
        String protocolo = protocolos.proximo();
        String foto = imagens.salvarPrivada(fotoExemplo(indice));
        try {
            mongo.insert(new Item(id, equipe.id(), equipe.nome(), Tipo.ENCONTRADO, achado.titulo(),
                    "Item recolhido no campus.", achado.local(), achado.categoria(), Status.DISPONIVEL,
                    data, List.of(), List.of(foto), protocolo, achado.marca(), achado.cor(),
                    achado.formato(), achado.sinais()));
        } catch (DuplicateKeyException e) {
            imagens.excluir(foto);
            if (mongo.findById(id, Item.class) == null) throw e;
        }
    }

    private void limparDemonstracao() {
        List<String> ids = Stream.concat(
                IntStream.range(0, PERDIDOS.size()).mapToObj(i -> itemId("perdido", i)),
                IntStream.range(0, ACHADOS.size()).mapToObj(i -> itemId("achado", i))).toList();
        Query outrasReivindicacoes = Query.query(Criteria.where("itemId").in(ids).and("_id").ne(REIVINDICACAO));
        if (mongo.exists(outrasReivindicacoes, Reivindicacao.class)) {
            throw new IllegalStateException("Há reivindicações fora do seed vinculadas a itens de demonstração.");
        }

        mongo.remove(porId(REIVINDICACAO), Reivindicacao.class);
        Query itensDemo = Query.query(Criteria.where("_id").in(ids));
        List<Item> itensAntigos = mongo.find(itensDemo, Item.class);
        mongo.remove(itensDemo, Item.class);
        itensAntigos.forEach(item -> item.imagens().stream()
                .filter(url -> url.startsWith(ImagemStorageService.URL_PRIVADA))
                .forEach(imagens::excluir));
        mongo.remove(Query.query(Criteria.where("_id").in(COMUM, EQUIPE)), Usuario.class);
        limparCatalogo("categorias", categorias.nomes().size());
        limparCatalogo("locais", LOCAIS.size());
    }

    private void limparCatalogo(String colecao, int total) {
        List<String> ids = IntStream.range(0, total).mapToObj(i -> itemId(colecao, i)).toList();
        mongo.remove(Query.query(Criteria.where("_id").in(ids)), colecao);
    }

    private Query porId(String id) {
        return Query.query(Criteria.where("_id").is(id));
    }

    private String itemId(String tipo, int indice) {
        return "demo-b4a-" + tipo + "-" + indice;
    }

    private byte[] fotoExemplo(int indice) {
        var imagem = new BufferedImage(96, 72, BufferedImage.TYPE_INT_RGB);
        var pincel = imagem.createGraphics();
        try {
            pincel.setColor(new Color(0xEAF0F8));
            pincel.fillRect(0, 0, 96, 72);
            switch (indice) {
                case 0 -> {
                    pincel.setColor(new Color(0x2563EB));
                    pincel.fillRoundRect(27, 16, 42, 44, 12, 12);
                    pincel.drawOval(41, 9, 14, 14);
                    pincel.setColor(Color.WHITE);
                    pincel.drawRoundRect(33, 38, 30, 16, 5, 5);
                }
                case 1 -> {
                    pincel.setColor(new Color(0x16803C));
                    pincel.fillRoundRect(29, 12, 38, 48, 5, 5);
                    pincel.setColor(Color.WHITE);
                    pincel.fillRect(37, 23, 23, 3);
                    pincel.fillRect(37, 31, 23, 3);
                }
                case 2 -> {
                    pincel.setColor(new Color(0xDB6E16));
                    pincel.fillOval(20, 22, 29, 29);
                    pincel.fillRect(44, 32, 32, 8);
                    pincel.fillRect(65, 39, 8, 9);
                    pincel.setColor(new Color(0xEAF0F8));
                    pincel.fillOval(27, 29, 14, 14);
                }
                default -> {
                    pincel.setColor(new Color(0x7C3AED));
                    pincel.drawArc(25, 14, 46, 46, 0, 180);
                    pincel.fillRoundRect(21, 33, 14, 22, 5, 5);
                    pincel.fillRoundRect(61, 33, 14, 22, 5, 5);
                }
            }
        } finally {
            pincel.dispose();
        }
        try (var bytes = new ByteArrayOutputStream()) {
            ImageIO.write(imagem, "png", bytes);
            return bytes.toByteArray();
        } catch (IOException e) {
            throw new IllegalStateException("Não foi possível criar a foto de demonstração.", e);
        }
    }

    private record Perdido(String titulo, String categoria, String local) {}

    private record Achado(String titulo, String categoria, String local, String marca,
            String cor, String formato, String sinais) {}
}
