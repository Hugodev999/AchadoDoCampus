package undf.achados_api.controller;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.List;

import org.springframework.http.HttpStatus;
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
import undf.achados_api.repository.ItemRepository;

@RestController
@RequestMapping("/itens")
public class ItemController {

    private final ItemRepository repository;

    public ItemController(ItemRepository repository) {
        this.repository = repository;
    }

    @GetMapping
    public List<Item> listar(@RequestParam(required = false) Tipo tipo,
            @RequestParam(required = false) String busca) {
        List<Item> itens = tipo == null
                ? repository.findAllByOrderByCriadoEmDesc()
                : repository.findByTipoOrderByCriadoEmDesc(tipo);
        return ItemConsultas.filtrar(itens, busca);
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
    public Item criar(@Valid @RequestBody NovoItemRequest req, @AuthenticationPrincipal Jwt jwt) {
        Item item = new Item(null, jwt.getSubject(), jwt.getClaimAsString("nome"),
                req.tipo(), req.titulo(), req.descricao(), req.local(), req.categoria(),
                Status.ABERTO, Instant.now(), new ArrayList<>());
        return repository.save(item);
    }
}   