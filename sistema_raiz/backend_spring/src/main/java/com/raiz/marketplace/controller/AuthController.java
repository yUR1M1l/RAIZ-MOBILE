package com.raiz.marketplace.controller;

import com.raiz.marketplace.dto.AuthDTO;
import com.raiz.marketplace.model.Usuario;
import com.raiz.marketplace.repository.UsuarioRepository;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.UUID;

@RestController
@RequestMapping("/api/auth")
@Tag(name = "Autenticação & Perfis", description = "Endpoints de login, cadastro e perfis das 3 personas")
public class AuthController {

    private final UsuarioRepository usuarioRepository;

    public AuthController(UsuarioRepository usuarioRepository) {
        this.usuarioRepository = usuarioRepository;
    }

    @PostMapping("/register")
    @Operation(summary = "Cadastrar novo usuário")
    public ResponseEntity<?> register(@RequestBody AuthDTO.RegisterRequest req) {
        if (usuarioRepository.findByEmail(req.getEmail().trim().toLowerCase()).isPresent()) {
            return ResponseEntity.badRequest().body("E-mail já cadastrado.");
        }
        Usuario u = new Usuario(
                UUID.randomUUID().toString(),
                req.getNome(),
                req.getEmail().trim().toLowerCase(),
                req.getPassword(),
                req.getRole(),
                req.getTelefone(),
                req.getEndereco(),
                "Jardim Primavera",
                "Cáceres",
                "MT",
                "78200-000",
                ""
        );
        return ResponseEntity.ok(usuarioRepository.save(u));
    }

    @PostMapping("/login")
    @Operation(summary = "Login com e-mail e senha")
    public ResponseEntity<?> login(@RequestBody AuthDTO.LoginRequest req) {
        var userOpt = usuarioRepository.findByEmail(req.getEmail().trim().toLowerCase());
        if (userOpt.isEmpty() || (userOpt.get().getSenha() != null && !userOpt.get().getSenha().equals(req.getPassword()))) {
            return ResponseEntity.status(401).body("Credenciais inválidas.");
        }
        Usuario user = userOpt.get();
        String token = "raiz_token_" + user.getId();
        return ResponseEntity.ok(new AuthDTO.TokenResponse(token, user));
    }

    @GetMapping("/me")
    @Operation(summary = "Obter dados do usuário atual")
    public ResponseEntity<?> getCurrentUser(@RequestParam(defaultValue = "a0000000-0000-0000-0000-000000000001") String userId) {
        var u = usuarioRepository.findById(userId);
        return u.map(ResponseEntity::ok).orElseGet(() -> ResponseEntity.ok(usuarioRepository.findAll().stream().findFirst().orElse(null)));
    }

    @GetMapping("/demo/{role}")
    @Operation(summary = "Obter usuário de demonstração por persona (cliente, vendedor, entregador)")
    public ResponseEntity<?> getDemoUser(@PathVariable String role) {
        var u = usuarioRepository.findFirstByRole(role.trim().toLowerCase());
        return u.map(ResponseEntity::ok).orElseGet(() -> ResponseEntity.notFound().build());
    }
}
