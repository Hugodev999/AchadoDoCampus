package undf.achados_api.controller;

import java.util.List;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import undf.achados_api.service.ComentarioService;

@RestController
@RequestMapping("/itens/{id}/comentarios")
public class ComentarioController {

    public record NovoComentarioRequest(@NotBlank String texto,
            @Pattern(regexp = "\\S{1,128}") String respostaA) {}

    private final ComentarioService comentarios;

    public ComentarioController(ComentarioService comentarios) {
        this.comentarios = comentarios;
    }

    @GetMapping
    public List<ComentarioResponse> listar(@PathVariable String id) {
        return comentarios.listar(id);
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public ComentarioResponse criar(@PathVariable String id, @AuthenticationPrincipal Jwt jwt,
            @Valid @RequestBody NovoComentarioRequest req) {
        return comentarios.criar(id, jwt.getSubject(), req.texto(), req.respostaA());
    }
}
