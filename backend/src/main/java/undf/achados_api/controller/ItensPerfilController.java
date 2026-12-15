package undf.achados_api.controller;

import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import undf.achados_api.service.CorrespondenciaService;
import undf.achados_api.service.ItensPerfilService;

@RestController
@RequestMapping("/itens")
public class ItensPerfilController {

    public record ItemMeuResponse(ItemResponse item, boolean temCorrespondencia) {}

    private final ItensPerfilService perfil;
    private final CorrespondenciaService correspondencias;

    public ItensPerfilController(ItensPerfilService perfil, CorrespondenciaService correspondencias) {
        this.perfil = perfil;
        this.correspondencias = correspondencias;
    }

    @GetMapping("/meus")
    public List<ItemMeuResponse> meus(@AuthenticationPrincipal Jwt jwt) {
        return perfil.meus(jwt.getSubject()).stream()
                .map(item -> new ItemMeuResponse(ItemResponse.from(item), !correspondencias.sugerir(item).isEmpty()))
                .toList();
    }

    @GetMapping("/salvos")
    public List<ItemResponse> salvos(@AuthenticationPrincipal Jwt jwt) {
        return perfil.salvos(jwt.getSubject()).stream().map(ItemResponse::from).toList();
    }

    @PutMapping("/{id}/salvo")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void salvar(@PathVariable String id, @AuthenticationPrincipal Jwt jwt) {
        perfil.salvar(jwt.getSubject(), id);
    }

    @DeleteMapping("/{id}/salvo")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void removerSalvo(@PathVariable String id, @AuthenticationPrincipal Jwt jwt) {
        perfil.removerSalvo(jwt.getSubject(), id);
    }

    @PostMapping("/{id}/resolver")
    public ItemResponse resolver(@PathVariable String id, @AuthenticationPrincipal Jwt jwt) {
        return ItemResponse.from(perfil.resolverPerdido(jwt.getSubject(), id));
    }
}
