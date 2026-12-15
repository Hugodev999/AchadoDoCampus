package undf.achados_api.controller;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.ModelAttribute;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;


import jakarta.validation.Valid;
import undf.achados_api.dto.CorrespondenciaResponse;
import undf.achados_api.model.Item;
import undf.achados_api.model.Tipo;
import undf.achados_api.repository.ItemRepository;
import undf.achados_api.service.ItemCadastroService;
import undf.achados_api.service.CorrespondenciaService;

@RestController
@RequestMapping("/itens")
public class ItemController {

    private final ItemRepository repository;
    private final ItemCadastroService cadastro;
    private final CorrespondenciaService correspondencias;

    public ItemController(ItemRepository repository, ItemCadastroService cadastro,
            CorrespondenciaService correspondencias) {
        this.repository = repository;
        this.cadastro = cadastro;
        this.correspondencias = correspondencias;
    }

    @GetMapping
    public List<ItemResponse> listar(@RequestParam(required = false) Tipo tipo,
            @RequestParam(required = false) String busca) {
        List<Item> itens = tipo == null
                ? repository.findAllByOrderByCriadoEmDesc()
                : repository.findByTipoOrderByCriadoEmDesc(tipo);
        return ItemConsultas.filtrar(itens, busca).stream()
                .map(ItemResponse::from)
                .toList();
    }

    @GetMapping("/{id}")
    public ItemResponse detalhe(@PathVariable String id) {
        return ItemResponse.from(buscarItem(id));
    }

    @GetMapping("/{id}/completo")
    public ItemCompletoResponse completo(@PathVariable String id) {
        return ItemCompletoResponse.from(buscarItem(id));
    }

    @GetMapping("/{id}/correspondencias")
    public List<CorrespondenciaResponse> correspondencias(@PathVariable String id) {
        return correspondencias.sugerir(buscarItem(id));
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
        return ItemResponse.from(cadastro.salvar(req, List.of(), jwt));
    }

    @PostMapping(path = "/com-imagens", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    @ResponseStatus(HttpStatus.CREATED)
    public ItemResponse criarComImagens(
            @Valid @ModelAttribute NovoItemRequest req,
            @RequestParam(name = "imagens", required = false) List<MultipartFile> imagens,
            @AuthenticationPrincipal Jwt jwt) {
        return ItemResponse.from(cadastro.salvar(req, imagens, jwt));
    }

    private Item buscarItem(String id) {
        return repository.findById(id).orElseThrow(() ->
                new ResponseStatusException(HttpStatus.NOT_FOUND, "Item não encontrado."));
    }
}
