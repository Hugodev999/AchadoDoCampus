package undf.achados_api.service;

import java.time.Instant;
import java.util.List;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpStatus;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.server.ResponseStatusException;

import undf.achados_api.controller.NovoItemRequest;
import undf.achados_api.model.Item;
import undf.achados_api.model.Perfil;
import undf.achados_api.model.Status;
import undf.achados_api.model.Tipo;
import undf.achados_api.notification.NotificacaoService;
import undf.achados_api.repository.ItemRepository;
import undf.achados_api.repository.ProtocoloRepository;
import undf.achados_api.repository.UsuarioRepository;
import undf.achados_api.storage.ImagemStorageService;

@Service
public class ItemCadastroService {

    private static final Logger auditoria = LoggerFactory.getLogger("auditoria.itens");

    private final ItemRepository itens;
    private final UsuarioRepository usuarios;
    private final ProtocoloRepository protocolos;
    private final ImagemStorageService imagens;
    private final NotificacaoService notificacoes;
    private final CatalogoCategorias categorias;

    public ItemCadastroService(ItemRepository itens, UsuarioRepository usuarios, ProtocoloRepository protocolos,
            ImagemStorageService imagens, NotificacaoService notificacoes, CatalogoCategorias categorias) {
        this.itens = itens;
        this.usuarios = usuarios;
        this.protocolos = protocolos;
        this.imagens = imagens;
        this.notificacoes = notificacoes;
        this.categorias = categorias;
    }

    public Item salvar(NovoItemRequest req, List<MultipartFile> arquivos, Jwt jwt) {
        boolean achado = req.tipo() == Tipo.ENCONTRADO;
        if (achado && !Perfil.EQUIPE.name().equals(jwt.getClaimAsString("perfil"))) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Só a equipe pode cadastrar achados.");
        }

        String autor = jwt.getSubject();
        String nomeAutor = usuarios.findById(autor).map(usuario -> usuario.nome())
                .orElse(jwt.getClaimAsString("nome"));
        String protocolo = achado ? protocolos.proximo() : null;
        List<String> urls = imagens.salvar(arquivos, achado);
        Item item = new Item(null, autor, nomeAutor, req.tipo(), req.titulo(), req.descricao(),
                req.local(), categorias.nomeCanonico(req.categoria()), achado ? Status.DISPONIVEL : Status.ABERTO,
                Instant.now(), List.of(), urls, protocolo, achado ? req.marca() : null,
                achado ? req.cor() : null, achado ? req.formato() : null,
                achado ? req.sinaisParticulares() : null);
        Item salvo = itens.save(item);
        if (achado) {
            auditoria.info("acao=CADASTRAR_ACHADO ator={} item={} protocolo={}", autor, salvo.id(), protocolo);
        }
        notificacoes.avisarNovoItem(salvo);
        return salvo;
    }
}
