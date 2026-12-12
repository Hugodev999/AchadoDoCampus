package undf.achados_api.controller;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;


import jakarta.validation.Valid;
import undf.achados_api.model.Item;
import undf.achados_api.model.Status;
import undf.achados_api.model.Tipo;
import undf.achados_api.notification.NotificacaoService;
import undf.achados_api.repository.ItemRepository;
import undf.achados_api.repository.UsuarioRepository;
import undf.achados_api.storage.ImagemStorageService;

@RestController
@RequestMapping("/itens")
public class ItemController {

    private final ItemRepository repository;
    private final NotificacaoService notificacaoService;
    private final ImagemStorageService imagemStorageService;
    private final UsuarioRepository usuarios;

    public ItemController(ItemRepository repository, NotificacaoService notificacaoService,
            ImagemStorageService imagemStorageService, UsuarioRepository usuarios) {
        this.repository = repository;
        this.notificacaoService = notificacaoService;
        this.imagemStorageService = imagemStorageService;
        this.usuarios = usuarios;
    }

    @GetMapping
    public List<ItemResponse> listar(@RequestParam(required = false) Tipo tipo,
            @RequestParam(required = false) String busca, @AuthenticationPrincipal Jwt jwt) {
        List<Item> itens = tipo == null
                ? repository.findAllByOrderByCriadoEmDesc()
                : repository.findByTipoOrderByCriadoEmDesc(tipo);
        return ItemConsultas.filtrar(itens, busca).stream()
                .map(item -> ItemResponse.from(item, jwt.getSubject()))
                .toList();
    }

    @GetMapping("/estatisticas")
    public EstatisticasResponse estatisticas(@RequestParam(defaultValue = "30d") String periodo) {
        long dias = switch (periodo) {
            case "7d" -> 7;
            case "30d" -> 30;
            case "90d" -> 90;
            default -> throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST, "Período inválido. Use 7d, 30d ou 90d.");
        };
        Instant desde = Instant.now().minus(dias, ChronoUnit.DAYS);
        return ItemConsultas.estatisticas(repository.findByCriadoEmGreaterThanEqual(desde));
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public ItemResponse criar(@Valid @RequestBody NovoItemRequest req, @AuthenticationPrincipal Jwt jwt) {
        Item salvo = salvarItem(req.tipo(), req.titulo(), req.descricao(), req.local(), req.categoria(),
                List.of(), jwt);
        return ItemResponse.from(salvo, jwt.getSubject());
    }

    @PostMapping(path = "/com-imagens", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    @ResponseStatus(HttpStatus.CREATED)
    public ItemResponse criarComImagens(
            @RequestParam Tipo tipo,
            @RequestParam String titulo,
            @RequestParam(defaultValue = "") String descricao,
            @RequestParam String local,
            @RequestParam String categoria,
            @RequestParam(name = "imagens", required = false) List<MultipartFile> imagens,
            @AuthenticationPrincipal Jwt jwt) {
        if (titulo == null || titulo.isBlank() || local == null || local.isBlank()
                || categoria == null || categoria.isBlank()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                    "Preencha o título, o local e a categoria.");
        }
        List<String> urls = imagemStorageService.salvar(imagens);
        Item salvo = salvarItem(tipo, titulo, descricao, local, categoria, urls, jwt);
        return ItemResponse.from(salvo, jwt.getSubject());
    }

    private Item salvarItem(Tipo tipo, String titulo, String descricao, String local,
            String categoria, List<String> imagens, Jwt jwt) {
        String nomeAutor = usuarios.findById(jwt.getSubject())
                .map(usuario -> usuario.nome())
                .orElse(jwt.getClaimAsString("nome"));
        Item item = new Item(null, jwt.getSubject(), nomeAutor,
                tipo, titulo, descricao, local, categoria, Status.ABERTO,
                Instant.now(), new ArrayList<>(), imagens);
        Item salvo = repository.save(item);
        notificacaoService.avisarNovoItem(salvo);
        return salvo;
    }
}   