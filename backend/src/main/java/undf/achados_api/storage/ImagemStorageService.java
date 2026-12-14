package undf.achados_api.storage;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.FileSystemResource;
import org.springframework.core.io.Resource;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.server.ResponseStatusException;

@Service
public class ImagemStorageService {

    public static final String URL_PUBLICA = "/uploads/";
    public static final String URL_PRIVADA = "/uploads-privados/";
    private static final int MAX_IMAGENS = 5;
    private static final long MAX_BYTES = 10L * 1024 * 1024;

    @Value("${app.upload.dir:uploads}")
    private String diretorioUploads;

    public List<String> salvar(List<MultipartFile> arquivos) {
        return salvar(arquivos, false);
    }

    public List<String> salvar(List<MultipartFile> arquivos, boolean privadas) {
        if (arquivos == null || arquivos.isEmpty()) {
            return List.of();
        }
        if (arquivos.size() > MAX_IMAGENS) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                    "Envie no máximo 5 imagens por item.");
        }

        Path diretorio = diretorio(privadas);
        String prefixo = privadas ? URL_PRIVADA : URL_PUBLICA;
        List<String> urls = new ArrayList<>();
        try {
            Files.createDirectories(diretorio);
            for (MultipartFile arquivo : arquivos) {
                if (arquivo == null || arquivo.isEmpty()) {
                    continue;
                }
                if (arquivo.getSize() > MAX_BYTES) {
                    throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                            "Cada imagem deve ter no máximo 10 MB.");
                }

                urls.add(prefixo + gravar(diretorio, arquivo.getBytes()));
            }
        } catch (IOException e) {
            throw new ResponseStatusException(HttpStatus.INTERNAL_SERVER_ERROR,
                    "Não foi possível armazenar as imagens.", e);
        }
        return List.copyOf(urls);
    }

    public String salvarPrivada(byte[] conteudo) {
        try {
            Path diretorio = Files.createDirectories(diretorio(true));
            return URL_PRIVADA + gravar(diretorio, conteudo);
        } catch (IOException e) {
            throw new ResponseStatusException(HttpStatus.INTERNAL_SERVER_ERROR,
                    "Não foi possível armazenar a imagem privada.", e);
        }
    }

    private String gravar(Path diretorio, byte[] conteudo) throws IOException {
        String nome = UUID.randomUUID() + detectarExtensao(conteudo);
        Files.write(diretorio.resolve(nome), conteudo);
        return nome;
    }

    /** Remove um arquivo previamente salvo por este serviço. */
    public void excluir(String url) {
        if (url == null) {
            return;
        }
        boolean privada = url.startsWith(URL_PRIVADA);
        if (!privada && !url.startsWith(URL_PUBLICA)) {
            return;
        }
        String nome = url.substring((privada ? URL_PRIVADA : URL_PUBLICA).length());
        if (nome.isBlank() || nome.contains("/") || nome.contains("\\")) {
            return;
        }
        Path diretorio = diretorio(privada);
        Path arquivo = diretorio.resolve(nome).normalize();
        if (!arquivo.startsWith(diretorio)) {
            return;
        }
        try {
            Files.deleteIfExists(arquivo);
        } catch (IOException e) {
            // A limpeza do arquivo não deve impedir a exclusão/edição da conta.
        }
    }

    public Path diretorio(boolean privado) {
        Path publico = Path.of(diretorioUploads).toAbsolutePath().normalize();
        return privado ? publico.resolveSibling(publico.getFileName() + "-privados") : publico;
    }

    public Resource abrirPrivada(String url) {
        if (url != null && url.startsWith(URL_PRIVADA)) {
            String nome = url.substring(URL_PRIVADA.length());
            if (nome.matches("[0-9a-f-]{36}\\.(jpg|png)")) {
                Path arquivo = diretorio(true).resolve(nome);
                if (Files.isRegularFile(arquivo)) {
                    return new FileSystemResource(arquivo);
                }
            }
        }
        throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Foto não encontrada.");
    }

    private String detectarExtensao(byte[] bytes) {
        // JPEG: FF D8 FF
        if (bytes.length >= 3 && (bytes[0] & 0xFF) == 0xFF
                && (bytes[1] & 0xFF) == 0xD8 && (bytes[2] & 0xFF) == 0xFF) {
            return ".jpg";
        }
        // PNG: 89 50 4E 47 0D 0A 1A 0A
        byte[] assinaturaPng = new byte[] {(byte) 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A};
        if (bytes.length >= assinaturaPng.length) {
            boolean png = true;
            for (int i = 0; i < assinaturaPng.length; i++) {
                if (bytes[i] != assinaturaPng[i]) {
                    png = false;
                    break;
                }
            }
            if (png) return ".png";
        }
        throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                "Formato inválido. Envie somente imagens JPG ou PNG.");
    }
}
