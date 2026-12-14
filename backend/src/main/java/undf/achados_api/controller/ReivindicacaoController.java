package undf.achados_api.controller;

import java.util.List;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import org.springframework.core.io.Resource;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import undf.achados_api.service.ReivindicacaoService;

@RestController
@RequestMapping("/reivindicacoes")
public class ReivindicacaoController {

    public record RecusarRequest(@NotBlank String justificativa) {}

    private final ReivindicacaoService service;

    public ReivindicacaoController(ReivindicacaoService service) {
        this.service = service;
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public ReivindicacaoResponse criar(@Valid @RequestBody NovaReivindicacaoRequest req,
            @AuthenticationPrincipal Jwt jwt) {
        return ReivindicacaoResponse.from(service.criar(req, jwt));
    }

    @GetMapping("/minhas")
    public List<ReivindicacaoResponse> minhas(@AuthenticationPrincipal Jwt jwt) {
        return service.minhas(jwt).stream().map(ReivindicacaoResponse::from).toList();
    }

    @GetMapping
    public List<ReivindicacaoResponse> listar(@AuthenticationPrincipal Jwt jwt) {
        return service.listar(jwt).stream().map(ReivindicacaoResponse::from).toList();
    }

    @PostMapping("/{id}/aprovar")
    public ReivindicacaoResponse aprovar(@PathVariable String id, @AuthenticationPrincipal Jwt jwt) {
        return ReivindicacaoResponse.from(service.aprovar(id, jwt));
    }

    @PostMapping("/{id}/recusar")
    public ReivindicacaoResponse recusar(@PathVariable String id, @Valid @RequestBody RecusarRequest req,
            @AuthenticationPrincipal Jwt jwt) {
        return ReivindicacaoResponse.from(service.recusar(id, req.justificativa().trim(), jwt));
    }

    @GetMapping("/{id}/foto")
    public ResponseEntity<Resource> foto(@PathVariable String id, @RequestParam(defaultValue = "0") int indice,
            @AuthenticationPrincipal Jwt jwt) {
        Resource foto = service.foto(id, indice, jwt);
        MediaType tipo = foto.getFilename().endsWith(".png") ? MediaType.IMAGE_PNG : MediaType.IMAGE_JPEG;
        return ResponseEntity.ok().cacheControl(CacheControl.noStore()).contentType(tipo).body(foto);
    }

    @PostMapping("/{id}/confirmar-propriedade")
    public ReivindicacaoResponse confirmarPropriedade(@PathVariable String id, @AuthenticationPrincipal Jwt jwt) {
        return ReivindicacaoResponse.from(service.confirmarPropriedade(id, jwt));
    }

    @PostMapping("/{id}/negar-propriedade")
    public ReivindicacaoResponse negarPropriedade(@PathVariable String id, @AuthenticationPrincipal Jwt jwt) {
        return ReivindicacaoResponse.from(service.negarPropriedade(id, jwt));
    }

    @PostMapping("/{id}/entrega")
    public ReivindicacaoResponse entrega(@PathVariable String id, @AuthenticationPrincipal Jwt jwt) {
        return ReivindicacaoResponse.from(service.entregar(id, jwt));
    }
}
