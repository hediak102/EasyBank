package com.MonProjet.banque.controller;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.security.core.Authentication;

import com.MonProjet.banque.Repository.AdminRepository;
import com.MonProjet.banque.Repository.ClientRepository;
import com.MonProjet.banque.dto.LoginResponse;
import com.MonProjet.banque.dto.RegisterRequest;
import com.MonProjet.banque.dto.UserResponse;
import com.MonProjet.banque.service.ClientService;

@RestController
@RequestMapping("/api/auth")
public class AuthController {

    private final ClientService clientService;
    private final ClientRepository clientRepository;
    private final AdminRepository adminRepository;

    public AuthController(
            ClientService clientService,
            ClientRepository clientRepository,
            AdminRepository adminRepository) {
        this.clientService = clientService;
        this.clientRepository = clientRepository;
        this.adminRepository = adminRepository;
    }

    @PostMapping("/register")
    public ResponseEntity<UserResponse> register(@Validated @RequestBody RegisterRequest request) {
        UserResponse response = clientService.registerClient(request);
        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }

    @org.springframework.web.bind.annotation.GetMapping("/me")
    public ResponseEntity<LoginResponse> me(Authentication authentication) {
        var client = clientRepository.findByEmail(authentication.getName());
        if (client.isPresent()) {
            var value = client.get();
            return ResponseEntity.ok(LoginResponse.builder()
                    .role(value.isAdmin() ? "ADMIN" : "CLIENT")
                    .identifiant(value.getEmail())
                    .nom(value.getNom())
                    .prenom(value.getPrenom())
                    .build());
        }

        var admin = adminRepository.findByMatricule(authentication.getName())
                .orElseThrow(() -> new IllegalStateException("Utilisateur authentifié introuvable."));
        return ResponseEntity.ok(LoginResponse.builder()
                .role("ADMIN")
                .identifiant(admin.getMatricule())
                .nom(admin.getNom())
                .prenom(admin.getPrenom())
                .build());
    }
}
